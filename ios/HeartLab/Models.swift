import Foundation

struct ECGRecord: Identifiable, Hashable {
    let id: String
    let date: Date
    let duration: Int
    let heartRate: Int
    let minHR: Int
    let maxHR: Int
    let hrv: Int
    let sdnn: Int
    let rmssd: Int
    let pnn50: Int
    let qt: Int
    let qtc: Int
    let pac: Int
    let pvc: Int
    let bigeminy: Int
    let trigeminy: Int
    let pause: Int
    let signalQuality: Int
    let classification: Classification
    let note: String

    enum Classification: String {
        case normal = "窦性心律"
        case pac = "房性早搏"
        case pvc = "室性早搏"
        case afib = "心房颤动"
        case uncertain = "不确定"
    }

    var dateText: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日 HH:mm"; return f.string(from: date)
    }
    var shortDate: String {
        let f = DateFormatter(); f.locale = Locale(identifier: "zh_CN")
        f.dateFormat = "M月d日"; return f.string(from: date)
    }
}

struct TrendPoint: Identifiable {
    let id = UUID()
    let date: Date
    let value: Double
}

enum DataStore {
    static let records: [ECGRecord] = {
        var cal = Calendar(identifier: .gregorian)
        func day(_ d: Int, _ h: Int, _ m: Int) -> Date {
            cal.date(from: DateComponents(year: 2026, month: 11, day: d, hour: h, minute: m)) ?? Date()
        }
        return [
            ECGRecord(id: "1", date: day(3,7,40), duration: 30, heartRate: 72, minHR: 68, maxHR: 89, hrv: 30, sdnn: 38, rmssd: 30, pnn50: 12, qt: 361, qtc: 381, pac: 1, pvc: 2, bigeminy: 0, trigeminy: 0, pause: 0, signalQuality: 83, classification: .normal, note: "本次记录与正常窦性心律相符：电冲动似乎源自窦房结并有序传导。"),
            ECGRecord(id: "2", date: day(2,21,15), duration: 30, heartRate: 68, minHR: 62, maxHR: 79, hrv: 42, sdnn: 51, rmssd: 42, pnn50: 18, qt: 372, qtc: 390, pac: 0, pvc: 0, bigeminy: 0, trigeminy: 0, pause: 0, signalQuality: 91, classification: .normal, note: "窦性心律，信号质量良好。"),
            ECGRecord(id: "3", date: day(1,8,22), duration: 30, heartRate: 81, minHR: 70, maxHR: 96, hrv: 26, sdnn: 33, rmssd: 26, pnn50: 9, qt: 348, qtc: 399, pac: 3, pvc: 1, bigeminy: 1, trigeminy: 0, pause: 0, signalQuality: 76, classification: .pac, note: "检测到可能的房性早搏，偶见二联律模式。"),
            ECGRecord(id: "4", date: day(30,19,5), duration: 30, heartRate: 75, minHR: 66, maxHR: 92, hrv: 35, sdnn: 44, rmssd: 35, pnn50: 14, qt: 355, qtc: 388, pac: 0, pvc: 4, bigeminy: 0, trigeminy: 1, pause: 1, signalQuality: 80, classification: .pvc, note: "可见室性早搏与一次心跳停顿（>2秒）。"),
            ECGRecord(id: "5", date: day(28,12,30), duration: 30, heartRate: 69, minHR: 63, maxHR: 82, hrv: 48, sdnn: 58, rmssd: 48, pnn50: 22, qt: 368, qtc: 379, pac: 0, pvc: 0, bigeminy: 0, trigeminy: 0, pause: 0, signalQuality: 94, classification: .normal, note: "窦性心律，HRV 处于良好范围。"),
            ECGRecord(id: "6", date: day(26,7,48), duration: 30, heartRate: 88, minHR: 74, maxHR: 104, hrv: 22, sdnn: 28, rmssd: 22, pnn50: 7, qt: 342, qtc: 405, pac: 2, pvc: 3, bigeminy: 0, trigeminy: 0, pause: 0, signalQuality: 71, classification: .pvc, note: "心率偏快，QTc 可能延长，建议复查。"),
            ECGRecord(id: "7", date: day(24,20,10), duration: 30, heartRate: 71, minHR: 65, maxHR: 85, hrv: 39, sdnn: 47, rmssd: 39, pnn50: 16, qt: 360, qtc: 384, pac: 0, pvc: 0, bigeminy: 0, trigeminy: 0, pause: 0, signalQuality: 88, classification: .normal, note: "窦性心律。"),
            ECGRecord(id: "8", date: day(22,6,55), duration: 30, heartRate: 66, minHR: 60, maxHR: 78, hrv: 55, sdnn: 64, rmssd: 55, pnn50: 27, qt: 374, qtc: 376, pac: 0, pvc: 0, bigeminy: 0, trigeminy: 0, pause: 0, signalQuality: 92, classification: .normal, note: "极佳的心率变异性，恢复良好。")
        ]
    }()

    static let hrTrend: [TrendPoint] = [72,70,68,74,81,76,71,69,75,88,79,72,68,73,66,70,77,71,69,74,80,75,72,68].enumerated().map { i, v in
        TrendPoint(date: Calendar.current.date(byAdding: .day, value: -(23-i), to: Date())!, value: Double(v))
    }
    static let hrvTrend: [TrendPoint] = [70,62,48,55,80,78,82,75,68,30,70,85,88,72,55,42,70,90,95,78,65,72,60,48].enumerated().map { i, v in
        TrendPoint(date: Calendar.current.date(byAdding: .day, value: -(23-i), to: Date())!, value: Double(v))
    }
    static let qtcTrend: [TrendPoint] = [381,388,379,390,399,384,388,376,405,381,390,377,383,392,380,386,378,381,394,385,379,388,382,381].enumerated().map { i, v in
        TrendPoint(date: Calendar.current.date(byAdding: .day, value: -(23-i), to: Date())!, value: Double(v))
    }
    static let stressTrend: [TrendPoint] = [51,45,58,62,70,48,40,38,65,72,50,35,32,44,60,68,42,30,28,46,55,50,58,51].enumerated().map { i, v in
        TrendPoint(date: Calendar.current.date(byAdding: .day, value: -(23-i), to: Date())!, value: Double(v))
    }

    static let cardiacScore = 79
    static let totalPAC = 282
    static let totalPVC = 294
    static let rhythmDisturbance = 274
    static let tachycardiaCount = 382
    static let qtcVariation = 33
    static let stressValue = 51
    static let stressMin = 37
    static let stressMax = 62
}
