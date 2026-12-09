import Foundation
#if canImport(HealthKit)
import HealthKit
#endif

// MARK: - 输出模型

public enum ECGVerdict: String, Sendable {
    case sinus
    case borderline
    case afib
    case unreadable

    public var zh: String {
        switch self {
        case .sinus:      return "窦性心律倾向"
        case .borderline: return "心律不齐待查"
        case .afib:       return "疑似心房颤动"
        case .unreadable: return "无法判读"
        }
    }
}

/// 与 Apple 官方结论的对照。产品必须显示它，且解释差异。
public struct AppleComparison: Sendable {
    public let officialLabel: String
    public let officialHeartRate: Double?
    public let agrees: Bool
    public let explanation: String?
}

public struct AnalysisResult: Sendable {
    public let verdict: ECGVerdict
    /// 0–1。低于 0.6 时 UI 必须显示"不确定"，不得只给结论。
    public let confidence: Double
    public let heartRate: Double
    public let beatCount: Int
    public let metrics: RuleEngine.HRVMetrics
    public let atrial: RuleEngine.AtrialAssessment
    public let ectopy: RuleEngine.EctopySummary
    public let quality: SignalPreprocessor.Quality
    public let notes: [String]
    public let apple: AppleComparison
    public let usedModel: Bool
    public let inferenceMilliseconds: Double
    /// 完整节律报告（逐搏标签、房颤评分明细、RR 序列），供详情页展示。
    public let rhythm: RuleEngine.RhythmReport
    /// QRS / QT / QTc 间期测量（逐搏中位数）。
    public let intervals: RuleEngine.IntervalReport

    /// 一句话结论（UI 主标题下方的副文案）
    public var summary: String {
        switch verdict {
        case .unreadable:
            return notes.first ?? "本次记录无法可靠判读"
        case .afib:
            return "检出 RR 间期绝对不规则" + (atrial.isEvaluable ? "、未见规律 P 波" : "") + "，建议心内科就诊"
        case .borderline:
            return "存在节律不齐，特征不够典型，建议复测或就医评估"
        case .sinus:
            return atrial.isEvaluable
                ? "RR 间期基本规则，P 波位置稳定（\(Int(atrial.medianPRms)) ms）"
                : "RR 间期基本规则，P 波未能可靠评估"
        }
    }
}

// MARK: - 管线

/// 分析管线：预处理 → 质量门 → 规则 → 模型 → 融合 → 拒判。
///
/// 设计原则：**宁可说"无法判读"，也不要猜错。**
/// 在普通人群（患病率约 1%）里，特异度 99% 也只能把 PPV 做到约 50%（见文档 §2），
/// 而每一次假阳性都会让用户白跑一趟医院。
public struct AnalysisPipeline: Sendable {

    public static let targetSamplingFrequency: Double = 512

    private let modelRunner: ModelRunner

    public init(modelRunner: ModelRunner = ModelRunner()) {
        self.modelRunner = modelRunner
    }

    public func analyze(_ record: ECGRecord) async -> AnalysisResult {
        var notes: [String] = []

        // ① 采样率对齐
        let fs = Self.targetSamplingFrequency
        let signal: [Float] = abs(record.samplingFrequency - fs) < 0.5
            ? record.voltages
            : SignalPreprocessor.resample(record.voltages, from: record.samplingFrequency, to: fs)

        // ② 去基线
        let base = SignalPreprocessor.removeBaseline(signal, fs: fs)

        // ③ 质量门
        let quality = SignalPreprocessor.assessQuality(signal, fs: fs)

        // ④ 规则层：R 峰校正 → 早搏检测 → NN 间期 HRV → P 波 → 房颤评分（同一入口，计数一致）
        let rhythm = RuleEngine.analyzeRhythm(base, fs: fs)
        let intervals = RuleEngine.measureIntervals(base, fs: fs, rhythm: rhythm)
        let peaks = rhythm.peaks
        let metrics = rhythm.hrv
        let atrial = rhythm.atrial
        let ectopy = rhythm.ectopy

        // ⑤ 模型层（可选）
        var modelProbs: [Double]?
        var inferenceMs: Double = 0
        if await modelRunner.modelsLoaded, signal.count >= Int(10 * fs) {
            let out = await modelRunner.run(signal: base, samplingFrequency: fs)
            modelProbs = out.rhythmProbabilities
            inferenceMs = out.inferenceMilliseconds
        }

        // ⑥ 融合
        let ruleScore = rhythm.af.score
        var pAF: Double
        if let probs = modelProbs, probs.count >= 2 {
            // 模型给主判据，规则层做平滑与兜底（避免模型在分布外数据上过度自信）
            pAF = 0.7 * probs[1] + 0.3 * (ruleScore / 100)
            notes.append("结论融合了逐搏形态模型与节律规则")
        } else {
            pAF = ruleScore / 100
        }

        // ⑦ 拒判（这是 PPV 的关键，不是可选项）
        //    a. 时长/心搏不足
        if Double(signal.count) / fs < 10 || peaks.count < 8 {
            notes.insert("记录时长不足或心搏数过少（\(peaks.count) 搏），无法评估节律", at: 0)
            return Self.make(.unreadable, confidence: 0, record: record, metrics: metrics,
                             atrial: atrial, ectopy: ectopy, quality: quality,
                             notes: notes, usedModel: modelProbs != nil, inferenceMs: inferenceMs,
                             rhythm: rhythm, intervals: intervals)
        }
        //    b. 质量差：房颤波形与运动伪差无法区分
        if quality.level == .poor {
            notes.insert(quality.message, at: 0)
            return Self.make(.unreadable, confidence: 0, record: record, metrics: metrics,
                             atrial: atrial, ectopy: ectopy, quality: quality,
                             notes: notes, usedModel: modelProbs != nil, inferenceMs: inferenceMs,
                             rhythm: rhythm, intervals: intervals)
        }
        //    c. 频发早搏 + 结论不确定 → 拒判
        //       依据：2025 年 1,280 条单导研究显示 ≥2 个早搏与"设备判为无法判读"强相关；
        //       早搏造成的短-长间期本身就是房颤的主要假阳性来源。
        if ectopy.count >= 2 && pAF > 0.22 && pAF < 0.72 {
            notes.insert("检出 \(ectopy.count) 个提前搏动（负荷约 \(Int(ectopy.burden * 100))%），" +
                         "节律不齐主要由早搏解释，房颤与频发早搏难以区分", at: 0)
            return Self.make(.unreadable, confidence: 0, record: record, metrics: metrics,
                             atrial: atrial, ectopy: ectopy, quality: quality,
                             notes: notes, usedModel: modelProbs != nil, inferenceMs: inferenceMs,
                             rhythm: rhythm, intervals: intervals)
        }
        //    d. 置信度不足
        let confidence = max(pAF, 1 - pAF)
        if confidence < 0.60 {
            notes.insert("证据不足（置信度 \(Int(confidence * 100))%），无法给出倾向性结论", at: 0)
            return Self.make(.unreadable, confidence: confidence, record: record, metrics: metrics,
                             atrial: atrial, ectopy: ectopy, quality: quality,
                             notes: notes, usedModel: modelProbs != nil, inferenceMs: inferenceMs,
                             rhythm: rhythm, intervals: intervals)
        }

        var verdict: ECGVerdict = pAF >= 0.55 ? .afib : (pAF >= 0.30 ? .borderline : .sinus)
        // 信号质量一般时，房颤需要更强的证据（pAF ≥ 0.70），否则降为「待查」。
        // CinC 2017 基准：疑似房颤 PPV 43%→49%，正常窦性误判 6.5%→4.7%，灵敏度 81.9%→80.3%。
        if verdict == .afib && quality.level == .fair && pAF < 0.70 {
            verdict = .borderline
            notes.append("RR 不规则提示房颤可能，但信号质量一般、证据不够充分，建议安静坐姿复测")
        }
        // 房颤的 RR 绝对不规则；若 ≥70% 的 RR 集中在中位数 ±8% 内，不规则更可能来自早搏 / 伪差，降为「待查」。
        // CinC 2017 基准：正常误判房颤 4.7%→2.6%，其他节律误判 14.4%→10.7%，PPV 48.7%→56.8%，灵敏度 80.3%→76.4%。
        if verdict == .afib {
            let rr = rhythm.rr.filter { $0 > 0.25 && $0 < 2.5 }.sorted()
            if rr.count >= 8 {
                let med = rr[rr.count / 2]
                let near = Double(rr.filter { abs($0 - med) <= 0.08 * med }.count) / Double(rr.count)
                if near >= 0.70 {
                    verdict = .borderline
                    notes.append("多数心搏间期规则，不规则主要来自少数心搏，更像早搏或干扰，建议复测")
                }
            }
        }

        // 房颤没有规律的 P 波；若 ≥60% 的心搏前在固定位置（位置 MAD ≤ 20 ms）找得到 P 波，降为「待查」。
        // CinC 2017 基准：其他节律误判房颤 7.6%→5.8%，正常误判 1.7%→1.2%，PPV 63.5%→68.7%，灵敏度 75.5%→72.8%。
        if verdict == .afib && atrial.isEvaluable && atrial.fractionInBand >= 0.60 && atrial.posMadMs <= 20 {
            verdict = .borderline
            notes.append("心律不规则，但多数心搏前能找到位置固定的 P 波，更像早搏或其他心律不齐，建议复测")
        }

        // 补充说明
        if atrial.isEvaluable {
            notes.append("P 波峰位于 R 前 \(Int(atrial.medianPRms)) ms，\(Int(atrial.fractionInBand * 100))% 的心搏落在 ±35 ms 内")
        } else {
            notes.append("P 波无法可靠评估（可能为低电压或心率过快），已降低该项权重")
        }
        if ectopy.count == 1 {
            notes.append("检出 1 个提前搏动，对节律结论影响有限")
        }
        if let p = ectopy.pattern {
            notes.append("早搏呈\(p.zh)分布")
        }
        if ectopy.pauses > 0 {
            notes.append("检出 \(ectopy.pauses) 处长间歇（最长 \(String(format: "%.1f", ectopy.longestPause)) 秒）")
        }
        switch intervals.category {
        case .prolonged, .marked:
            notes.append("QTc（Fridericia）约 \(Int(((intervals.qtcFridericia ?? 0) * 1000).rounded())) ms，高于常见范围，建议结合 12 导联心电图评估")
        case .short:
            notes.append("QTc（Fridericia）约 \(Int(((intervals.qtcFridericia ?? 0) * 1000).rounded())) ms，低于常见范围，建议结合 12 导联心电图评估")
        default:
            break
        }
        if quality.level == .fair {
            notes.append("信号质量一般，建议在安静坐姿下复测以确认")
        }

        return Self.make(verdict, confidence: confidence, record: record, metrics: metrics,
                         atrial: atrial, ectopy: ectopy, quality: quality,
                         notes: notes, usedModel: modelProbs != nil, inferenceMs: inferenceMs,
                             rhythm: rhythm, intervals: intervals)
    }

    // MARK: - 评分

    /// RR 不规则度（0–100）。权重与 Web 版保持一致，便于交叉验证。
    static func irregularityScore(_ m: RuleEngine.HRVMetrics, atrial: RuleEngine.AtrialAssessment) -> Double {
        func ramp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
            max(0, min(1, (v - lo) / (hi - lo)))
        }
        var irr = 20 * ramp(m.cv, 0.08, 0.16)
        irr += 15 * ramp(m.rmssd * 1000, 40, 90)
        irr += 10 * ramp(m.pnn50, 15, 40)
        irr += 15 * ramp(m.sd1 * 1000, 35, 80)
        irr += 10 * ramp(m.maxJump * 1000, 150, 350)
        // irr ∈ [0, 70]

        guard atrial.isEvaluable else { return min(100, irr / 0.7) }

        // 规则节律保护：节律高度规则时房颤极罕见，P 波不可见更可能是低电压/噪声
        if irr < 12 {
            return min(irr + 8, 100)
        }
        if atrial.score >= 0.45 {
            return min(irr * 0.35 + 3, 100)          // 有规律 P 波 → 大幅降权
        }
        if atrial.score <= 0.18 {
            return min(irr + 30, 100)                // P 波消失 → 显著加权
        }
        let t = (0.45 - atrial.score) / 0.27
        return min(irr * (1 - 0.65 * t) + 30 * t, 100)
    }

    // MARK: - 组装

    private static func make(_ verdict: ECGVerdict, confidence: Double, record: ECGRecord,
                             metrics: RuleEngine.HRVMetrics, atrial: RuleEngine.AtrialAssessment,
                             ectopy: RuleEngine.EctopySummary, quality: SignalPreprocessor.Quality,
                             notes: [String], usedModel: Bool, inferenceMs: Double,
                             rhythm: RuleEngine.RhythmReport,
                             intervals: RuleEngine.IntervalReport) -> AnalysisResult {
        AnalysisResult(
            verdict: verdict,
            confidence: confidence,
            heartRate: metrics.meanHR,
            beatCount: Int(metrics.meanRR > 0 ? Double(record.duration) / metrics.meanRR : 0),
            metrics: metrics,
            atrial: atrial,
            ectopy: ectopy,
            quality: quality,
            notes: notes,
            apple: compare(verdict: verdict, record: record, atrial: atrial, ectopy: ectopy),
            usedModel: usedModel,
            inferenceMilliseconds: inferenceMs,
            rhythm: rhythm,
            intervals: intervals
        )
    }

    private static func compare(verdict: ECGVerdict, record: ECGRecord,
                                atrial: RuleEngine.AtrialAssessment,
                                ectopy: RuleEngine.EctopySummary) -> AppleComparison {
        let official = record.appleClassification.zhDescription
        let agrees: Bool
        var explanation: String?

        switch (verdict, record.appleClassification) {
        case (.afib, .atrialFibrillation), (.sinus, .sinusRhythm):
            agrees = true
        case (.unreadable, _):
            agrees = false
            explanation = "官方给出了分类，本应用认为证据不足。差异通常来自信号质量或早搏干扰。"
        case (.afib, .sinusRhythm):
            agrees = false
            explanation = "官方判窦性。若本应用检出 P 波位置离散且 RR 不规则，更可能是记录期间出现了阵发性房颤；反之为假阳性。"
        case (.sinus, .atrialFibrillation):
            agrees = false
            explanation = "官方判房颤。若本应用检出规律 P 波，可能是房扑/房速或官方算法受伪差影响。"
        default:
            agrees = false
            explanation = "官方结果为“\(official)”，本应用结论为“\(verdict.zh)”，建议复测或由医生判读。"
        }
        return AppleComparison(officialLabel: official,
                               officialHeartRate: record.appleAverageHeartRate,
                               agrees: agrees, explanation: explanation)
    }
}
