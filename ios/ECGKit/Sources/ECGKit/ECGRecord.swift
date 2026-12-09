import Foundation
#if canImport(HealthKit)
import HealthKit
#else
/// 非 Apple 平台（Linux 上跑公开数据集基准）没有 HealthKit：只提供 ECGRecord 用到的两个枚举。
public enum HKElectrocardiogram {
    public enum Classification: Sendable {
        case notSet, sinusRhythm, atrialFibrillation
        case inconclusiveLowHeartRate, inconclusiveHighHeartRate, inconclusiveOther, unrecognized
    }
    public enum SymptomsStatus: Sendable { case notSet, none, present }
}
#endif
/// 一条心电图记录（已归一化为 mV，时间从 0 开始）。
///
/// 设计取舍：
/// - `voltages` 用 `[Float]` 而非 `[Double]`：30 s × 512 Hz ≈ 15 k 点，Float 足够（ADC 有效位约 12 bit），
///   且 Core ML 输入就是 Float32，省一次转换。
/// - 保留 `appleClassification` 等官方字段。产品必须能与官方结论对照，不能假装没有。
public struct ECGRecord: Identifiable, Sendable {

    public let id: UUID
    public let startDate: Date
    /// 采样率（Hz）。Apple Watch 通常为 512。
    public let samplingFrequency: Double
    /// 电压序列，单位 mV，第 0 点对应 `startDate`。
    public let voltages: [Float]

    /// Apple 官方分类。注意：这不是我们的结论，只用于对照。
    public let appleClassification: HKElectrocardiogram.Classification
    public let appleAverageHeartRate: Double?
    public let appleSymptomsStatus: HKElectrocardiogram.SymptomsStatus
    /// Apple ECG 算法版本（HKAppleECGAlgorithmVersion）。
    public let appleAlgorithmVersion: Int?

    public var duration: TimeInterval {
        samplingFrequency > 0 ? Double(voltages.count) / samplingFrequency : 0
    }

    public init(
        id: UUID = UUID(),
        startDate: Date,
        samplingFrequency: Double,
        voltages: [Float],
        appleClassification: HKElectrocardiogram.Classification = .notSet,
        appleAverageHeartRate: Double? = nil,
        appleSymptomsStatus: HKElectrocardiogram.SymptomsStatus = .notSet,
        appleAlgorithmVersion: Int? = nil
    ) {
        self.id = id
        self.startDate = startDate
        self.samplingFrequency = samplingFrequency
        self.voltages = voltages
        self.appleClassification = appleClassification
        self.appleAverageHeartRate = appleAverageHeartRate
        self.appleSymptomsStatus = appleSymptomsStatus
        self.appleAlgorithmVersion = appleAlgorithmVersion
    }
}

extension HKElectrocardiogram.Classification {
    /// 官方分类的中文说明。不同 SDK 版本的「不确定」细分成员命名有差异，未来新增 case 统一走 default。
    public var zhDescription: String {
        switch self {
        case .sinusRhythm:                 return "窦性心律"
        case .atrialFibrillation:          return "心房颤动"
        case .inconclusiveLowHeartRate:    return "不确定（心率过低）"
        case .inconclusiveHighHeartRate:   return "不确定（心率过高）"
        case .inconclusiveOther:           return "不确定（其他原因）"
        case .notSet:                      return "未分类"
        default:                           return "不确定（记录质量差等）"
        }
    }
}
