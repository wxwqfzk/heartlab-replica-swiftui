import Foundation
#if canImport(HealthKit)
import HealthKit

public enum ECGSourceError: LocalizedError {
    case healthDataUnavailable
    case notAuthorized
    case emptyVoltageSeries
    case queryFailed(Error)

    public var errorDescription: String? {
        switch self {
        case .healthDataUnavailable:
            return "此设备不支持健康数据（HealthKit 不可用）。"
        case .notAuthorized:
            return "未获得心电图读取权限。请在「设置 → 健康 → 数据访问」中允许。"
        case .emptyVoltageSeries:
            return "该记录没有可读取的电压数据。"
        case .queryFailed(let e):
            return "读取健康数据失败：\(e.localizedDescription)"
        }
    }
}

/// 从 HealthKit 读取 Apple Watch 心电图。
///
/// 三个容易踩空的点（实现里都处理了）：
/// 1. `HKSampleQuery` 只返回**样本**（分类、平均心率、采样率），波形必须再用 `HKElectrocardiogramQuery`
///    逐点取回 —— 30 s × 512 Hz 约 15,000 次回调，必须缓冲后一次性返回，切勿逐点刷新 UI。
/// 2. 电压是 `HKQuantity`，单位需用 `HKUnit.voltUnit(with: .milli)` 显式取 mV，否则量级会差 1000 倍。
/// 3. 回调可能被调用多次/并发，`continuation` 必须保证只 resume 一次，否则崩溃。
public actor HealthKitECGSource {

    private let store = HKHealthStore()

    /// 一次性原子闸门，保证 continuation 只 resume 一次。
    private final class ResumeGate: @unchecked Sendable {
        private let lock = NSLock()
        private var done = false
        func tryFinish(_ body: () -> Void) {
            lock.lock(); defer { lock.unlock() }
            guard !done else { return }
            done = true
            body()
        }
    }

    public init() {}

    // MARK: - 授权

    public func requestAuthorization() async throws {
        guard HKHealthStore.isHealthDataAvailable() else {
            throw ECGSourceError.healthDataUnavailable
        }
        let ecgType = HKObjectType.electrocardiogramType()
        do {
            try await store.requestAuthorization(toShare: [], read: [ecgType])
        } catch {
            throw ECGSourceError.queryFailed(error)
        }
    }

    /// 只读权限，无法用 `authorizationStatus` 判断是否已授权（HealthKit 出于隐私不暴露读权限状态）。
    /// 实践做法：直接查询，返回空数组 + 无错误时提示用户去「健康」App 里授权。
    public func authorizationStatus() -> HKAuthorizationStatus {
        store.authorizationStatus(for: HKObjectType.electrocardiogramType())
    }

    // MARK: - 变更通知

    /// App 在前台运行期间，「健康」里的心电图有新增 / 删除时发出一个事件（`HKObserverQuery`）。
    /// 注意：observer 注册后通常会立即回调一次；App 挂起期间不会回调，回到前台需另行刷新。
    public func changes() -> AsyncStream<Void> {
        let store = self.store
        return AsyncStream { continuation in
            let query = HKObserverQuery(sampleType: HKObjectType.electrocardiogramType(),
                                        predicate: nil) { _, completion, _ in
                continuation.yield(())
                completion()
            }
            store.execute(query)
            continuation.onTermination = { _ in store.stop(query) }
        }
    }

    // MARK: - 查询

    /// 取最近的心电图样本（不含波形，很快）。
    public func recentSamples(limit: Int = 50, since: Date? = nil) async throws -> [HKElectrocardiogram] {
        let ecgType = HKObjectType.electrocardiogramType()
        let predicate = since.map {
            HKQuery.predicateForSamples(withStart: $0, end: nil, options: .strictStartDate)
        }
        let sort = [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]

        return try await withCheckedThrowingContinuation { (cont: CheckedContinuation<[HKElectrocardiogram], Error>) in
            let gate = ResumeGate()
            let query = HKSampleQuery(
                sampleType: ecgType,
                predicate: predicate,
                limit: limit,
                sortDescriptors: sort
            ) { _, samples, error in
                gate.tryFinish {
                    if let error {
                        cont.resume(throwing: ECGSourceError.queryFailed(error))
                    } else {
                        cont.resume(returning: (samples as? [HKElectrocardiogram]) ?? [])
                    }
                }
            }
            store.execute(query)
        }
    }

    /// 取一条记录的完整电压序列（mV）。
    public func voltages(for sample: HKElectrocardiogram) async throws -> [Float] {
        let expected = sample.numberOfVoltageMeasurements
        guard expected > 0 else { throw ECGSourceError.emptyVoltageSeries }

        return try await withCheckedThrowingContinuation { (cont: CheckedContinuation<[Float], Error>) in
            let gate = ResumeGate()
            // 预分配：Apple 典型 15,175 点，避免反复扩容
            var buffer = [Float]()
            buffer.reserveCapacity(expected)

            let query = HKElectrocardiogramQuery(sample) { _, result in
                switch result {
                case .measurement(let measurement):
                    // 单导联（等同 Lead I）。其它导联目前不存在，但接口是通用的。
                    if let q = measurement.quantity(for: .appleWatchSimilarToLeadI) {
                        buffer.append(Float(q.doubleValue(for: HKUnit.voltUnit(with: .milli))))
                    }
                case .done:
                    gate.tryFinish {
                        if buffer.isEmpty {
                            cont.resume(throwing: ECGSourceError.emptyVoltageSeries)
                        } else {
                            cont.resume(returning: buffer)
                        }
                    }
                case .error(let error):
                    gate.tryFinish { cont.resume(throwing: ECGSourceError.queryFailed(error)) }
                @unknown default:
                    gate.tryFinish { cont.resume(throwing: ECGSourceError.emptyVoltageSeries) }
                }
            }
            store.execute(query)
        }
    }

    /// 取一条完整记录（样本 + 波形 + 官方元数据）。
    public func record(from sample: HKElectrocardiogram) async throws -> ECGRecord {
        let volts = try await voltages(for: sample)

        // 采样率：HKQuantity，单位 count/second
        let hz = sample.samplingFrequency?
            .doubleValue(for: HKUnit.count().unitDivided(by: .second())) ?? 512

        let algVersion = (sample.metadata?[HKMetadataKeyAppleECGAlgorithmVersion] as? NSNumber)?.intValue

        return ECGRecord(
            id: sample.uuid,            // 与 HealthKit 样本同 id，App 层据此把详情分析结果写回缓存
            startDate: sample.startDate,
            samplingFrequency: hz,
            voltages: volts,
            appleClassification: sample.classification,
            appleAverageHeartRate: sample.averageHeartRate?
                .doubleValue(for: HKUnit.count().unitDivided(by: .minute())),
            appleSymptomsStatus: sample.symptomsStatus,
            appleAlgorithmVersion: algVersion
        )
    }

    /// 批量（顺序执行，避免 15k×N 次回调把内存打满）。建议一次 ≤ 20 条。
    public func records(from samples: [HKElectrocardiogram]) async throws -> [ECGRecord] {
        var out: [ECGRecord] = []
        out.reserveCapacity(samples.count)
        for s in samples {
            do {
                out.append(try await record(from: s))
            } catch {
                // 单条失败不阻断整体：记录质量差的条目本来就可能没有电压数据
                continue
            }
        }
        return out
    }
}
#endif
