import Foundation

// MARK: - 间期测量：QRS 时限 / QT / QTc（单导联，逐搏测量取中位数）
//
// 方法（均在去基线信号上，σ≈4 ms 高斯平滑后）：
//   · QRS 起止：斜率包络。以本搏 QRS 内最大 |斜率| 为参照，从 R 前上升沿向左、R 后下降沿向右，
//     找到「连续 ≥16 ms 斜率 < 6% 峰值斜率」的平坦段，平坦段起点即 QRS 起点 / 终点。
//     要求连续平坦段，避免停在 Q 波 / S 波谷底（谷底斜率也近 0，但只持续几毫秒）。
//   · 等电位线：QRS 起点前 16 ms（PR 段末）的中位数。
//   · T 波终点：切线法（Lepeschkin–Surawicz）—— T 峰之后最陡下降点的切线与等电位线的交点。
//   · QTc：Fridericia（QT / RR^(1/3)）为主，Bazett（QT / √RR）同时给出；RR 取本搏之前的 RR 间期。
//     Bazett 在心率偏离 60 bpm 时偏差大（快心率高估），这是以 Fridericia 为主的原因。
//   · 只测 NN 搏（前后两个间期都是窦性 NN 间期），早搏 / 长间歇后的心搏不测。
//
// 局限：单导联 T 波终点误差 ±20 ms 量级；房颤时 RR 不规则，QTc 校正误差大，仅作粗略参考。

extension RuleEngine {

    /// QTc 分档（以 Fridericia 为准，不区分性别时取 450 ms 作为正常上限）。
    public enum QTcCategory: String, Sendable {
        case short, normal, borderline, prolonged, marked, unavailable
        public var zh: String {
            switch self {
            case .short:       return "QTc 偏短"
            case .normal:      return "正常 QTc"
            case .borderline:  return "QTc 临界"
            case .prolonged:   return "QTc 延长"
            case .marked:      return "QTc 明显延长"
            case .unavailable: return "QTc 无法测量"
            }
        }
    }

    public struct IntervalReport: Sendable {
        /// QRS 时限中位数（秒）
        public let qrs: Double?
        /// QT 中位数（秒）
        public let qt: Double?
        /// 与 QT 配对的 RR 中位数（秒）
        public let rr: Double?
        /// 逐搏 QTc 的中位数（秒）
        public let qtcBazett: Double?
        public let qtcFridericia: Double?
        /// T 波幅度中位数（mV，带符号：正 = 与基线相比向上）
        public let tAmplitude: Double?
        /// R 波幅度中位数（mV，带符号；用于判断 T 波与 QRS 主波是否同向）
        public let rAmplitude: Double?
        /// 成功测量 QT 的心搏数
        public let measuredBeats: Int
        /// 逐搏 QT 的离散度（MAD 估计的标准差，秒）
        public let qtSpread: Double
        public let isReliable: Bool
        public let note: String?

        public var category: QTcCategory {
            guard let q = qtcFridericia, isReliable else { return .unavailable }
            let ms = q * 1000
            switch ms {
            case ..<340:    return .short
            case ..<450:    return .normal
            case ..<470:    return .borderline
            case ..<500:    return .prolonged
            default:        return .marked
            }
        }

        static func empty(_ note: String, qrs: Double? = nil) -> IntervalReport {
            IntervalReport(qrs: qrs, qt: nil, rr: nil, qtcBazett: nil, qtcFridericia: nil,
                           tAmplitude: nil, rAmplitude: nil, measuredBeats: 0, qtSpread: 0,
                           isReliable: false, note: note)
        }
    }

    /// 逐搏测量 QRS / QT，返回中位数。`base` 为去基线信号（mV）。
    public static func measureIntervals(_ base: [Float], fs: Double, rhythm: RhythmReport) -> IntervalReport {
        let peaks = rhythm.peaks
        let n = base.count
        guard fs.isFinite, fs >= 100, n > Int(2 * fs), peaks.count >= 4,
              rhythm.rr.count == peaks.count - 1 else {
            return .empty("记录过短或心搏过少，无法测量间期")
        }

        let x = smoothGauss(base.map { Double($0) }, sigma: 0.004 * fs)
        // 中心差分斜率（mV/s）
        var d = [Double](repeating: 0, count: n)
        for i in stride(from: 1, to: n - 1, by: 1) {
            d[i] = (x[i + 1] - x[i - 1]) * fs / 2
        }
        func samples(_ sec: Double) -> Int { max(1, Int((sec * fs).rounded())) }
        let quietLen = samples(0.016)

        var qrsList: [Double] = []
        var qtList: [Double] = [], qtRR: [Double] = []
        var qtcB: [Double] = [], qtcF: [Double] = []
        var tAmps: [Double] = [], rAmps: [Double] = []

        for k in peaks.indices.dropFirst() where k + 1 < peaks.count {
            // 只测窦性 NN 搏：本搏与下一搏都是正常搏，前后间期都可用于 HRV
            guard k < rhythm.labels.count, rhythm.labels[k] == .normal,
                  k + 1 < rhythm.labels.count, rhythm.labels[k + 1] == .normal,
                  k < rhythm.nnMask.count, rhythm.nnMask[k - 1], rhythm.nnMask[k] else { continue }
            let rrPrev = rhythm.rr[k - 1], rrNext = rhythm.rr[k]
            guard rrPrev > 0.3, rrPrev < 2.0, rrNext > 0.3 else { continue }

            // 在 ±30 ms 内把 R 位置细化到 |幅值| 最大处（检测器峰位可能有几毫秒偏移）
            var r = peaks[k]
            let rw = samples(0.03)
            guard r - rw >= 0, r + rw < n else { continue }
            for i in (r - rw)...(r + rw) where abs(x[i]) > abs(x[r]) { r = i }

            let lo = r - samples(0.14), hi = r + samples(0.14)
            guard lo - quietLen >= 1, hi + quietLen < n - 1 else { continue }

            // 本搏 QRS 的峰值斜率与 R 波幅度
            var maxSlope = 0.0
            for i in lo...hi { maxSlope = max(maxSlope, abs(d[i])) }
            guard maxSlope > 0.5 else { continue }
            let thr = 0.06 * maxSlope

            // QRS 起点：R 前 80 ms 内最陡上升沿，再向左找连续平坦段
            var up = r
            for i in max(lo, r - samples(0.08))..<r where abs(d[i]) > abs(d[up]) { up = i }
            var onset: Int? = nil
            var quiet = 0
            var wi = up
            while wi > lo {
                if abs(d[wi]) < thr { quiet += 1; if quiet >= quietLen { onset = wi + quietLen - 1; break } }
                else { quiet = 0 }
                wi -= 1
            }
            // QRS 终点：R 后 80 ms 内最陡下降沿，再向右找连续平坦段
            var down = r
            for j in (r + 1)...min(hi, r + samples(0.08)) where abs(d[j]) > abs(d[down]) { down = j }
            var offset: Int? = nil
            quiet = 0
            var wj = down
            while wj < hi {
                if abs(d[wj]) < thr { quiet += 1; if quiet >= quietLen { offset = wj - quietLen + 1; break } }
                else { quiet = 0 }
                wj += 1
            }
            guard let on = onset, let off = offset, off > on else { continue }
            let qrsSec = Double(off - on) / fs
            guard qrsSec >= 0.04, qrsSec <= 0.20 else { continue }
            qrsList.append(qrsSec)

            // 等电位线：QRS 起点前 16 ms（PR 段末）的中位数
            let iso = median(Array(x[(on - quietLen)...on]))
            let rAmp = x[r] - iso

            // T 波：QRS 终点 + 40 ms 起，到 min(R + 0.62·RR_next, R + 620 ms, 下一 R − 120 ms) 为止，
            // 取偏离等电位线最大的点为 T 峰（兼容倒置 T 波）
            let tStart = off + samples(0.04)
            let tStop = min(r + Int(0.62 * rrNext * fs), r + samples(0.62),
                            peaks[k + 1] - samples(0.12), n - 2)
            guard tStop - tStart > samples(0.08) else { continue }
            var tPeak = tStart
            for t in tStart...tStop where abs(x[t] - iso) > abs(x[tPeak] - iso) { tPeak = t }
            let tAmp = x[tPeak] - iso
            // T 峰不能贴在窗口边缘（贴边 = 没有真正的峰，常见于 ST 段抬高或噪声），幅度要可辨
            guard tPeak > tStart + samples(0.02), tPeak < tStop - samples(0.02),
                  abs(tAmp) >= max(0.04, 0.05 * abs(rAmp)) else { continue }

            // 切线法：T 峰后 200 ms 内回落最陡的点，切线与等电位线相交处即 T 波终点
            let sign: Double = tAmp > 0 ? 1 : -1
            var steep = tPeak
            var steepSlope = 0.0
            for t in (tPeak + 1)...min(tStop, tPeak + samples(0.20)) {
                let s = -sign * d[t]          // 回落方向为正
                if s > steepSlope { steepSlope = s; steep = t }
            }
            guard steepSlope > 0.2, sign * (x[steep] - iso) > 0 else { continue }
            let tEnd = Double(steep) + (x[steep] - iso) / (-d[steep]) * fs
            guard tEnd.isFinite, tEnd > Double(steep), tEnd < Double(steep) + 0.25 * fs else { continue }

            let qt = (tEnd - Double(on)) / fs
            guard qt >= 0.20, qt <= 0.65,
                  tEnd < Double(peaks[k + 1]) - 0.10 * fs else { continue }
            qtList.append(qt)
            qtRR.append(rrPrev)
            qtcB.append(qt / sqrt(rrPrev))
            qtcF.append(qt / pow(rrPrev, 1.0 / 3.0))
            tAmps.append(tAmp)
            rAmps.append(rAmp)
        }

        let qrs: Double? = qrsList.count >= 3 ? median(qrsList) : nil
        guard qtList.count >= 3 else {
            return .empty("T 波终点无法可靠定位（T 波低平、噪声或心搏过少）", qrs: qrs)
        }

        let spread = madSigma(qtList)
        let rrMed = median(qtRR)
        let hr = 60 / max(0.3, rrMed)
        var note: String? = nil
        var reliable = true
        if hr > 120 {
            reliable = false
            note = "心率较快（约 \(Int(hr.rounded())) bpm），T 波与下一搏 P 波重叠，QT 测量不可靠"
        } else if spread > 0.04 {
            reliable = false
            note = "逐搏 QT 波动较大（±\(Int((spread * 1000).rounded())) ms），T 波终点定位不稳定"
        } else if qtList.count < 5 {
            note = "可测心搏较少（\(qtList.count) 次），结果仅供粗略参考"
        }

        return IntervalReport(
            qrs: qrs,
            qt: median(qtList),
            rr: rrMed,
            qtcBazett: median(qtcB),
            qtcFridericia: median(qtcF),
            tAmplitude: median(tAmps),
            rAmplitude: median(rAmps),
            measuredBeats: qtList.count,
            qtSpread: spread,
            isReliable: reliable,
            note: note
        )
    }
}
