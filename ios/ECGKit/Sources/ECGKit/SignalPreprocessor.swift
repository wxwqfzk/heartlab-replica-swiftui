import Foundation

/// 预处理与信号质量评估。
///
/// 顺序很重要：**先算质量，再进模型**。质量差的数据喂给神经网络比喂给规则更危险——
/// 模型不会因为信噪比低就降低置信度，它会给一个很自信的错答案。
public enum SignalPreprocessor {

    // MARK: - 基础

    /// 0.8 s 滑动均值去基线（与 Web 版 `removeBaseline` 等价）。
    public static func removeBaseline(_ x: [Float], fs: Double, windowSeconds: Double = 0.8) -> [Float] {
        let w = max(1, Int((windowSeconds * fs).rounded()))
        guard x.count > w else { return x.map { $0 - (x.reduce(0, +) / Float(max(1, x.count))) } }

        // 先用中值滤波抹掉 QRS（尤其室早的宽大凸起），再做滑动均值。
        // 直接做滑动均值时，室早会在基线估计上留下一个 0.8 s 的凸起，
        // 使整段信号看起来像"基线剧烈漂移"——实测含室早的记录质量评估直接掉到 poor。
        let smoothed = medianFilter(x, window: max(3, Int((0.05 * fs).rounded())))
        let bl = baselineEstimate(smoothed, fs: fs, windowSeconds: windowSeconds)
        return (0..<x.count).map { x[$0] - bl[$0] }
    }

    /// 局部基线估计（0.8 s 滑动均值）。`removeBaseline` 减掉的就是它。
    public static func baselineEstimate(_ x: [Float], fs: Double, windowSeconds: Double = 0.8) -> [Float] {
        let w = max(1, Int((windowSeconds * fs).rounded()))
        guard x.count > w else { return [Float](repeating: 0, count: x.count) }
        var out = [Float](repeating: 0, count: x.count)
        var acc: Double = 0
        for i in 0..<x.count {
            acc += Double(x[i])
            if i >= w { acc -= Double(x[i - w]) }
            let n = Double(min(i + 1, w))
            out[i] = Float(acc / n)
        }
        return out
    }

    /// 中位数滤波（窗口 window 个采样点）。用于抹掉 QRS / 室早在基线估计上留下的凸起。
    public static func medianFilter(_ x: [Float], window: Int) -> [Float] {
        guard window > 2, x.count >= window else { return x }
        let half = window / 2
        var out = [Float](repeating: 0, count: x.count)
        for i in 0..<x.count {
            let s = max(0, i - half), e = min(x.count, i + half + 1)
            var buf = Array(x[s..<e])
            buf.sort()
            out[i] = buf[buf.count / 2]
        }
        return out
    }

    /// 线性插值重采样。
    public static func resample(_ x: [Float], from src: Double, to dst: Double) -> [Float] {
        guard src > 0, dst > 0, abs(src - dst) > 0.01, x.count > 1 else { return x }
        let ratio = dst / src
        let outCount = Int((Double(x.count) * ratio).rounded(.down))
        guard outCount > 1 else { return x }

        var out = [Float](repeating: 0, count: outCount)
        for i in 0..<outCount {
            let pos = Double(i) / ratio
            let i0 = Int(pos)
            let i1 = min(i0 + 1, x.count - 1)
            let frac = Float(pos - Double(i0))
            out[i] = x[i0] + (x[i1] - x[i0]) * frac
        }
        return out
    }

    /// 中位数（复制后排序；15 k 点量级完全可接受）。
    public static func median(_ v: [Float]) -> Float {
        guard !v.isEmpty else { return 0 }
        let s = v.sorted()
        return s[s.count / 2]
    }

    /// MAD（未乘 1.4826 的原始中位绝对偏差）。
    public static func mad(_ v: [Float]) -> Float {
        guard !v.isEmpty else { return 0 }
        let m = median(v)
        return median(v.map { abs($0 - m) })
    }

    // MARK: - 质量评估

    public struct Quality: Sendable {
        public enum Level: String, Sendable {
            case good, fair, poor
            public var zh: String {
                switch self {
                case .good: return "良好"
                case .fair: return "一般"
                case .poor: return "较差"
                }
            }
        }
        public let level: Level
        /// R 波幅度 / 基线噪声（MAD 估计）
        public let snr: Double
        /// 基线在 1 s 窗内的最大起伏（mV），> 0.9 提示运动伪差
        public let baselineExcursion: Double
        /// 高频噪声 RMS（18–45 Hz 带通后），mV
        public let highFrequencyNoise: Double
        /// R 波幅度估计（|去基线信号| 的 98 分位，mV）
        public let rAmplitude: Double
        /// 1 s 窗基线起伏的中位数（mV）
        public let baselineMedian: Double
        /// 基线起伏 < 0.9 mV 的窗口占比（0–1）
        public let cleanFraction: Double
        public let message: String
    }

    /// 只做与判读直接相关的三项：SNR、基线起伏、高频噪声。
    /// 这里刻意不引入"早搏数量"——那需要先检峰，放在 `RuleEngine` 里做。
    public static func assessQuality(_ raw: [Float], fs: Double) -> Quality {
        let base = removeBaseline(raw, fs: fs)
        let scale = max(1e-6, 1.4826 * mad(base))

        // 用 98 分位而非最大值估计 R 波幅度：单个伪差尖峰会把最大值拉高 10 倍
        let absSorted = base.map { abs($0) }.sorted()
        let p98 = absSorted.isEmpty ? 0 : absSorted[min(absSorted.count - 1, Int(Double(absSorted.count) * 0.98))]
        let snr = Double(p98) / Double(scale)

        // 基线起伏：**排除 QRS 与室早**后再看 1 s 窗内的 max-min。
        // 原实现直接在去基线信号上取 max-min，量到的主要是 R 波幅度（而非基线漂移）：
        // 窦性记录也会因 R 波超过 0.9 mV 被判 poor，含室早的记录更是直接掉档。
        // 这里先用 R 峰掩膜把 QRS 段置空，只在剩余（真正的基线）区间统计。
        let w = max(8, Int(fs))
        var excursions: [Float] = []
        if base.count > w * 3 {
            let peaks = RuleEngine.detectRPeaks(base, fs: fs)
            let maskHalf = max(4, Int((0.10 * fs).rounded()))   // R 波前后各 100 ms
            var masked = [Float](repeating: .nan, count: base.count)
            for k in 0..<base.count { masked[k] = base[k] }
            for p in peaks {
                for k in max(0, p - maskHalf)...min(base.count - 1, p + maskHalf) { masked[k] = .nan }
            }
            var i = 0
            while i + w < base.count {
                var lo = Float.greatestFiniteMagnitude, hi = -Float.greatestFiniteMagnitude, any = false
                for k in i..<(i + w) {
                    let v = masked[k]
                    if v.isNaN { continue }
                    any = true
                    if v < lo { lo = v }
                    if v > hi { hi = v }
                }
                if any, hi >= lo { excursions.append(hi - lo) }
                i += w
            }
        }
        let excSorted = excursions.sorted()
        let excursion = excSorted.isEmpty ? 0 : excSorted[min(excSorted.count - 1, Int(Double(excSorted.count) * 0.95))]
        let excMedian = excSorted.isEmpty ? 0 : excSorted[excSorted.count / 2]
        let cleanFrac = excSorted.isEmpty ? 1 : Double(excSorted.filter { $0 < 0.9 }.count) / Double(excSorted.count)

        // 高频噪声：粗略用一阶差分 RMS 代替 18–45 Hz 带通（端侧省算力，量级一致）
        var diffEnergy: Double = 0
        for i in 1..<base.count { let d = Double(base[i] - base[i - 1]); diffEnergy += d * d }
        let hfNoise = sqrt(diffEnergy / Double(max(1, base.count - 1))) * fs / (2 * Double.pi * 30)

        var level: Quality.Level
        var msg: String
        if snr >= 8 && excursion < 0.9 {
            level = .good; msg = "信号质量良好"
        } else if (snr >= 3.5 && (excursion < 1.6 || cleanFrac >= 0.7)) || (snr >= 2.8 && cleanFrac >= 0.95) {
            // SNR 2.8–3.5 但 ≥95% 窗口干净：多为 R 波偏低而非噪声。CinC 2017 离线统计：可救回约 167 条
            // 被拒判的正常记录，噪声记录只多放过 5 条；质量「一般」时房颤仍需 pAF ≥ 0.70。
            // 只有一两秒的大起伏（手腕轻动）而其余 ≥70% 的窗口干净时，不判为较差：
            // CinC 2017 基准上原规则把 22% 的正常窦性记录拒判，加此条件后约 10%，噪声记录拒判率 81%→66%。
            level = .fair; msg = "信号质量一般，结果仅供参考"
        } else {
            level = .poor; msg = "信号质量较差（SNR ≈ \(String(format: "%.1f", snr))），房颤波形与运动伪差难以区分，建议在安静坐姿下重测"
        }

        return Quality(level: level, snr: snr, baselineExcursion: Double(excursion),
                       highFrequencyNoise: hfNoise, rAmplitude: Double(p98),
                       baselineMedian: Double(excMedian), cleanFraction: cleanFrac, message: msg)
    }
}
