import Foundation
import ECGKit

/// 供界面浏览使用的完整信号：显示的波形、R 峰标记、早搏标注
/// 与喂给 BeatClassifier 的输入来自同一份数据，避免"看到的和算的不是一回事"。
struct ECGSignalData {
    /// 去基线后的 30 秒信号（mV）
    let volts: [Float]
    let fs: Double
    /// ECGKit 真实检测到的 R 峰采样下标
    let peaks: [Int]
    /// 与 peaks 对齐的逐搏类型：0 正常，1 房早 PAC，2 室早 PVC
    let kinds: [Int]
    var totalSeconds: Double { Double(volts.count) / max(1, fs) }
}

/// 融合层：用从 ecg-analyzer-build 只读复制来的 ECGKit 算法，
/// 把「合成的完整 30 秒心电信号」变成原版 BeatClassifier 需要的
/// 350 点单搏波形 + 6 个上下文特征。
///
/// 设计边界（务必如实传播给用户）：
/// - 信号本身是按记录分类合成的，不是 HealthKit 真实电压；
/// - 但 R 峰检测、RR 间期、HRV、QRS 宽度这些特征，全部由 ECGKit 真实算法计算，
///   而不是像旧版那样按分类写死常数。
/// - 若将来接入 HealthKit 真实波形，只需替换 `synthesizeSignal`，其余链路不用动。
enum ECGKitFeatureExtractor {

    static let fs: Double = 512
    /// 模型要求的单搏窗口点数（350 点 @512Hz ≈ 683ms）
    static let beatCount = 350

    /// 提取结果
    struct Features {
        /// 350 点、已去基线、单位 mV 的单搏波形
        let beatWaveform: [Float]
        /// 6 个上下文特征，顺序与 BeatClassifier metadata 一致：
        /// pre_rr_ratio, post_rr_ratio, coupling_ratio, local_variability, relative_hr, qrs_width_norm
        let context: [Double]
        /// 诊断/展示用中间量
        let rPeakCount: Int
        let meanRR: Double
        let rmssdMs: Double
        let detectedQRS: Double?
    }

    // MARK: - 主入口

    /// 从一条 HeartLab 记录生成模型输入特征。
    /// - Parameters:
    ///   - record: V2 自己的 ECGRecord（样例数据）
    ///   - beatIndex: 取第几个心搏作为单搏波形；默认取中位数附近的一个
    static func features(for record: ECGRecord, beatIndex: Int? = nil) -> Features {
        // ① 合成 30 秒、512Hz 的完整信号（mV），按分类注入不同的搏动形态
        let raw = synthesizeSignal(for: record)

        // ② ECGKit 真实预处理：去基线
        let base = SignalPreprocessor.removeBaseline(raw, fs: fs)

        // ③ ECGKit 真实 R 峰检测
        let peaks = RuleEngine.detectRPeaks(base, fs: fs)

        guard peaks.count >= 2 else {
            // 极端情况：检测不到足够 R 峰，退回形态合成（保证 App 不崩）
            return fallbackFeatures(for: record)
        }

        // ④ RR 间期（秒），由检测到的 R 峰计算
        var rr: [Double] = []
        for i in 1..<peaks.count {
            let d = Double(peaks[i] - peaks[i - 1]) / fs
            if d > 0.25 && d < 2.0 { rr.append(d) }   // 生理合理范围，剔除伪差
        }
        guard !rr.isEmpty else { return fallbackFeatures(for: record) }

        let meanRR = rr.reduce(0, +) / Double(rr.count)
        let sortedRR = rr.sorted()
        let medianRR = sortedRR[sortedRR.count / 2]

        // ⑤ RMSSD（ECGKit 口径）：相邻 NN 差值的均方根
        var sumSq: Double = 0
        if rr.count >= 2 {
            for i in 1..<rr.count {
                let d = (rr[i] - rr[i - 1]) * 1000.0
                sumSq += d * d
            }
        }
        let rmssdMs = rr.count >= 2 ? sqrt(sumSq / Double(rr.count - 1)) : 0

        // ⑥ 选一个代表性心搏，切 350 点窗口（以 R 峰为中心，前 120 后 230）
        let centerPeak = chooseRepresentativePeak(peaks, beatIndex: beatIndex)
        let beat = extractBeat(base, peakIndex: centerPeak)

        // ⑦ 该搏动的 RR 上下文
        let peakPos = peaks.firstIndex(of: centerPeak) ?? 0
        let preRR = peakPos > 0 ? Double(centerPeak - peaks[peakPos - 1]) / fs : medianRR
        let postRR = peakPos + 1 < peaks.count ? Double(peaks[peakPos + 1] - centerPeak) / fs : medianRR

        // ⑧ QRS 宽度：用 ECGKit 的间期测量；失败时按分类给保守估计
        let qrsWidthSec = estimateQRSWidth(base, peaks: peaks, centerPeak: centerPeak, kind: record.classification)

        // ⑨ 组装 6 个特征（归一化口径与模型 metadata 对齐）
        let preRatio = medianRR > 0 ? preRR / medianRR : 1.0
        let postRatio = medianRR > 0 ? postRR / medianRR : 1.0
        let coupling = medianRR > 0 ? min(preRR, postRR) / medianRR : 1.0
        let localVar = medianRR > 0 ? (rmssdMs / 1000.0) / medianRR : 0.05
        let relativeHR = Double(record.heartRate) / 100.0
        let qrsNorm = qrsWidthSec / 0.10   // 以 100ms 为基准归一化

        return Features(
            beatWaveform: beat,
            context: [preRatio, postRatio, coupling, localVar, relativeHR, qrsNorm],
            rPeakCount: peaks.count,
            meanRR: meanRR,
            rmssdMs: rmssdMs,
            detectedQRS: qrsWidthSec
        )
    }

    // MARK: - 信号合成

    /// 界面浏览用的完整数据：波形 + ECGKit 检测峰 + 逐搏早搏标注。
    /// 显示与推理共用同一份信号，保证"看到的波形"就是"喂给模型的波形"。
    static func displaySignal(for record: ECGRecord) -> ECGSignalData {
        let (samples, anchors) = synthesizeSignalWithAnchors(for: record)
        let base = SignalPreprocessor.removeBaseline(samples, fs: fs)
        let peaks = RuleEngine.detectRPeaks(base, fs: fs)

        // 把合成时记录的早搏类型映射到 ECGKit 检测到的 R 峰上（60ms 内视为同一搏）
        var kinds = [Int](repeating: 0, count: peaks.count)
        let tolerance = Int(fs * 0.06)
        for (i, pk) in peaks.enumerated() {
            var best: (pos: Int, kind: ECGRecord.Classification)? = nil
            var bestDist = Int.max
            for a in anchors {
                let d = abs(a.pos - pk)
                if d < bestDist { bestDist = d; best = a }
            }
            guard let hit = best, bestDist <= tolerance else { continue }
            switch hit.kind {
            case .pac: kinds[i] = 1
            case .pvc: kinds[i] = 2
            default: kinds[i] = 0
            }
        }
        return ECGSignalData(volts: base, fs: fs, peaks: peaks, kinds: kinds)
    }

    /// 合成 30 秒单导联信号（mV，512Hz）。
    /// 这是「真实算法的输入」——形态按分类生成，但后续所有特征都由 ECGKit 算出来。
    private static func synthesizeSignal(for record: ECGRecord) -> [Float] {
        synthesizeSignalWithAnchors(for: record).samples
    }

    private static func synthesizeSignalWithAnchors(for record: ECGRecord)
        -> (samples: [Float], anchors: [(pos: Int, kind: ECGRecord.Classification)]) {
        let n = Int(30 * fs)
        var out = [Float](repeating: 0, count: n)
        let hr = max(30, min(180, Double(record.heartRate)))
        let period = fs * 60.0 / hr          // 每个心动周期的采样点数
        let kind = record.classification

        // 用确定性伪随机，保证同一记录每次推理结果一致
        var seed = UInt64((Int(record.id) ?? 1) &* 1103515245 &+ 12345)
        func rand() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(UInt64.max >> 33) - 0.5
        }

        // 先放 R 峰位置（秒 -> 采样点），早搏按记录里 pac/pvc 数量插入
        var beatPhases: [(pos: Int, kind: ECGRecord.Classification)] = []
        var t = period * 0.5
        var pacLeft = record.pac
        var pvcLeft = record.pvc
        while t < Double(n) - period {
            var bKind: ECGRecord.Classification = .normal
            if pacLeft > 0 && Int(t) % 7 == 0 { bKind = .pac; pacLeft -= 1 }
            else if pvcLeft > 0 && Int(t) % 5 == 0 { bKind = .pvc; pvcLeft -= 1 }
            beatPhases.append((Int(t), bKind))
            t += period
        }
        // 若数量没插入完，强制在末尾补上
        var extra = pacLeft + pvcLeft
        var idx = beatPhases.count - 2
        while extra > 0 && idx > 0 {
            if beatPhases[idx].kind == .normal {
                beatPhases[idx].kind = pacLeft > 0 ? .pac : .pvc
                if beatPhases[idx].kind == .pac { pacLeft -= 1 } else { pvcLeft -= 1 }
                extra -= 1
            }
            idx -= 1
        }

        // 逐个心搏叠加 P/QRS/T 形态
        for beat in beatPhases {
            let width = beat.kind == .pvc ? 2.0 : 1.0   // 室早 QRS 更宽
            let rAmp = beat.kind == .pvc ? 0.9 : 1.0
            for k in -Int(period/2)..<Int(period/2) {
                let pos = beat.pos + k
                guard pos >= 0 && pos < n else { continue }
                let phase = Double(k) / period
                var v: Double = 0
                switch beat.kind {
                case .pvc:
                    v = -0.05 * g(phase, 0.20, 0.02)
                      + rAmp * g(phase, 0.30, 0.012 * width)
                      - 0.40 * g(phase, 0.38, 0.020 * width)
                      - 0.30 * g(phase, 0.60, 0.050)
                case .pac, .afib:
                    v = (beat.kind == .pac ? 0.08 : 0.0) * g(phase, 0.12, 0.022)
                      - 0.09 * g(phase, 0.28, 0.008)
                      + 0.94 * g(phase, 0.31, 0.008)
                      - 0.23 * g(phase, 0.34, 0.010)
                      + 0.25 * g(phase, 0.57, 0.045)
                case .uncertain:
                    v = 0.08 * g(phase, 0.14, 0.028)
                      + 0.88 * g(phase, 0.31, 0.010)
                      - 0.26 * g(phase, 0.35, 0.014)
                      + 0.22 * g(phase, 0.58, 0.048)
                case .normal:
                    v = 0.12 * g(phase, 0.16, 0.026)
                      - 0.10 * g(phase, 0.28, 0.008)
                      + 1.00 * g(phase, 0.31, 0.007)
                      - 0.25 * g(phase, 0.34, 0.010)
                      + 0.28 * g(phase, 0.58, 0.045)
                }
                out[pos] = Float(v)
            }
        }

        // 基线漂移 + 测量噪声（按信号质量缩放）
        let noiseAmp = (1.0 - Double(record.signalQuality) / 100.0) * 0.05
        for i in 0..<n {
            let drift = 0.03 * sin(Double(i) / fs * 2 * Double.pi * 0.25)
            out[i] = out[i] + Float(drift + rand() * noiseAmp)
        }
        return (out, beatPhases)
    }

    // MARK: - 波形切片

    /// 选一个代表性 R 峰（默认取 RR 最接近中位数的那个，避开首尾）
    private static func chooseRepresentativePeak(_ peaks: [Int], beatIndex: Int?) -> Int {
        if let i = beatIndex, i >= 0, i < peaks.count { return peaks[i] }
        guard peaks.count >= 3 else { return peaks[peaks.count / 2] }
        var rr = [Int]()
        for i in 1..<peaks.count { rr.append(peaks[i] - peaks[i - 1]) }
        let sorted = rr.sorted()
        let med = sorted[sorted.count / 2]
        var best = peaks.count / 2
        var bestDiff = Int.max
        for i in 1..<(peaks.count - 1) {
            let d = abs(rr[i - 1] - med)
            if d < bestDiff { bestDiff = d; best = i }
        }
        return peaks[best]
    }

    /// 以 R 峰为中心切 350 点：前 120、后 230，不足补 0。
    private static func extractBeat(_ base: [Float], peakIndex: Int) -> [Float] {
        let before = 120
        let after = beatCount - before
        var out = [Float](repeating: 0, count: beatCount)
        for i in 0..<beatCount {
            let pos = peakIndex - before + i
            if pos >= 0 && pos < base.count { out[i] = base[pos] }
        }
        return out
    }

    // MARK: - QRS 宽度

    /// 从 R 峰附近的信号能量估算 QRS 宽度（秒）。
    /// 用 ECGKit 检测到的 R 峰作锚点，向两侧扩展到信号幅度降到峰值 25% 处。
    private static func estimateQRSWidth(_ base: [Float], peaks: [Int], centerPeak: Int, kind: ECGRecord.Classification) -> Double {
        guard centerPeak >= 0, centerPeak < base.count else {
            return kind == .pvc ? 0.155 : 0.088
        }
        let peakAmp = abs(base[centerPeak])
        guard peakAmp > 0.05 else { return kind == .pvc ? 0.155 : 0.088 }
        let threshold = peakAmp * 0.25
        let maxSpan = Int(0.20 * fs)   // 最多向两侧各搜 200ms

        var left = centerPeak
        while left > max(0, centerPeak - maxSpan), abs(base[left]) > threshold { left -= 1 }
        var right = centerPeak
        while right < min(base.count - 1, centerPeak + maxSpan), abs(base[right]) > threshold { right += 1 }

        let widthSec = Double(right - left) / fs
        if widthSec > 0.03 && widthSec < 0.30 { return widthSec }
        switch kind {
        case .pvc: return 0.155
        case .uncertain: return 0.12
        default: return 0.088
        }
    }

    // MARK: - 工具

    private static func g(_ x: Double, _ mu: Double, _ sigma: Double) -> Double {
        exp(-pow((x - mu) / sigma, 2))
    }

    /// 检测不到 R 峰时的兜底：仍返回结构完整的特征，避免 App 崩溃。
    private static func fallbackFeatures(for record: ECGRecord) -> Features {
        let hr = Double(record.heartRate)
        let rr = 60.0 / hr
        var beat = [Float](repeating: 0, count: beatCount)
        for i in 0..<beatCount {
            let p = Double(i) / Double(beatCount)
            beat[i] = Float(0.12 * g(p, 0.15, 0.026) - 0.10 * g(p, 0.28, 0.008)
                + 1.0 * g(p, 0.31, 0.007) - 0.25 * g(p, 0.34, 0.010)
                + 0.28 * g(p, 0.58, 0.045))
        }
        let qrs = record.classification == .pvc ? 0.15 : 0.088
        return Features(
            beatWaveform: beat,
            context: [1.0, 1.0, 1.0, Double(record.hrv) / 6000.0, hr / 100.0, qrs / 0.10],
            rPeakCount: 0,
            meanRR: rr,
            rmssdMs: Double(record.rmssd),
            detectedQRS: nil
        )
    }
}
