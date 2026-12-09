import Foundation
import CoreML

/// 原版 CoreML 模型的输出结果：Normal / PAC / PVC / Other 四类概率。
struct BeatPrediction {
    let normal: Double
    let pac: Double
    let pvc: Double
    let other: Double

    var probabilities: [(label: String, value: Double)] {
        [("正常", normal), ("房性早搏", pac), ("室性早搏", pvc), ("其他", other)]
    }

    var dominantLabel: String {
        probabilities.max { $0.value < $1.value }?.label ?? "未知"
    }

    var dominantValue: Double {
        max(normal, pac, pvc, other)
    }

    /// 是否检测到早搏（房性或室性概率超过阈值）
    var hasPAC: Bool { pac >= 0.5 }
    var hasPVC: Bool { pvc >= 0.5 }
}

/// 封装原版 BeatClassifier.mlmodelc 的加载与推理。
/// 模型输入：beat_waveform [1,350] @512Hz，context_features [1,6]
/// 模型输出：class_probabilities [1,4] = Normal,PAC,PVC,Other
final class BeatClassifierService {
    static let shared = BeatClassifierService()

    private lazy var model: MLModel? = {
        guard let url = Bundle.main.url(forResource: "BeatClassifier", withExtension: "mlmodelc") else {
            NSLog("[BeatClassifier] model resource not found in bundle")
            return nil
        }
        do {
            let m = try MLModel(contentsOf: url)
            NSLog("[BeatClassifier] model loaded: %@", url.lastPathComponent)
            return m
        } catch {
            NSLog("[BeatClassifier] model load failed: %@", String(describing: error))
            return nil
        }
    }()

    private init() {}

    var isModelAvailable: Bool { model != nil }

    /// 对一条心电图记录执行分类。
    /// 输入特征优先由 ECGKit 真实算法链（去基线→R峰检测→RR/HRV/QRS）生成；
    /// ECGKit 或模型不可用时退回基于记录字段的启发式结果。
    func classify(record: ECGRecord) -> BeatPrediction {
        guard let model = model else { return fallback(for: record) }
        do {
            // 融合：用 ECGKit 从合成 30 秒信号里真实提取的单搏波形 + 6 特征
            let features = ECGKitFeatureExtractor.features(for: record)
            let waveform = try multiArray(features.beatWaveform, shape: [1, 350])
            let context = try multiArray(features.context.map { Float($0) }, shape: [1, 6])
            let input = try MLDictionaryFeatureProvider(dictionary: [
                "beat_waveform": MLFeatureValue(multiArray: waveform),
                "context_features": MLFeatureValue(multiArray: context)
            ])
            let output = try model.prediction(from: input)
            guard let probs = output.featureValue(for: "class_probabilities")?.multiArrayValue else {
                return fallback(for: record)
            }
            let p = BeatPrediction(
                normal: probs[0].doubleValue,
                pac: probs[1].doubleValue,
                pvc: probs[2].doubleValue,
                other: probs[3].doubleValue
            )
            NSLog("[BeatClassifier] %@ -> N%.3f PAC%.3f PVC%.3f O%.3f",
                  record.id, p.normal, p.pac, p.pvc, p.other)
            return p
        } catch {
            NSLog("[BeatClassifier] prediction failed: %@", String(describing: error))
            return fallback(for: record)
        }
    }

    // MARK: - MLMultiArray 转换

    /// 把 Float 序列转成模型输入要求的 [1, N] float32 multiArray。
    private func multiArray(_ values: [Float], shape: [NSNumber]) throws -> MLMultiArray {
        let array = try MLMultiArray(shape: shape, dataType: .float32)
        for (i, v) in values.enumerated() {
            array[i] = NSNumber(value: v)
        }
        return array
    }

    // MARK: - 降级方案

    private func fallback(for record: ECGRecord) -> BeatPrediction {
        switch record.classification {
        case .normal:     return BeatPrediction(normal: 0.92, pac: 0.03, pvc: 0.03, other: 0.02)
        case .pac:        return BeatPrediction(normal: 0.12, pac: 0.81, pvc: 0.04, other: 0.03)
        case .pvc:        return BeatPrediction(normal: 0.10, pac: 0.05, pvc: 0.82, other: 0.03)
        case .afib:       return BeatPrediction(normal: 0.10, pac: 0.10, pvc: 0.08, other: 0.72)
        case .uncertain:  return BeatPrediction(normal: 0.35, pac: 0.25, pvc: 0.25, other: 0.15)
        }
    }
}
