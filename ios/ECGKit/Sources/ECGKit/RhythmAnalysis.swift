import Foundation

/// 节律分析：NN 间期 HRV、基础节律不规则度、P 波一致性、早搏检测与分型、长间歇。
///
/// 依据（详见 项目记录.md「算法依据」）：
/// - HRV 只用 NN 间期（Task Force 1996）：早搏的提前/代偿间期与长间歇必须剔除；
/// - 房颤不规则度用归一化特征（RMSSD / 平均 RR 等）：绝对 ms 值随心率变化，快心室率房颤会被低估；
/// - 早搏：提前 < 80% 局部基础周期 + 突然缩短 + 其后间期延长；PVC 多为完全代偿（短+长 ≈ 2×基础），
///   PAC 多为不完全代偿；代偿间歇本身不具诊断性，只作形态边缘时的参考；
/// - 长间歇：RR ≥ 2 s；≥ 3 s 视为停搏。
extension RuleEngine {

    /// 长间歇阈值（秒）。
    public static let pauseSeconds = 2.0
    /// 停搏阈值（秒）。
    public static let arrestSeconds = 3.0

    // MARK: - 稳健统计

    static func median(_ v: [Double]) -> Double {
        guard !v.isEmpty else { return 0 }
        let s = v.sorted(), m = s.count / 2
        return s.count % 2 == 1 ? s[m] : (s[m - 1] + s[m]) / 2
    }

    /// MAD × 1.4826（正态等效标准差）。
    static func madSigma(_ v: [Double]) -> Double {
        guard !v.isEmpty else { return 0 }
        let m = median(v)
        return 1.4826 * median(v.map { abs($0 - m) })
    }

    static func smoothGauss(_ x: [Double], sigma: Double) -> [Double] {
        let r = max(1, Int(ceil(sigma * 3)))
        var ker: [Double] = []
        for i in -r...r { ker.append(exp(-0.5 * pow(Double(i) / sigma, 2))) }
        let ks = ker.reduce(0, +)
        let n = x.count
        var out = [Double](repeating: 0, count: n)
        for i in 0..<n {
            var acc = 0.0
            for j in -r...r { acc += x[min(n - 1, max(0, i + j))] * ker[j + r] }
            out[i] = acc / ks
        }
        return out
    }

    static func variance(_ v: [Double]) -> Double {
        guard v.count >= 2 else { return 0 }
        let m = mean(v)
        return v.reduce(0) { $0 + ($1 - m) * ($1 - m) } / Double(v.count - 1)
    }

    /// 分位数（与 Web 版一致：下标 round(p·(n−1))）。
    static func pct(_ v: [Double], _ p: Double) -> Double {
        guard !v.isEmpty else { return 0 }
        let s = v.sorted()
        return s[min(s.count - 1, max(0, Int((p * Double(s.count - 1)).rounded())))]
    }

    static func clamp01(_ x: Double) -> Double { max(0, min(1, x)) }
    static func ramp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { clamp01((v - lo) / (hi - lo)) }

    /// 按掩码切出连续段（相邻差类指标只能在连续段内计算，不能跨越剔除点拼接）。
    static func runs(_ rr: [Double], mask: [Bool]) -> [[Double]] {
        var out: [[Double]] = [], cur: [Double] = []
        for (i, v) in rr.enumerated() {
            if i < mask.count && mask[i] { cur.append(v) } else {
                if cur.count >= 2 { out.append(cur) }
                cur = []
            }
        }
        if cur.count >= 2 { out.append(cur) }
        return out
    }

    // MARK: - 输出类型

    /// 单个心搏的分类（与 peaks 一一对应）。
    public enum BeatLabel: String, Sendable {
        case normal      // 基础节律
        case pac         // 房性 / 室上性早搏（窄 QRS、形态同基础节律）
        case pvc         // 室性早搏（宽 QRS 或形态异常）
        case postPause   // 长间歇（≥2 s）之后的第一搏
    }

    public enum EctopyPattern: String, Sendable {
        case bigeminy, trigeminy, couplet, run
        public var zh: String {
            switch self {
            case .bigeminy:  return "二联律"
            case .trigeminy: return "三联律"
            case .couplet:   return "成对早搏"
            case .run:       return "连发早搏（≥3 连发）"
            }
        }
    }

    public struct EctopicEvent: Sendable {
        public let beatIndex: Int           // peaks[beatIndex] 即提前搏动
        public let type: EctopicType
        public let prematurity: Double      // 联律间期 / 基础周期
        public let compensation: Double?    // (短 + 长) / (2 × 基础)；nil = 其后无长间期（插入性）
        public let widthRatio: Double
        public let correlation: Double
    }

    public struct AFAssessment: Sendable {
        public let score: Double            // 0–100
        public let irregularity: Double     // 0–70，心率归一化后的 RR 不规则度
        public let periodic: Bool           // 规律的不规则（二联律 / 三联律），已降权
        public let usedSinusRR: Bool        // 已剔除早搏 / 长间歇相关间期
        public let ectopyCapped: Bool       // 不规则主要由早搏解释，已封顶
        public let cv: Double
        public let nRMSSD: Double           // RMSSD / 平均 RR
        public let evaluatedIntervals: Int
    }

    public struct RhythmReport: Sendable {
        public let peaks: [Int]
        public let rr: [Double]
        public let labels: [BeatLabel]      // 与 peaks 对齐
        public let nnMask: [Bool]           // 与 rr 对齐：true = 可用于 HRV 的 NN 间期
        public let meanHR: Double           // 全部可用 RR 的平均心率
        public let minHR: Double
        public let maxHR: Double
        public let hrv: HRVMetrics          // 仅 NN 间期
        public let atrial: AtrialAssessment
        public let ectopy: EctopySummary
        public let af: AFAssessment
        public let artifactBeats: Int       // 已剔除的伪差 "心搏"
        public let correctedBeats: Int      // 合并拆搏 + 补回漏检的数量
        /// 逐搏形态（与 peaks 对齐；只供基准分析漏检原因）：宽度比、模板相关、R 幅度比
        public var beatWidthRatio: [Double] = []
        public var beatCorr: [Double] = []
        public var beatAmpRatio: [Double] = []
        public var beatQRSArea: [Double] = []
        public var beatTArea: [Double] = []
        public var beatPremNN: [Double] = []
        /// 逐搏 P 波形状：与模板相关、对模板回归幅度（nil = 无法评估）；记录级 P 波模板信噪比
        public var beatPCorr: [Double?] = []
        public var beatPAmp: [Double?] = []
        public var pTemplateSNR: Double = 0
    }

    // MARK: - 心搏形态

    struct Morphology {
        var widths: [Double?]       // 斜率法 QRS 宽度（秒）
        var corr: [Double]          // 与基础节律模板的相关系数
        var ampRatio: [Double]      // |R| / 中位 |R|
        var baseWidth: Double       // 基础节律 QRS 宽度（宽度 25 分位）
        var qrsArea: [Double] = []  // R ±60 ms 净面积 / 中位 |R|·秒（主波方向与大小）
        var tArea: [Double] = []    // R 后 200–420 ms 净面积 / 中位 |R|·秒（T 波方向）
    }

    /// 斜率法 QRS 宽度：从 ±140 ms 内最大斜率点向两侧延伸到 18% 最大斜率处。
    static func slopeWidth(_ v: [Float], _ fs: Double, _ peak: Int) -> Double? {
        let n = v.count
        let hl = min(Int((0.14 * fs).rounded()), peak - 1)
        let hr = min(Int((0.14 * fs).rounded()), n - 2 - peak)
        guard hl >= 3, hr >= 3 else { return nil }
        var kMax = peak, maxSlope = 0.0
        for i in (peak - hl)..<(peak + hr) {
            let s = abs(Double(v[i + 1] - v[i])) * fs
            if s > maxSlope { maxSlope = s; kMax = i }
        }
        guard maxSlope > 0 else { return nil }
        let thr = 0.18 * maxSlope
        var l = kMax, r = kMax
        while l > peak - hl && abs(Double(v[l] - v[l - 1])) * fs > thr { l -= 1 }
        while r < peak + hr && abs(Double(v[r + 1] - v[r])) * fs > thr { r += 1 }
        return Double(r - l) / fs
    }

    /// 形态特征。模板取 QRS 最窄的 40% 心搏的逐点中位数——二联律时宽大室早占一半，
    /// 用均值模板会被室早拖偏，用"最窄 40%"可保证模板来自正常下传心搏。
    static func morphology(_ v: [Float], _ fs: Double, _ peaks: [Int]) -> Morphology {
        let n = v.count, cnt = peaks.count
        let pre = Int((0.12 * fs).rounded()), post = Int((0.16 * fs).rounded()), L = pre + post
        let bw = max(2, Int((0.02 * fs).rounded()))
        var segs = [[Double]?](repeating: nil, count: cnt)
        var widths = [Double?](repeating: nil, count: cnt)
        var amps = [Double?](repeating: nil, count: cnt)
        for (i, r) in peaks.enumerated() {
            guard r - pre - 1 >= 0, r + post + 1 < n else { continue }
            var bs = 0.0
            for k in 0..<bw { bs += Double(v[r - pre + k]) + Double(v[r + post - 1 - k]) }
            let base = bs / Double(2 * bw)
            segs[i] = (0..<L).map { Double(v[r - pre + $0]) - base }
            amps[i] = abs(Double(v[r]) - base)
            widths[i] = slopeWidth(v, fs, r)
        }
        let medAmp = max(1e-6, median(amps.compactMap { $0 }))
        let ampRatio = amps.map { $0.map { $0 / medAmp } ?? 1 }
        let wList = widths.compactMap { $0 }
        let wThr = wList.count >= 5 ? pct(wList, 0.4) * 1.05 : .infinity

        var template = [Double](repeating: 0, count: L)
        for k in 0..<L {
            var vals: [Double] = []
            for i in 0..<cnt {
                guard let s = segs[i] else { continue }
                if let w = widths[i], w <= wThr, ampRatio[i] > 0.5, ampRatio[i] < 1.8 { vals.append(s[k]) }
            }
            if vals.count < 3 {
                vals = (0..<cnt).compactMap { i in segs[i].flatMap { ampRatio[i] > 0.5 && ampRatio[i] < 1.8 ? $0[k] : nil } }
            }
            if vals.count < 2 { vals = segs.compactMap { $0?[k] } }
            template[k] = median(vals)
        }
        let tMean = mean(template)
        let tDev = template.map { $0 - tMean }
        let tVar = tDev.reduce(0) { $0 + $1 * $1 }

        var corr = [Double](repeating: 1, count: cnt)
        for i in 0..<cnt {
            guard let s = segs[i], tVar > 1e-12 else { continue }
            let sm = mean(s)
            var num = 0.0, sv = 0.0
            for k in 0..<L { let d = s[k] - sm; num += d * tDev[k]; sv += d * d }
            corr[i] = sv > 1e-12 ? num / sqrt(sv * tVar) : 1
        }
        let baseWidth = wList.count >= 5 ? pct(wList, 0.25) : (wList.isEmpty ? 0.03 : median(wList))
        // 面积特征：以 R 前 120–100 ms 为基线。室早的 T 波常与 QRS 主波方向相反（继发性 ST-T 改变）。
        let q0 = Int((0.06 * fs).rounded()), t0 = Int((0.20 * fs).rounded()), t1 = Int((0.42 * fs).rounded())
        var qrsArea = [Double](repeating: 0, count: cnt), tArea = [Double](repeating: 0, count: cnt)
        for (i, r) in peaks.enumerated() {
            guard r - pre - 1 >= 0, r + t1 < n else { continue }
            var bs = 0.0
            for k in 0..<bw { bs += Double(v[r - pre + k]) }
            let base = bs / Double(bw)
            var qa = 0.0, ta = 0.0
            for k in (r - q0)...(r + q0) { qa += Double(v[k]) - base }
            for k in (r + t0)..<(r + t1) { ta += Double(v[k]) - base }
            qrsArea[i] = qa / fs / medAmp
            tArea[i] = ta / fs / medAmp
        }
        return Morphology(widths: widths, corr: corr, ampRatio: ampRatio, baseWidth: baseWidth,
                          qrsArea: qrsArea, tArea: tArea)
    }

    // MARK: - R 峰校正

    /// 剔除 T 波假峰（低幅且紧跟大幅 QRS 0.18–0.75 s）与宽缓伪差（宽 > 220 ms 且低幅）。
    static func rejectFalsePeaks(_ v: [Float], _ fs: Double, _ peaks: [Int]) -> [Int] {
        guard peaks.count >= 4 else { return peaks }
        func localBase(_ p: Int) -> Double {
            let s = max(0, p - Int((0.18 * fs).rounded())), e = max(1, p - Int((0.12 * fs).rounded()))
            guard e - s >= 3 else { return 0 }
            return median((s..<e).map { Double(v[$0]) })
        }
        var cur = peaks
        for _ in 0..<2 {
            let amps = cur.map { abs(Double(v[$0]) - localBase($0)) }
            let valid = amps.filter { $0 > 1e-6 }
            guard valid.count >= 4 else { break }
            let medAmp = median(valid)
            guard medAmp > 0 else { break }
            // 基础 RR：相邻两个高幅峰之间的间期中位数（T 波假峰幅度低，不会混进来）
            var bigRR: [Double] = []
            for i in 1..<cur.count where amps[i] > 0.7 * medAmp && amps[i - 1] > 0.7 * medAmp {
                bigRR.append(Double(cur[i] - cur[i - 1]) / fs)
            }
            let baseRR = bigRR.count >= 3 ? median(bigRR) : 0
            var keepP: [Int] = [], keepA: [Double] = [], dropped = 0
            for (i, p) in cur.enumerated() {
                let amp = amps[i]
                var reject = false
                // 删掉它会留下 ≥ 1.6 倍基础 RR 的空档（室早 + 代偿间歇的样子）→ 是真心搏，不删。
                // Lead I 室早常常低幅；INCART 上原规则把 1,893 个室早当 T 波假峰删掉。
                if baseRR > 0, let prev = keepP.last, i + 1 < cur.count,
                   Double(cur[i + 1] - prev) / fs >= 1.6 * baseRR {
                    keepP.append(p); keepA.append(amp); continue
                }
                if amp < 0.45 * medAmp {
                    for j in stride(from: keepP.count - 1, through: max(0, keepP.count - 3), by: -1) {
                        let gap = Double(p - keepP[j]) / fs
                        if gap > 0.75 { break }
                        if gap >= 0.18 && keepA[j] > 0.7 * medAmp { reject = true; break }
                    }
                    if !reject && amp < 0.6 * medAmp, let w = slopeWidth(v, fs, p), w > 0.22 { reject = true }
                }
                if reject { dropped += 1 } else { keepP.append(p); keepA.append(amp) }
            }
            if dropped == 0 || keepP.count < 4 { break }
            cur = keepP
        }
        return cur
    }

    /// 合并被拆成两段的心搏：短段 < 0.62×基础 且 两段之和 ≈ 基础周期（±18%），保留幅度大的峰。
    static func mergeSplitPeaks(_ v: [Float], _ fs: Double, _ peaks: [Int]) -> [Int] {
        guard peaks.count >= 5 else { return peaks }
        let rr = zip(peaks, peaks.dropFirst()).map { Double($1 - $0) / fs }
        let base = median(rr)
        guard base > 0.25 else { return peaks }
        var out = [peaks[0]], merged = 0
        for i in 1..<(peaks.count - 1) {
            let a = Double(peaks[i] - peaks[i - 1]) / fs
            let b = Double(peaks[i + 1] - peaks[i]) / fs
            if a < 0.62 * base && abs(a + b - base) < 0.18 * base {
                if abs(v[peaks[i]]) < abs(v[peaks[i - 1]]) { merged += 1; continue }
                if out.count > 1 { out.removeLast(); merged += 1 }
            }
            out.append(peaks[i])
        }
        out.append(peaks[peaks.count - 1])
        return merged > 0 ? out : peaks
    }

    /// 补回整搏漏检：间期 ≥ 1.7×基础周期、且前一间期不提前（否则是代偿间歇）时，
    /// 在 k 等分点附近找 ≥ 0.45×中位 R 幅的峰补回；找不到则保留为真实长间歇。
    static func recoverMissedBeats(_ v: [Float], _ fs: Double, _ peaks: [Int]) -> [Int] {
        guard peaks.count >= 5 else { return peaks }
        let rr = zip(peaks, peaks.dropFirst()).map { Double($1 - $0) / fs }
        let base = median(rr)
        guard base > 0.25 else { return peaks }
        let medAmp = median(peaks.map { Double(abs(v[$0])) })
        guard medAmp > 1e-6 else { return peaks }
        var out = [peaks[0]], added = 0
        for i in 1..<peaks.count {
            let gap = Double(peaks[i] - peaks[i - 1]) / fs
            let prevShort = i >= 2 && Double(peaks[i - 1] - peaks[i - 2]) / fs < 0.75 * base
            let k = Int((gap / base).rounded())
            if gap >= 1.7 * base && !prevShort && k >= 2 {
                let step = Double(peaks[i] - peaks[i - 1]) / Double(k)
                let win = max(3, Int((0.22 * step).rounded()))
                var last = peaks[i - 1]
                for j in 1..<k {
                    let e = Int((Double(peaks[i - 1]) + Double(j) * step).rounded())
                    var best = -1, bv: Float = -1
                    for q in max(0, e - win)...min(v.count - 1, e + win) where abs(v[q]) > bv { bv = abs(v[q]); best = q }
                    if best > 0, Double(bv) >= 0.45 * medAmp,
                       Double(best - last) / fs >= 0.24, Double(peaks[i] - best) / fs >= 0.24 {
                        out.append(best); last = best; added += 1
                    }
                }
            }
            out.append(peaks[i])
        }
        return added > 0 ? out : peaks
    }

    // MARK: - 周期性 / 伪差

    /// RR 偏差的自相关（滞后 1/2/3）。二联律：ρ1≈−1、ρ2≈+1；三联律：ρ3 高；房颤：均≈0。
    static func periodicity(_ rr: [Double]) -> (rho1: Double, rho2: Double, rho3: Double) {
        let m = mean(rr)
        let dev = rr.map { $0 - m }
        let den = dev.reduce(0) { $0 + $1 * $1 }
        guard den > 1e-12 else { return (0, 0, 0) }
        func ac(_ lag: Int) -> Double {
            guard dev.count > lag else { return 0 }
            var num = 0.0
            for i in 0..<(dev.count - lag) { num += dev[i] * dev[i + lag] }
            return num / den
        }
        return (ac(1), ac(2), ac(3))
    }

    /// 伪差"心搏"：与模板相关 < 0.85、QRS 不增宽（排除室早）、且夹在过短间期里（< 0.72×基础）。
    static func flagArtifactBeats(_ rr: [Double], _ m: Morphology) -> [Bool] {
        let n = rr.count
        var flags = [Bool](repeating: false, count: n + 1)
        guard n >= 4 else { return flags }
        let base = pct(rr, 0.65)
        guard base > 0.25 else { return flags }
        for i in stride(from: 1, through: n, by: 1) where i < m.corr.count {
            guard let w = m.widths[i], m.corr[i] < 0.85, w <= m.baseWidth * 1.5 else { continue }
            let next: Double? = i < n ? rr[i] : nil
            let squeezed = rr[i - 1] < 0.72 * base || (next.map { $0 < 0.72 * base } ?? false)
            // 伪差插在一个正常周期内部（前后两间期之和 ≈ 1× 基础）；真早搏其后有代偿间歇（之和 ≈ 2×）。
            // MIT-BIH：原规则把 2,139 个室早当伪差删掉。
            let inserted = next.map { rr[i - 1] + $0 < 1.35 * base } ?? true
            if squeezed && inserted { flags[i] = true }
        }
        return flags
    }

    // MARK: - 早搏检测与分型

    struct EctopyDetection {
        var events: [EctopicEvent] = []
        var eventRR = Set<Int>()        // 早搏相关间期（联律间期 + 其后间期），不属于 NN
        var pattern: EctopyPattern?
    }

    /// 早搏判据（每个候选心搏 i+1，联律间期 rr[i]）：
    ///  1. 提前：rr[i] < 0.85 × 局部基础周期（基础周期取 ±4 邻域、剔除已用间期后的中位数）；
    ///  2. 形态明显异常（宽 QRS / 低相关 / 幅度异常）→ 室早，可无代偿（插入性室早）；
    ///  3. 形态正常 → 必须"突然缩短 + 其后间期延长"，且不能是呼吸性窦性心律不齐的周期性起伏。
    /// 基础周期用 65 分位而非中位数：二联律时 RR 双峰分布，中位数会落在短间期上。
    static func detectEctopy(rr: [Double], morph: Morphology, invalid: [Bool]) -> EctopyDetection {
        var out = EctopyDetection()
        let n = rr.count
        let clean = rr.indices.filter { !invalid[$0] }.map { rr[$0] }
        guard n >= 4, clean.count >= 4 else { return out }
        let gBase = pct(clean, 0.65)
        let per = periodicity(clean.count >= 6 ? clean : rr)
        let periodicOsc = abs(per.rho2) > 0.45 || abs(per.rho3) > 0.45
        let alternating = per.rho1 < -0.6 && per.rho2 > 0.45      // 严格短长交替 = 二联律，不是 RSA
        var used = invalid

        func baseAt(_ i: Int) -> Double {
            var vals: [Double] = []
            for j in max(0, i - 4)...min(n - 1, i + 4)
            where j != i && !used[j] && rr[j] >= 0.6 * gBase && rr[j] <= 1.5 * gBase { vals.append(rr[j]) }
            return vals.count >= 2 ? median(vals) : gBase
        }

        for i in rr.indices.dropFirst() where !used[i] {
            let base = baseAt(i)
            let bi = i + 1
            guard base > 0.2, rr[i] >= 0.26, bi < morph.corr.count else { continue }
            let corr = morph.corr[bi]
            let wr = (morph.widths[bi] ?? morph.baseWidth) / max(1e-3, morph.baseWidth)
            let amp = morph.ampRatio[bi]
            // 试过「形态明确即不要求提前」：MIT-BIH 室早灵敏度 53.5%→61.7%，但干净正常窗口误报室早 5.2%→10.5%，未采用。
            guard rr[i] / base < 0.85 else { continue }
            let strong = wr >= 1.6 || corr < 0.80 || amp > 1.55 || amp < 0.55
            let mild = wr >= 1.3 || corr < 0.88 || amp > 1.35 || amp < 0.70

            let hasNext = i + 1 < n
            let comp: Double? = hasNext && rr[i + 1] > 0.95 * base ? (rr[i] + rr[i + 1]) / (2 * base) : nil
            if !strong {
                let abrupt = rr[i] < 0.87 * rr[i - 1]
                let pause = hasNext && rr[i + 1] > 0.92 * base
                guard abrupt && pause else { continue }
                if periodicOsc && !alternating { continue }
            }
            // 完全代偿（短 + 长 ≈ 2×基础）支持室性；仅在形态处于边缘时作为辅助判据
            let type: EctopicType = strong || (mild && (comp ?? 0) >= 0.95) ? .pvc : .pac
            out.events.append(EctopicEvent(beatIndex: bi, type: type, prematurity: rr[i] / base,
                                           compensation: comp, widthRatio: wr, correlation: corr))
            used[i] = true
            out.eventRR.insert(i)
            if hasNext {
                out.eventRR.insert(i + 1)                // 早搏之后的间期同样不是 NN
                if comp != nil { used[i + 1] = true }
            }
        }

        // 节律模式（相邻早搏的心搏间隔）
        let deltas = zip(out.events, out.events.dropFirst()).map { $1.beatIndex - $0.beatIndex }
        func longestRun(_ d: Int) -> Int {
            var best = 0, cur = 0
            for x in deltas { cur = x == d ? cur + 1 : 0; best = max(best, cur) }
            return best
        }
        if longestRun(1) >= 2 { out.pattern = .run }
        else if longestRun(2) >= 3 { out.pattern = .bigeminy }
        else if longestRun(3) >= 3 { out.pattern = .trigeminy }
        else if longestRun(1) >= 1 { out.pattern = .couplet }
        return out
    }

    /// 「检出规律的 P 波」是否可信。
    ///
    /// 不能只看综合分数：综合分数含位置 MAD 与众数比例，而 f 波在固定 PR 位置聚簇时
    /// 同样能拿到高分（实测慢心室率房颤样本 mad=23ms、frac=0.61，综合分 0.46，
    /// 被当作规律 P 波把房颤分数从 93 压到 25 而漏判）。
    /// 真正的窦性 P 波位置极其紧致（实测 RSA 样本 mad≈2ms、frac=1.00），
    /// 因此以位置紧致度 + 众数比例 + 幅度三者共同判定。
    static func hasGenuineRegularP(_ a: AtrialAssessment) -> Bool {
        a.isEvaluable && a.fractionInBand >= 0.80 && a.posMadMs <= 12 && a.ampFactor >= 0.5
    }

    // MARK: - P 波一致性（剔除早搏后评估）

    /// 单搏 P 波候选：beat = peaks 下标，sample = P 峰采样下标，pos = P 峰距 R 的毫秒数。
    struct PRow { let beat: Int; let sample: Int; let pos: Double; let sm: [Double]; let med: Double; let noise: Double }

    /// 逐搏找 P 波隆起：R 前 360–50 ms 窗，去线性趋势 + 高斯平滑，取 R 前 300–90 ms 内最高的局部极大。
    /// 前一 RR < 0.52 s（心率过快，T 波与 P 波重叠）的心搏不评估。
    static func pWaveRows(_ base: [Float], fs: Double, peaks: [Int], excluded: Set<Int>,
                          zeroPhase: Bool = true) -> [PRow] {
        guard peaks.count >= 2 else { return [] }
        let hp = SignalPreprocessor.removeBaseline(base, fs: fs)
        let band = zeroPhase ? bandpassZeroPhase(hp, fs: fs, low: 0.7, high: 15) : bandpass(hp, fs: fs, low: 0.7, high: 15)
        let w0 = Int((0.36 * fs).rounded()), w1 = Int((0.05 * fs).rounded())
        let s0 = w0 - Int((0.30 * fs).rounded()), s1 = w0 - Int((0.09 * fs).rounded())
        let sigma = max(2, 0.018 * fs)
        var rows: [PRow] = []
        for i in peaks.indices.dropFirst() where !excluded.contains(i) {
            let r = peaks[i]
            guard Double(r - peaks[i - 1]) / fs >= 0.52, r - w0 >= 0, r - w1 < band.count else { continue }
            let seg = (r - w0)..<(r - w1)
            let L = seg.count
            guard L >= 24 else { continue }
            var y = seg.map { Double(band[$0]) }
            var sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0
            for k in 0..<L { let x = Double(k); sx += x; sy += y[k]; sxx += x * x; sxy += x * y[k] }
            let den = Double(L) * sxx - sx * sx
            let b = den != 0 ? (Double(L) * sxy - sx * sy) / den : 0
            let a = (sy - b * sx) / Double(L)
            for k in 0..<L { y[k] -= a + b * Double(k) }
            let sm = smoothGauss(y, sigma: sigma)
            let med = median(y)
            let noise = max(1e-9, madSigma(y))
            var best = -Double.infinity, bi = -1
            for k in max(1, s0)..<max(max(1, s0), min(L - 2, s1))
            where sm[k] > sm[k - 1] && sm[k] >= sm[k + 1] && sm[k] - med > best {
                best = sm[k] - med; bi = k
            }
            if bi >= 0 {
                rows.append(PRow(beat: i, sample: r - w0 + bi, pos: Double(w0 - bi) / fs * 1000,
                                 sm: sm, med: med, noise: noise))
            }
        }
        return rows
    }

    /// 每搏 P 峰的采样下标（与 peaks 对齐；未找到为 nil）。供基准与 P 波形态分析使用。
    public static func pWavePeaks(_ base: [Float], fs: Double, peaks: [Int]) -> [Int?] {
        var out = [Int?](repeating: nil, count: peaks.count)
        for row in pWaveRows(base, fs: fs, peaks: peaks, excluded: []) where row.beat < out.count { out[row.beat] = row.sample }
        return out
    }

    /// 逐搏 P 波形状（与 peaks 对齐）：R 前 300–60 ms 的零相位带通段，去线性趋势后与本记录正常心搏的
    /// 中位 P 波模板比较。
    /// - corr：与模板的相关系数（形态是否相同）；
    /// - amp：对模板的回归系数（1 = 同样的 P 波，≈0 = 没有，<0 = 倒置）；
    /// - snr：模板峰峰值 / 正常心搏残差 σ（本记录 P 波是否看得清，同一记录各搏相同）。
    /// 房早的 P 波起源异位，形态与窦性 P 不同或埋在前一个 T 波里；室早前没有相关的 P 波。
    /// 模板只用形态正常、前 RR 在中位 RR ±10% 内、前 RR ≥ 0.5 s 的心搏（至少 5 个），否则全部返回 nil。
    struct PShape { var corr: [Double?]; var amp: [Double?]; var snr: Double }

    static func pWaveShape(_ base: [Float], fs: Double, peaks: [Int], morph: Morphology) -> PShape {
        let n = peaks.count
        var out = PShape(corr: [Double?](repeating: nil, count: n), amp: [Double?](repeating: nil, count: n), snr: 0)
        guard n >= 6, morph.corr.count == n else { return out }
        let band = bandpassZeroPhase(SignalPreprocessor.removeBaseline(base, fs: fs), fs: fs, low: 0.7, high: 15)
        let a0 = Int((0.30 * fs).rounded()), a1 = Int((0.06 * fs).rounded()), L = a0 - a1
        guard L >= 16 else { return out }
        func seg(_ r: Int) -> [Double]? {
            guard r - a0 >= 0, r - a1 <= band.count else { return nil }
            var y = ((r - a0)..<(r - a1)).map { Double(band[$0]) }
            var sx = 0.0, sy = 0.0, sxx = 0.0, sxy = 0.0
            for k in 0..<L { let x = Double(k); sx += x; sy += y[k]; sxx += x * x; sxy += x * y[k] }
            let den = Double(L) * sxx - sx * sx
            let b = den != 0 ? (Double(L) * sxy - sx * sy) / den : 0
            let a = (sy - b * sx) / Double(L)
            for k in 0..<L { y[k] -= a + b * Double(k) }
            return y
        }
        let segs = peaks.map(seg)
        let rr = (1..<n).map { Double(peaks[$0] - peaks[$0 - 1]) / fs }
        let medRR = median(rr)
        let normal = (0..<n).filter { i in
            guard i >= 1, segs[i] != nil else { return false }
            let wr = (morph.widths[i] ?? morph.baseWidth) / max(1e-3, morph.baseWidth)
            let r = rr[i - 1]
            return morph.corr[i] >= 0.90 && wr < 1.3 && r >= 0.5 && abs(r - medRR) <= 0.10 * medRR
        }
        guard normal.count >= 5 else { return out }
        let tmpl = (0..<L).map { k in median(normal.map { segs[$0]![k] }) }
        let tm = mean(tmpl)
        let td = tmpl.map { $0 - tm }
        let tvar = td.reduce(0) { $0 + $1 * $1 }
        guard tvar > 1e-12 else { return out }
        var resid: [Double] = []
        for i in normal { for k in 0..<L { resid.append(segs[i]![k] - tmpl[k]) } }
        out.snr = ((tmpl.max() ?? 0) - (tmpl.min() ?? 0)) / max(1e-9, madSigma(resid))
        for i in 0..<n {
            guard let s = segs[i] else { continue }
            let sm = mean(s)
            var num = 0.0, sv = 0.0
            for k in 0..<L { let d = s[k] - sm; num += d * td[k]; sv += d * d }
            out.corr[i] = sv > 1e-12 ? num / sqrt(sv * tvar) : 0
            out.amp[i] = num / tvar
        }
        return out
    }

    /// P 波一致性（剔除早搏后评估）。三项：
    /// - 位置紧致度（MAD ≤ 14 ms → 1，≥ 25 ms → 0）；
    /// - 众数比例（±35 ms 内占比 30% → 0，65% → 1）；
    /// - 固定 PR 位置的隆起幅度（噪声 σ 的 0.3 → 0，0.9 → 1）——防止"位置稳定但其实没有 P 波"的伪一致。
    /// 旧版只用众数比例，f 波偶尔聚成伪众数会把房颤判成"有规律 P 波"。
    static func atrialActivity(_ base: [Float], fs: Double, peaks: [Int], excluded: Set<Int>,
                               zeroPhase: Bool = true) -> AtrialAssessment {
        let none = AtrialAssessment(score: 0, medianPRms: 0, fractionInBand: 0, isEvaluable: false,
                                   posFactor: 0, ampFactor: 0, beatCount: 0, posMadMs: 0)
        guard peaks.count >= 6 else { return none }
        let rows = pWaveRows(base, fs: fs, peaks: peaks, excluded: excluded, zeroPhase: zeroPhase)
        let w0 = Int((0.36 * fs).rounded())
        guard rows.count >= 5 else { return none }

        let poss = rows.map { $0.pos }
        let medPos = median(poss)
        let posMad = median(poss.map { abs($0 - medPos) })
        var bins: [Int: Int] = [:]
        for p in poss { bins[Int((p / 10).rounded()), default: 0] += 1 }
        let modeBin = bins.max { a, b in
            a.value != b.value ? a.value < b.value : abs(Double(a.key) * 10 - medPos) > abs(Double(b.key) * 10 - medPos)
        }?.key ?? Int((medPos / 10).rounded())
        let modePos = Double(modeBin) * 10
        let fracIn = Double(poss.filter { abs($0 - modePos) <= 35 }.count) / Double(poss.count)

        let fixedIdx = Int((Double(w0) - modePos / 1000 * fs).rounded())
        // 隆起幅度以窗口内噪声 σ 归一（与 Web 版 analysis.js 一致）。
        // 曾尝试改用「R 波幅度」归一以压制 f 波聚簇，但实测把窦性的 atrial 分数从 1.00 压到 0.20，
        // 而早搏检测的可靠性判据要求 atrial ≥ 0.45 —— 结果是室早/房早全部漏检、
        // 呼吸性心律不齐被判成房颤。已回退到噪声归一。
        let ampFixed = median(rows.map { row in
            let k = max(1, min(row.sm.count - 2, fixedIdx))
            return (row.sm[k] - row.med) / row.noise
        })
        let fPos = 0.55 * clamp01((25 - posMad) / 11) + 0.45 * clamp01((fracIn - 0.30) / 0.35)
        let fAmp = clamp01((ampFixed - 0.3) / 0.6)
        return AtrialAssessment(score: fPos * fAmp, medianPRms: modePos, fractionInBand: fracIn, isEvaluable: true,
                                 posFactor: fPos, ampFactor: fAmp, beatCount: rows.count, posMadMs: posMad)
    }

    // MARK: - HRV（NN 间期）

    /// 时域 HRV。相邻差只在连续 NN 段内计算，避免跨越剔除点的假跳变。
    static func hrvNN(_ nn: [Double], runs: [[Double]]) -> HRVMetrics {
        guard nn.count >= 2 else {
            return HRVMetrics(meanHR: 0, meanRR: nn.first ?? 0, sdnn: 0, rmssd: 0, pnn50: 0, cv: 0, sd1: 0, maxJump: 0)
        }
        var diffs = runs.flatMap { r in zip(r.dropFirst(), r).map { $0 - $1 } }
        if diffs.isEmpty { diffs = zip(nn.dropFirst(), nn).map { $0 - $1 } }
        let m = mean(nn)
        let sdnn = sqrt(variance(nn))
        let rmssd = sqrt(mean(diffs.map { $0 * $0 }))
        let pnn50 = 100 * Double(diffs.filter { abs($0) > 0.05 }.count) / Double(max(1, diffs.count))
        return HRVMetrics(meanHR: m > 0 ? 60 / m : 0, meanRR: m, sdnn: sdnn, rmssd: rmssd, pnn50: pnn50,
                          cv: m > 0 ? sdnn / m : 0, sd1: sqrt(variance(diffs) / 2),
                          maxJump: diffs.map { abs($0) }.max() ?? 0)
    }

    // MARK: - 房颤评分

    /// RR 不规则度（0–70）+ P 波调节 → 0–100。
    /// 与旧版的区别：RMSSD / SD1 / 最大跳变 / pNNx 全部除以平均 RR（心率归一化）。
    /// 绝对 ms 值随心率下降而变小：同样"绝对不规则"的房颤，心室率 110 时 RMSSD 只有 70 时的约 60%，
    /// 旧版会把快心室率房颤打低分。阈值换算点取 70 bpm（RR 0.85 s），在该心率下与旧版等价。
    static func afScore(evalRR: [Double], runs: [[Double]], atrial: AtrialAssessment,
                        periodic: Bool, ectopyCoverage: Double, usedSinus: Bool) -> AFAssessment {
        var diffs = runs.flatMap { r in zip(r.dropFirst(), r).map { $0 - $1 } }
        if diffs.isEmpty { diffs = zip(evalRR.dropFirst(), evalRR).map { $0 - $1 } }
        let m = mean(evalRR)
        guard m > 0, !diffs.isEmpty else {
            return AFAssessment(score: 0, irregularity: 0, periodic: periodic, usedSinusRR: usedSinus,
                                ectopyCapped: false, cv: 0, nRMSSD: 0, evaluatedIntervals: evalRR.count)
        }
        let cv = sqrt(variance(evalRR)) / m
        let nRMSSD = sqrt(mean(diffs.map { $0 * $0 })) / m
        let pNNx = 100 * Double(diffs.filter { abs($0) > 0.06 * m }.count) / Double(diffs.count)
        let nSD1 = sqrt(variance(diffs) / 2) / m
        let nJump = (diffs.map { abs($0) }.max() ?? 0) / m

        var irr = 20 * ramp(cv, 0.08, 0.16) + 15 * ramp(nRMSSD, 0.047, 0.106)
            + 10 * ramp(pNNx, 15, 40) + 15 * ramp(nSD1, 0.041, 0.094) + 10 * ramp(nJump, 0.18, 0.41)
        if periodic { irr *= 0.45 }             // 规律的不规则（二联律 / 三联律）不是房颤

        var score: Double
        if !atrial.isEvaluable {
            score = irr / 0.7
        } else {
            // 「规律 P 波」是否可信，不能只看综合分数：
            // 综合分数里含位置 MAD 与众数比例两个因子，而 f 波在固定 PR 位置聚簇时
            // 同样能得到很高的分数（实测慢心室率房颤样本：mad=23ms、frac=0.61，
            // 综合分 0.46，被当作"规律 P 波"把房颤分数从 93 压到 25 而漏判）。
            // 真正的窦性 P 波位置极其紧致（实测 RSA 样本 mad≈2ms、frac=1.00），
            // 因此以**位置紧致度 + 众数比例 + 幅度**三者共同判定 P 波是否可信。
            let genuineRegularP = hasGenuineRegularP(atrial)
            if genuineRegularP {
                score = irr * 0.35              // 确有规律 P 波 → 大幅降权
            } else {
                // 无可信的规律 P 波：P 波证据越弱，越不应把房颤压下去。
                // （同时覆盖"节律不规则却检出规律 P 波"的冲突情形——二者生理上不可共存，
                //   此时以 RR 不规则为主导证据。）
                let deficit = 1 - clamp01(atrial.score / 0.45)
                var add = 30 * deficit
                if irr < 12 { add = min(add, 8) }   // 高度规则时 P 波不可见更可能是低电压，而非房颤
                score = irr + add
            }
        }
        var capped = false
        if ectopyCoverage > 0.35 && hasGenuineRegularP(atrial) && score > 28 {
            score = 28; capped = true           // 不规则主要由早搏解释
        }
        return AFAssessment(score: max(0, min(100, score.rounded())), irregularity: irr, periodic: periodic,
                            usedSinusRR: usedSinus, ectopyCapped: capped, cv: cv, nRMSSD: nRMSSD,
                            evaluatedIntervals: evalRR.count)
    }

    // MARK: - 主入口

    /// 完整节律分析（详情页、列表徽章、管线共用同一入口，保证计数一致）。
    /// `base` 为去基线后的信号（mV）。
    /// 逐搏提前度（以 NN 间期为基准）：前 RR / 附近「两端都是正常形态心搏」的 RR 中位数。
    /// 频发早搏时，普通的局部中位 RR 混入了联律间期和代偿间期，真实早搏看起来不够提前；
    /// 只用 N-N 间期做基准（de Chazal 2004 等用的 local / average RR 思路）可避免这种污染。
    /// 返回与 peaks 对齐的数组；无法计算时为 1。
    static func nnPrematurity(peaks: [Int], fs: Double, morph: Morphology) -> [Double] {
        let n = peaks.count
        var out = [Double](repeating: 1, count: n)
        guard n >= 4, morph.corr.count == n else { return out }
        let normal = (0..<n).map { i -> Bool in
            let wr = (morph.widths[i] ?? morph.baseWidth) / max(1e-3, morph.baseWidth)
            return morph.corr[i] >= 0.90 && wr < 1.3 && morph.ampRatio[i] > 0.6 && morph.ampRatio[i] < 1.6
        }
        let rr = (1..<n).map { Double(peaks[$0] - peaks[$0 - 1]) / fs }   // rr[j] 结束于 peaks[j + 1]
        let nnIdx = rr.indices.filter { normal[$0] && normal[$0 + 1] && rr[$0] > 0.3 && rr[$0] < 2.0 }
        guard nnIdx.count >= 3 else { return out }
        let globalNN = median(nnIdx.map { rr[$0] })
        for k in 1..<n {
            // 前后各取最近的 4 个 NN 间期（不含本搏前后两个间期）
            let near = nnIdx.filter { $0 != k - 1 && $0 != k }
                .sorted { abs($0 - k) < abs($1 - k) }.prefix(8).map { rr[$0] }
            let ref = near.count >= 3 ? median(Array(near)) : globalNN
            if ref > 0 { out[k] = rr[k - 1] / ref }
        }
        return out
    }

    /// R 峰各校正步骤的结果（基准用来定位漏检心搏在哪一步丢失）。
    public struct PeakStages: Sendable {
        public let raw, rejected, merged, recovered, final: [Int]
        let artifactSpans: [ClosedRange<Int>]
    }

    public static func peakStages(_ base: [Float], fs: Double) -> PeakStages {
        let raw = detectRPeaks(base, fs: fs)
        let rejected = rejectFalsePeaks(base, fs, raw)
        let merged = mergeSplitPeaks(base, fs, rejected)
        let recovered = recoverMissedBeats(base, fs, merged)
        var peaks = recovered

        // 伪差心搏剔除（两轮）；跨越伪差的间期不可用于节律统计
        var artifactSpans: [ClosedRange<Int>] = []
        for _ in 0..<2 where peaks.count >= 8 {
            let rrP = zip(peaks, peaks.dropFirst()).map { Double($1 - $0) / fs }
            let flags = flagArtifactBeats(rrP, morphology(base, fs, peaks))
            let kept = peaks.indices.filter { !flags[$0] }.map { peaks[$0] }
            let dropped = peaks.indices.filter { flags[$0] }.map { peaks[$0] }
            guard !dropped.isEmpty, kept.count >= 6 else { break }
            let h = Int((0.45 * fs).rounded())
            artifactSpans += dropped.map { max(0, $0 - h)...min(base.count - 1, $0 + h) }
            peaks = kept
        }
        return PeakStages(raw: raw, rejected: rejected, merged: merged, recovered: recovered, final: peaks,
                          artifactSpans: artifactSpans)
    }

    public static func analyzeRhythm(_ base: [Float], fs: Double) -> RhythmReport {
        let st = peakStages(base, fs: fs)
        let raw = st.raw
        var peaks = st.recovered
        let corrected = abs(peaks.count - raw.count)
        let artifactSpans = st.artifactSpans
        peaks = st.final

        let rr = zip(peaks, peaks.dropFirst()).map { Double($1 - $0) / fs }
        let rrValid = rr.indices.map { i in
            !artifactSpans.contains { peaks[i + 1] >= $0.lowerBound && peaks[i] <= $0.upperBound }
        }
        let morph = morphology(base, fs, peaks)
        let premNN = nnPrematurity(peaks: peaks, fs: fs, morph: morph)
        let pShape = pWaveShape(base, fs: fs, peaks: peaks, morph: morph)

        // 形态不可靠：首尾搏、记录首尾 0.7 s 内（窗口截断）
        var invalid = rr.indices.map { !rrValid[$0] }
        for i in rr.indices {
            let b = i + 1
            if b == peaks.count - 1 || peaks[b] < Int(0.7 * fs) || peaks[b] > base.count - Int(0.7 * fs) {
                invalid[i] = true
            }
        }
        var ect = detectEctopy(rr: rr, morph: morph, invalid: invalid)

        // 长间歇：≥ 2 s 且非早搏代偿间期
        let pauseRR = rr.indices.filter { rrValid[$0] && rr[$0] >= pauseSeconds && !ect.eventRR.contains($0) }

        // P 波评估排除早搏心搏
        let atrial = atrialActivity(base, fs: fs, peaks: peaks, excluded: Set(ect.events.map { $0.beatIndex }))
        // 早搏可靠性门用单向滤波的 P 波评估：门的阈值是按它调的；零相位版让更多记录过门，
        // CinC 正常记录报出早搏 3.5%→8.7%。零相位版只用于 P 波定位与房颤评分。
        let atrialGate = atrialActivity(base, fs: fs, peaks: peaks, excluded: Set(ect.events.map { $0.beatIndex }),
                                        zeroPhase: false)

        // NN 间期 = 可用且不属于早搏 / 长间歇
        let nnMask = rr.indices.map { rrValid[$0] && !ect.eventRR.contains($0) && !pauseRR.contains($0) }
        let nn = rr.indices.filter { nnMask[$0] }.map { rr[$0] }
        let nnRuns = runs(rr, mask: nnMask)
        let validRR = rr.indices.filter { rrValid[$0] }.map { rr[$0] }
        let validRuns = runs(rr, mask: rrValid)

        // 早搏可靠性：基础节律规则 + **可信的**规律 P 波，或明确二联 / 三联律；
        // 否则视为房颤等本身的不规则（不能据此判定早搏）。
        let nnCV = nn.count >= 6 ? sqrt(variance(nn)) / max(1e-6, mean(nn)) : 1
        let reliable = !ect.events.isEmpty && (
            (nn.count >= 6 && nnCV < 0.10 && (!atrialGate.isEvaluable || hasGenuineRegularP(atrialGate)))
                || ect.pattern == .bigeminy || ect.pattern == .trigeminy)
        let ectopicFrac = rr.isEmpty ? 0 : Double(rr.count - nn.count) / Double(rr.count)
        let useSinus = nn.count >= 8 && ectopicFrac <= 0.45
        let per = periodicity(validRuns.max { $0.count < $1.count }.flatMap { $0.count >= 6 ? $0 : nil }
                              ?? (validRR.count >= 6 ? validRR : rr))
        let af = afScore(evalRR: useSinus ? nn : (validRR.count >= 6 ? validRR : rr),
                         runs: useSinus ? nnRuns : validRuns, atrial: atrial,
                         periodic: max(per.rho2, per.rho3) > 0.5,
                         ectopyCoverage: ectopicFrac, usedSinus: useSinus)
        // 基础节律不规则时不判定早搏。试过「保留形态明确的室早」（V0.64）：MIT-BIH 室早灵敏度 30%→54%，
        // 但 CinC 正常窦性记录报出早搏 3.5%→20.8%（单导联噪声下形态指标不可靠），已撤回。
        let gatedOut = reliable ? [] : ect.events
        // 例外：同一记录里 ≥ 3 个「宽 + 异形 + 完全代偿」的室早仍保留。三项同时满足、且重复出现，
        // 单导联噪声很难伪造。离线评估（V0.67 基准）：MIT-BIH 室早灵敏度 29.7%→33.8%、PPV 93.8%→94.5%，
        // CinC 正常记录报早搏 3.49% 不变。放宽到宽度比 1.5 会让正常记录误报升到 3.51%，未采用。
        let clearPVC = ect.events.filter {
            $0.widthRatio >= 1.6 && $0.correlation < 0.80 && ($0.compensation ?? 0) >= 0.95
        }
        // V0.69 放宽（正常记录报早搏上限由 3.5% 放宽到 4.5%，离线网格搜索选出）：
        // - 频发室早本身会让节律不规则而过不了门：同一记录 ≥ 4 个「提前 + 形态异常（相关 < 0.80）+ 不窄于基础 QRS」仍报室早；
        // - 房颤分数低（≤ 20）时，≥ 2 个「明显提前（< 0.80）+ 形态正常 + 近完全代偿」的心搏仍报房早。
        // 离线估计：MIT-BIH 室早灵敏度 33.8%→45.8%（PPV 94.5%），房早 8.6%→10.2%；CinC 正常记录报早搏 3.49%→3.98%。
        // 要求其后有长间期（compensation 非 nil）：插入性 / 尾搏候选多为伪差，离线评估时也不含这类心搏
        let broadPVC = ect.events.filter { $0.correlation < 0.80 && $0.widthRatio >= 1.0 && $0.compensation != nil }
        let clearPAC = af.score <= 20 ? ect.events.filter {
            $0.type == .pac && $0.prematurity < 0.80 && ($0.compensation ?? 0) >= 0.85 && $0.correlation >= 0.90
        } : []
        if !reliable {
            var kept: [Int: EctopicEvent] = [:]
            func keep(_ list: [EctopicEvent], as type: EctopicType) {
                for e in list where kept[e.beatIndex] == nil {
                    kept[e.beatIndex] = EctopicEvent(beatIndex: e.beatIndex, type: type, prematurity: e.prematurity,
                                                     compensation: e.compensation, widthRatio: e.widthRatio,
                                                     correlation: e.correlation)
                }
            }
            if clearPVC.count >= 3 { keep(clearPVC, as: .pvc) }
            if broadPVC.count >= 4 { keep(broadPVC, as: .pvc) }
            if clearPAC.count >= 2 { keep(clearPAC, as: .pac) }
            var out = EctopyDetection()
            out.events = kept.values.sorted { $0.beatIndex < $1.beatIndex }
            ect = out
        }
        // V0.70 P 波形状：QRS 正常但明显提前、且其前 P 波与本记录正常 P 波模板形状不同（相关 < 0.5）的心搏 = 房早证据。
        // 只在 P 波模板清楚（SNR ≥ 7）时用，同一记录 ≥ 2 个才报。提前度与基准 beats.csv 同口径（前后各 4 个 RR 的中位数）。
        // 离线估计（MIT-BIH，CinC 正常记录）：房早灵敏度 10.2%→14.0%、PPV 60.8%→62.3%，正常记录报早搏 4.02%→4.47%。
        if pShape.snr >= 7 && peaks.count >= 4 {
            let have = Set(ect.events.map { $0.beatIndex })
            var cand: [EctopicEvent] = []
            for k in 1..<(peaks.count - 1) where !have.contains(k) && k < morph.corr.count {
                let lo = max(0, k - 5), hi = min(rr.count - 1, k + 4)
                var nb: [Double] = []
                for j in lo...hi where j != k - 1 && j != k { nb.append(rr[j]) }
                nb.sort()
                guard !nb.isEmpty, let pc = pShape.corr[k] else { continue }
                let med: Double = nb[nb.count / 2]
                let prem: Double = rr[k - 1] / med
                let post: Double = rr[k] / med
                let width: Double = morph.widths[k] ?? morph.baseWidth
                let wr: Double = width / max(1e-3, morph.baseWidth)
                guard prem < 0.85, morph.corr[k] >= 0.85, wr < 1.3, pc < 0.5 else { continue }
                cand.append(EctopicEvent(beatIndex: k, type: .pac, prematurity: prem,
                                         compensation: post > 1 ? (prem + post) / 2 : nil,
                                         widthRatio: wr, correlation: morph.corr[k]))
            }
            if cand.count >= 2 {
                var out = EctopyDetection()
                out.events = (ect.events + cand).sorted { $0.beatIndex < $1.beatIndex }
                out.pattern = ect.pattern
                out.eventRR = ect.eventRR
                ect = out
            }
        }
        // V0.72 房早逐搏模型：候选心搏（提前 < 0.95、NN 提前 < 0.95、相关 < 0.85 或宽度比 ≥ 1.3）用 PACModel 打分，
        // 分数超过阈值即报房早，替换规则层的房早判定。室早判定不变。特征与基准 beats.csv 同口径。
        // 阈值按「与室早规则合计后 CinC 正常记录报早搏 ≤ 4.5%」选定。离线 4 折交叉验证（INCART，按病人留出）：
        // 房早灵敏度 52%→71.5%、PPV 64%→80.4%；单次 30 秒记录检出 46%→74%，只有 1 个房早时 23%→56%。
        if peaks.count >= 4 {
            var modelPAC: [EctopicEvent] = []
            for k in 1..<(peaks.count - 1) where k < morph.corr.count {
                let lo = max(0, k - 5), hi = min(rr.count - 1, k + 4)
                var nb: [Double] = []
                for j in lo...hi where j != k - 1 && j != k { nb.append(rr[j]) }
                nb.sort()
                guard !nb.isEmpty else { continue }
                let med: Double = nb[nb.count / 2]
                let prem: Double = rr[k - 1] / med
                let post: Double = rr[k] / med
                let width: Double = morph.widths[k] ?? morph.baseWidth
                let wr: Double = width / max(1e-3, morph.baseWidth)
                let pnn: Double = k < premNN.count ? premNN[k] : 1
                guard prem < 0.95 || pnn < 0.95 || morph.corr[k] < 0.85 || wr >= 1.3 else { continue }
                let f: [Double] = [prem, post, wr, morph.corr[k], morph.ampRatio[k], morph.qrsArea[k], morph.tArea[k],
                                   pnn, pShape.corr[k] ?? -9, pShape.amp[k] ?? -9, pShape.snr]
                guard PACModel.score(f) > PACModel.threshold else { continue }
                modelPAC.append(EctopicEvent(beatIndex: k, type: .pac, prematurity: prem,
                                             compensation: post > 1 ? (prem + post) / 2 : nil,
                                             widthRatio: wr, correlation: morph.corr[k]))
            }
            let pvc = ect.events.filter { $0.type == .pvc }
            let taken = Set(modelPAC.map { $0.beatIndex })
            var out = EctopyDetection()
            out.events = (pvc.filter { !taken.contains($0.beatIndex) } + modelPAC).sorted { $0.beatIndex < $1.beatIndex }
            out.pattern = ect.pattern
            out.eventRR = ect.eventRR
            ect = out
        }

        var labels = [BeatLabel](repeating: .normal, count: peaks.count)
        for e in ect.events where e.beatIndex < labels.count { labels[e.beatIndex] = e.type == .pvc ? .pvc : .pac }
        for i in pauseRR where i + 1 < labels.count { labels[i + 1] = .postPause }

        let statRR = validRR.count >= 6 ? validRR : rr
        let meanRR = mean(statRR)
        let summary = EctopySummary(
            count: ect.events.count,
            burden: peaks.isEmpty ? 0 : Double(ect.events.count) / Double(peaks.count),
            prematureRates: ect.events.map { $0.prematurity },
            pvc: ect.events.filter { $0.type == .pvc }.count,
            pac: ect.events.filter { $0.type == .pac }.count,
            pattern: ect.pattern,
            pauses: pauseRR.count,
            longestPause: pauseRR.map { rr[$0] }.max() ?? 0,
            events: ect.events,
            reliable: reliable,
            gatedOut: gatedOut,
            gateNNCV: nnCV, gatePEvaluable: atrialGate.isEvaluable, gatePGenuine: hasGenuineRegularP(atrialGate))

        return RhythmReport(
            peaks: peaks, rr: rr, labels: labels, nnMask: nnMask,
            meanHR: meanRR > 0 ? 60 / meanRR : 0,
            minHR: statRR.max().map { 60 / $0 } ?? 0,
            maxHR: statRR.min().map { 60 / $0 } ?? 0,
            hrv: hrvNN(nn.count >= 2 ? nn : statRR, runs: nn.count >= 2 ? nnRuns : validRuns),
            atrial: atrial, ectopy: summary, af: af,
            artifactBeats: artifactSpans.count, correctedBeats: corrected,
            beatWidthRatio: morph.widths.map { ($0 ?? morph.baseWidth) / max(1e-3, morph.baseWidth) },
            beatCorr: morph.corr, beatAmpRatio: morph.ampRatio,
            beatQRSArea: morph.qrsArea, beatTArea: morph.tArea, beatPremNN: premNN,
            beatPCorr: pShape.corr, beatPAmp: pShape.amp, pTemplateSNR: pShape.snr)
    }
}
