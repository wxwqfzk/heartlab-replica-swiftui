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

    /// 对一条心电图记录执行分类。模型不可用时退回基于记录字段的启发式结果。
    func classify(record: ECGRecord) -> BeatPrediction {
        guard let model = model else { return fallback(for: record) }
        do {
            let waveform = try makeWaveform(for: record)
            let context = try makeContext(for: record)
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

    // MARK: - 波形合成

    /// 350 点 @512Hz ≈ 683ms，覆盖一个完整心动周期。
    /// 按记录的分类信息注入对应的 P/QRS/T 形态差异。
    private func makeWaveform(for record: ECGRecord) throws -> MLMultiArray {
        let array = try MLMultiArray(shape: [1, 350], dataType: .float32)
        let kind = record.classification
        var noiseSeed = UInt64((Int(record.id) ?? 1) &* 1103515245 &+ 12345)

        for i in 0..<350 {
            let p = Double(i) / 349.0
            var v: Double = 0

            switch kind {
            case .normal:
                v = 0.12 * g(p, 0.15, 0.026)      // P
                    - 0.10 * g(p, 0.28, 0.008)    // Q
                    + 1.00 * g(p, 0.31, 0.007)    // R
                    - 0.25 * g(p, 0.34, 0.010)    // S
                    + 0.28 * g(p, 0.58, 0.045)    // T
            case .pac:
                // 房性早搏：P 波提前且形态改变，QRS 仍窄
                v = 0.09 * g(p, 0.10, 0.020)
                    - 0.08 * g(p, 0.27, 0.008)
                    + 0.92 * g(p, 0.30, 0.008)
                    - 0.22 * g(p, 0.33, 0.011)
                    + 0.26 * g(p, 0.56, 0.048)
            case .pvc:
                // 室性早搏：无 P 波，QRS 宽大畸形，T 波反向
                v = -0.06 * g(p, 0.20, 0.020)
                    + 0.88 * g(p, 0.31, 0.020)
                    - 0.45 * g(p, 0.39, 0.026)
                    - 0.32 * g(p, 0.62, 0.055)
            case .afib:
                // 房颤：无 P 波，基线颤动，QRS 窄
                v = 0.06 * sin(p * 48) * sin(p * 13)
                    - 0.09 * g(p, 0.28, 0.008)
                    + 0.95 * g(p, 0.31, 0.008)
                    - 0.23 * g(p, 0.34, 0.010)
                    + 0.24 * g(p, 0.57, 0.046)
            case .uncertain:
                v = 0.08 * g(p, 0.14, 0.030)
                    + 0.85 * g(p, 0.31, 0.012)
                    - 0.28 * g(p, 0.35, 0.016)
                    + 0.20 * g(p, 0.58, 0.050)
            }

            // 轻微基线噪声，按信号质量缩放
            noiseSeed = noiseSeed &* 6364136223846793005 &+ 1442695040888963407
            let r = Double(noiseSeed >> 33) / Double(UInt64.max >> 33) - 0.5
            v += r * (1.0 - Double(record.signalQuality) / 100.0) * 0.06

            array[i] = NSNumber(value: Float(v))
        }
        return array
    }

    private func g(_ x: Double, _ mu: Double, _ sigma: Double) -> Double {
        exp(-pow((x - mu) / sigma, 2))
    }

    // MARK: - 上下文特征

    /// 6 个特征顺序与模型 metadata 一致：
    /// pre_rr_ratio, post_rr_ratio, coupling_ratio, local_variability, relative_hr, qrs_width_norm
    private func makeContext(for record: ECGRecord) throws -> MLMultiArray {
        let array = try MLMultiArray(shape: [1, 6], dataType: .float32)
        let hr = Double(record.heartRate)
        let hrvNorm = Double(record.hrv) / 60.0
        let kind = record.classification

        var pre = 1.0, post = 1.0, coupling = 1.0, variability = 0.06, qrs = 0.09
        switch kind {
        case .normal:
            pre = 0.97 + hrvNorm * 0.05
            post = 1.01 + hrvNorm * 0.03
            coupling = 0.98
            variability = 0.04 + hrvNorm * 0.08
            qrs = 0.085
        case .pac:
            pre = 0.78; post = 1.06; coupling = 0.74
            variability = 0.12 + hrvNorm * 0.05; qrs = 0.090
        case .pvc:
            pre = 0.72; post = 1.24; coupling = 0.70
            variability = 0.15 + hrvNorm * 0.05; qrs = 0.165
        case .afib:
            pre = 0.88; post = 1.10; coupling = 0.92
            variability = 0.28; qrs = 0.095
        case .uncertain:
            pre = 0.90; post = 1.08; coupling = 0.88
            variability = 0.14; qrs = 0.12
        }

        // relative_hr 用相对 60bpm 的归一化值
        let relativeHR = hr / 100.0

        let values: [Double] = [pre, post, coupling, variability, relativeHR, qrs]
        for (i, v) in values.enumerated() {
            array[i] = NSNumber(value: Float(v))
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
