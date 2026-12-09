import Foundation

/// 规则层：R 峰检测 + HRV + P 波位置一致性 + 结论融合。
///
/// 这是 Web 版 `js/analysis.js`（约 1200 行）的核心子集移植，用途有两个：
/// 1. **安全网**：模型不可用、或模型置信度低时仍有可解释的兜底结论；
/// 2. **解释层**：注册资料需要"可解释的算法描述"，纯端到端黑箱不满足。
///
/// ⚠️ 移植后必须用 `Tests/` 里的 golden 数据与 JS 版逐条比对，验收标准是
/// 心率误差 ≤1 bpm、结论一致、早搏计数一致。不要凭肉眼判断"看起来对"。
public enum RuleEngine {

    // MARK: - 二阶节（RBJ Cookbook）

    struct Biquad {
        let b0, b1, b2, a1, a2: Double

        static func lowpass(fs: Double, f0: Double, q: Double = 0.7071) -> Biquad {
            let w0 = 2 * Double.pi * f0 / fs
            let cw = cos(w0), sw = sin(w0), alpha = sw / (2 * q)
            let a0 = 1 + alpha
            return Biquad(b0: (1 - cw) / 2 / a0, b1: (1 - cw) / a0, b2: (1 - cw) / 2 / a0,
                          a1: -2 * cw / a0, a2: (1 - alpha) / a0)
        }

        static func highpass(fs: Double, f0: Double, q: Double = 0.7071) -> Biquad {
            let w0 = 2 * Double.pi * f0 / fs
            let cw = cos(w0), sw = sin(w0), alpha = sw / (2 * q)
            let a0 = 1 + alpha
            return Biquad(b0: (1 + cw) / 2 / a0, b1: -(1 + cw) / a0, b2: (1 + cw) / 2 / a0,
                          a1: -2 * cw / a0, a2: (1 - alpha) / a0)
        }

        func apply(_ x: [Float]) -> [Float] {
            var out = [Float](repeating: 0, count: x.count)
            var x1 = 0.0, x2 = 0.0, y1 = 0.0, y2 = 0.0
            for i in 0..<x.count {
                let xn = Double(x[i])
                let yn = b0 * xn + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2
                x2 = x1; x1 = xn; y2 = y1; y1 = yn
                out[i] = Float(yn)
            }
            return out
        }
    }

    static func bandpass(_ x: [Float], fs: Double, low: Double, high: Double) -> [Float] {
        let hp = Biquad.highpass(fs: fs, f0: low)
        let lp = Biquad.lowpass(fs: fs, f0: high)
        var y = x
        for _ in 0..<2 { y = hp.apply(y) }     // 4 阶
        for _ in 0..<2 { y = lp.apply(y) }
        return y
    }

    /// 零相位带通（正向 + 反向各滤一次，幅频与 bandpass 相同、无相位延迟）。用于 P 波定位：
    /// 单向滤波让 P 峰整体延后约 19 ms（QT 数据库基准）。
    static func bandpassZeroPhase(_ x: [Float], fs: Double, low: Double, high: Double) -> [Float] {
        let hp = Biquad.highpass(fs: fs, f0: low), lp = Biquad.lowpass(fs: fs, f0: high)
        let fwd = lp.apply(hp.apply(x))
        return Array(lp.apply(hp.apply(Array(fwd.reversed()))).reversed())
    }

    // MARK: - 统计工具

    static func mean(_ v: [Double]) -> Double { v.isEmpty ? 0 : v.reduce(0, +) / Double(v.count) }

    static func percentile(_ v: [Double], _ p: Double) -> Double {
        guard !v.isEmpty else { return 0 }
        let s = v.sorted()
        let idx = min(s.count - 1, max(0, Int(Double(s.count) * p)))
        return s[idx]
    }

    // MARK: - R 峰检测

    /// 局部自适应阈值的 Pan-Tompkins 变体。
    ///
    /// 为什么不用全局阈值：真实记录常在开头有一段 2 mV 伪差，会把全局 p99 抬高十几倍，
    /// 之后的正常心搏整段漏检（实测过心率被算成 0 的案例）。
    public static func detectRPeaks(_ base: [Float], fs: Double) -> [Int] {
        let n = base.count
        guard n > Int(2 * fs) else { return [] }

        // 1) 5–15 Hz 带通 → 5 点微分 → 平方 → 150 ms 中心滑动平均
        let filt = bandpass(base, fs: fs, low: 5, high: 15)
        var diff = [Float](repeating: 0, count: n)
        for i in 2..<(n - 2) {
            diff[i] = (-filt[i - 2] - 2 * filt[i - 1] + 2 * filt[i + 1] + filt[i + 2]) / Float(8 / fs)
        }
        var energy = [Double](repeating: 0, count: n)
        var prefix = [Double](repeating: 0, count: n + 1)
        for i in 0..<n {
            energy[i] = Double(diff[i]) * Double(diff[i])
            prefix[i + 1] = prefix[i] + energy[i]
        }
        let half = max(1, Int(0.075 * fs))
        var integ = [Double](repeating: 0, count: n)
        for i in 0..<n {
            let a = max(0, i - half), b = min(n, i + half + 1)
            integ[i] = (prefix[b] - prefix[a]) / Double(b - a)
        }

        // 2) 局部阈值：0.5 s 块 p90 → ±1.5 s 邻域中位数 × 0.65
        let blk = max(64, Int(0.5 * fs))
        let nBlk = (n + blk - 1) / blk
        var blkP90 = [Double](repeating: 0, count: nBlk)
        for b in 0..<nBlk {
            var arr: [Double] = []
            var q = b * blk
            while q < min(n, (b + 1) * blk) { arr.append(integ[q]); q += 2 }
            blkP90[b] = arr.isEmpty ? 0 : percentile(arr, 0.90)
        }
        var blkBase = [Double](repeating: 0, count: nBlk)
        for b in 0..<nBlk {
            let lo = max(0, b - 3), hi = min(nBlk - 1, b + 3)
            blkBase[b] = percentile(Array(blkP90[lo...hi]), 0.5)
        }
        let globalP50 = percentile(strideSample(integ, step: max(1, n / 20000)), 0.5)
        let floorThr = globalP50 * 4

        func threshold(at idx: Int) -> Double {
            let b = min(nBlk - 1, max(0, idx / blk))
            return max(blkBase[b] * 0.65, floorThr, 1e-9)
        }

        // 3) 候选峰（局部极大）
        var cands: [Int] = []
        for i in 2..<(n - 2) where integ[i] > integ[i - 1] && integ[i] >= integ[i + 1] && integ[i] > floorThr {
            cands.append(i)
        }

        // 4) 排序 + 不应期 + 长间歇回搜
        let refractory = Int(0.2 * fs)
        var peaks: [Int] = []
        var last: Int? = nil          // 不用 -Int.max 哨兵：idx - (-Int.max) 会整数溢出 trap
        var recentRR: [Double] = []

        for idx in cands {
            if let prev = last, idx - prev < refractory { continue }
            guard integ[idx] > threshold(at: idx) else { continue }

            if let prev = last, peaks.count >= 2, recentRR.count >= 2 {
                let avgRR = mean(Array(recentRR.suffix(4)))
                if Double(idx - prev) > 1.66 * avgRR * fs {
                    var bestV = threshold(at: prev), bestI = -1
                    // cands 升序，二分定位回搜区间，避免每次 O(n) 全扫导致整体 O(n²)
                    let lo = lowerBound(cands, prev + refractory + 1)
                    let hi = lowerBound(cands, idx - refractory)
                    // 平均 RR < 0.2 s（噪声 / 极快心率）时回搜区间可能为空，lo > hi 会让区间构造崩溃
                    for ci in lo..<max(lo, hi) {
                        let c = cands[ci]
                        if integ[c] > bestV { bestV = integ[c]; bestI = c }
                    }
                    // 试过全阈值找不到时再用半阈值回搜（V0.71 评估）：室早灵敏度 MIT-BIH +0.7、INCART +1.1 个百分点，
                    // 但 CinC 正常记录报早搏 4.49%→4.57%（超过 4.5% 上限），找回的多是噪声，未采用。
                    if bestI > 0 {
                        peaks.append(bestI)
                        recentRR.append(Double(bestI - prev) / fs)
                        last = bestI
                    }
                }
            }

            peaks.append(idx)
            if let prev = last { recentRR.append(Double(idx - prev) / fs) }
            last = idx
        }

        // 5) 精修：在去基线后的原始信号上找 ±80 ms 内 |幅值| 最大点
        //    （不能用带通结果：5–15 Hz 的相位非线性会把 R 峰挪 50–80 ms）
        let r80 = max(1, Int(0.08 * fs))
        var refined: [Int] = []
        refined.reserveCapacity(peaks.count)
        for p in peaks {
            var best = p, bv: Float = -1
            for k in max(0, p - r80)...min(n - 1, p + r80) {
                let a = abs(base[k])
                if a > bv { bv = a; best = k }
            }
            refined.append(best)
        }

        // 去重（精修后可能相邻）
        var out: [Int] = []
        for p in refined where out.last.map({ p - $0 >= Int(0.24 * fs) }) ?? true {
            out.append(p)
        }
        return out
    }

    static func strideSample(_ v: [Double], step: Int) -> [Double] {
        guard step > 1 else { return v }
        var out: [Double] = []
        out.reserveCapacity(v.count / step + 1)
        var i = 0
        while i < v.count { out.append(v[i]); i += step }
        return out
    }

    /// 升序数组里第一个 >= x 的下标（二分）。
    static func lowerBound(_ a: [Int], _ x: Int) -> Int {
        var lo = 0, hi = a.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if a[mid] < x { lo = mid + 1 } else { hi = mid }
        }
        return lo
    }

    // MARK: - 共享类型（实现见 RhythmAnalysis.swift）

    public struct HRVMetrics: Sendable {
        public let meanHR: Double
        public let meanRR: Double
        public let sdnn: Double
        public let rmssd: Double
        public let pnn50: Double
        public let cv: Double
        public let sd1: Double
        public let maxJump: Double
    }

    public struct AtrialAssessment: Sendable {
        public let score: Double        // 0–1，越高越像有规律 P 波
        public let medianPRms: Double   // P 波峰距 R 的毫秒数（众数）
        public let fractionInBand: Double
        public let isEvaluable: Bool
        /// 位置一致性因子（0–1）：P 波位置有多紧致。
        public let posFactor: Double
        /// 固定 PR 位置的隆起幅度因子（0–1）。
        public let ampFactor: Double
        /// 参与评估的心搏数。
        public let beatCount: Int
        /// P 波位置 MAD（ms）。
        public let posMadMs: Double
    }

    public struct EctopySummary: Sendable {
        public let count: Int
        public let burden: Double       // 早搏心搏占全部心搏的比例（0–1）
        public let prematureRates: [Double]
        public var pvc: Int = 0
        public var pac: Int = 0
        public var pattern: EctopyPattern? = nil
        public var pauses: Int = 0      // RR ≥ 2 s 的长间歇数
        public var longestPause: Double = 0
        public var events: [EctopicEvent] = []
        /// 基础节律是否规则到足以判定早搏（false 时只保留了形态明确的室早）
        public var reliable: Bool = true
        /// 被可靠性门丢弃的候选早搏（只供基准评估，界面不使用）
        public var gatedOut: [EctopicEvent] = []
        /// 可靠性门的输入（只供基准分析）
        public var gateNNCV: Double = 0
        public var gatePEvaluable = false
        public var gatePGenuine = false
    }

    public enum EctopicType: String, Sendable {
        case pac = "PAC"   // 房性 / 室上性早搏
        case pvc = "PVC"   // 室性早搏
    }

    /// 全部 RR 的简单时域统计（不剔除早搏；HRV 请用 `analyzeRhythm(...).hrv`）。
    public static func hrv(rr: [Double]) -> HRVMetrics {
        hrvNN(rr, runs: [rr])
    }
}
