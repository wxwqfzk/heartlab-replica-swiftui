import Foundation
#if canImport(CoreML)
import CoreML

/// Core ML 推理封装。
///
/// 模型是可选的：没有模型时管线自动退回纯规则模式，App 仍可用。
/// 这样 P0/P1 阶段可以先上线，P2 训练好模型后只需把 `.mlmodelc` 放进 App target。
///
/// 约定的模型接口（训练侧必须一致，见 `ml/export_coreml.py`）：
///   input : "ecg"           Float32 [1, 1, N]      N = 30 s × fs
///   output: "rhythm_logits" Float32 [1, 7]         窦性/房颤/房扑/窦性伴早搏/其他/无法判读/房速
///           "beat_logits"   Float32 [1, 4, N]      背景/N/PVC/PAC（逐采样点，可选）
public actor ModelRunner {

    public static let rhythmLabels = [
        "sinus", "afib", "aflutter", "sinus_with_ectopy", "other_arrhythmia", "unreadable", "svt"
    ]

    public struct Output: Sendable {
        /// 与 `rhythmLabels` 对齐的概率
        public let rhythmProbabilities: [Double]?
        /// 逐采样点 PVC 概率（可选，用于波形标注）
        public let pvcProbability: [Float]?
        /// 逐采样点 PAC 概率
        public let pacProbability: [Float]?
        public let inferenceMilliseconds: Double

        public var isAvailable: Bool { rhythmProbabilities != nil }
    }

    private var rhythmModel: MLModel?
    private var beatModel: MLModel?
    private var inputLength: Int = 0

    public init() {}

    /// 预热加载。建议在 App 启动或首次进入分析页时调用（加载耗时 100–300 ms）。
    public func load(ecgModelURL: URL? = nil, beatModelURL: URL? = nil) {
        let config = MLModelConfiguration()
        config.computeUnits = .all          // ANE → GPU → CPU 自动路由

        if let url = ecgModelURL ?? Bundle.main.url(forResource: "ECGRhythm", withExtension: "mlmodelc") {
            rhythmModel = try? MLModel(contentsOf: url, configuration: config)
            // 读取输入维度（模型编译后可由 description 拿到）
            if let d = rhythmModel?.modelDescription.inputDescriptionsByName["ecg"]?.multiArrayConstraint {
                inputLength = d.shape.last?.intValue ?? 0
            }
        }
        if let url = beatModelURL ?? Bundle.main.url(forResource: "ECGBeat", withExtension: "mlmodelc") {
            beatModel = try? MLModel(contentsOf: url, configuration: config)
        }
    }

    public var modelsLoaded: Bool { rhythmModel != nil || beatModel != nil }

    /// 推理。`signal` 需已去基线、单位 mV，长度与模型训练时一致（建议 512 Hz × 30 s）。
    public func run(signal: [Float], samplingFrequency: Double) -> Output {
        // 没有模型 → 直接返回空结果，由规则层兜底
        guard rhythmModel != nil || beatModel != nil, signal.count > 64 else {
            return Output(rhythmProbabilities: nil, pvcProbability: nil,
                          pacProbability: nil, inferenceMilliseconds: 0)
        }

        let t0 = CFAbsoluteTimeGetCurrent()

        // 长度对齐：模型期望固定长度，短则补零，长则截断（步进见 AnalysisPipeline）
        let target = inputLength > 0 ? inputLength : signal.count
        var padded = [Float](repeating: 0, count: target)
        let copyCount = min(target, signal.count)
        for i in 0..<copyCount { padded[i] = signal[i] }

        guard let array = try? MLMultiArray(shape: [1, 1, NSNumber(value: target)], dataType: .float32) else {
            return Output(rhythmProbabilities: nil, pvcProbability: nil,
                          pacProbability: nil, inferenceMilliseconds: 0)
        }
        let ptr = array.dataPointer.bindMemory(to: Float.self, capacity: target)
        for i in 0..<target { ptr[i] = padded[i] }

        var rhythmProbs: [Double]?
        var pvc: [Float]?
        var pac: [Float]?

        if let model = rhythmModel {
            let input = try? MLDictionaryFeatureProvider(dictionary: ["ecg": MLFeatureValue(multiArray: array)])
            if let input, let out = try? model.prediction(from: input) {
                if let logits = out.featureValue(for: "rhythm_logits")?.multiArrayValue {
                    rhythmProbs = Self.softmax(logits)
                }
            }
        }

        if let model = beatModel {
            let input = try? MLDictionaryFeatureProvider(dictionary: ["ecg": MLFeatureValue(multiArray: array)])
            if let input, let out = try? model.prediction(from: input) {
                if let logits = out.featureValue(for: "beat_logits")?.multiArrayValue {
                    let (pvcP, pacP) = Self.splitBeatChannels(logits, length: target)
                    pvc = pvcP; pac = pacP
                }
            }
        }

        let ms = (CFAbsoluteTimeGetCurrent() - t0) * 1000
        return Output(rhythmProbabilities: rhythmProbs, pvcProbability: pvc,
                      pacProbability: pac, inferenceMilliseconds: ms)
    }

    // MARK: - 后处理

    static func softmax(_ logits: MLMultiArray) -> [Double] {
        let n = logits.count
        var v = [Double](repeating: 0, count: n)
        for i in 0..<n { v[i] = logits[i].doubleValue }
        let maxV = v.max() ?? 0
        var sum = 0.0
        for i in 0..<n { v[i] = exp(v[i] - maxV); sum += v[i] }
        if sum > 0 { for i in 0..<n { v[i] /= sum } }
        return v
    }

    /// beat_logits 形状 [1, 4, N] → 取通道 2（PVC）、3（PAC）的 softmax 概率。
    static func splitBeatChannels(_ logits: MLMultiArray, length: Int) -> ([Float], [Float]) {
        var pvc = [Float](repeating: 0, count: length)
        var pac = [Float](repeating: 0, count: length)
        let strides = logits.strides.map { $0.intValue }
        guard strides.count == 3, logits.shape.count == 3 else { return (pvc, pac) }

        for i in 0..<length {
            // 通道 0..3 的 logit
            var l = [Double](repeating: 0, count: 4)
            for c in 0..<4 {
                l[c] = logits[i * strides[2] + c * strides[1]].doubleValue
            }
            let m = l.max() ?? 0
            var s = 0.0
            for c in 0..<4 { l[c] = exp(l[c] - m); s += l[c] }
            if s > 0 {
                pvc[i] = Float(l[2] / s)
                pac[i] = Float(l[3] / s)
            }
        }
        return (pvc, pac)
    }
}
#else
/// 非 Apple 平台没有 Core ML：始终返回空结果，管线走纯规则模式。
public actor ModelRunner {
    public struct Output: Sendable {
        public let rhythmProbabilities: [Double]?
        public let pvcProbability: [Float]?
        public let pacProbability: [Float]?
        public let inferenceMilliseconds: Double
        public var isAvailable: Bool { rhythmProbabilities != nil }
    }
    public init() {}
    public var modelsLoaded: Bool { false }
    public func run(signal: [Float], samplingFrequency: Double) -> Output {
        Output(rhythmProbabilities: nil, pvcProbability: nil, pacProbability: nil, inferenceMilliseconds: 0)
    }
}
#endif