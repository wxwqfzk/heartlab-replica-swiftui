import SwiftUI

struct ECGListView: View {
    @State private var filter = 0
    let onOpen: (ECGRecord) -> Void
    private let filters = ["全部", "正常", "PAC", "PVC", "房颤"]

    private var filtered: [ECGRecord] {
        switch filter {
        case 1: return DataStore.records.filter { $0.classification == .normal }
        case 2: return DataStore.records.filter { $0.classification == .pac }
        case 3: return DataStore.records.filter { $0.classification == .pvc }
        case 4: return DataStore.records.filter { $0.classification == .afib }
        default: return DataStore.records
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("心电图").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(T.ink)
                    Spacer()
                    Text("共 \(DataStore.records.count) 条").font(.system(size: 12)).foregroundColor(T.ink2)
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(filters.indices, id: \.self) { i in
                            Button(action: { filter = i }) {
                                Text(filters[i]).font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(filter == i ? .white : T.ink2)
                                    .padding(.horizontal, 14).padding(.vertical, 7)
                                    .background(filter == i ? T.blue : T.card).clipShape(Capsule())
                                    .shadow(color: T.shadowColor, radius: 3, x: 0, y: 1)
                            }.buttonStyle(.plain)
                        }
                    }
                }
                ForEach(filtered) { rec in
                    Button { onOpen(rec) } label: { ListRow(record: rec) }.buttonStyle(.plain)
                }
                if filtered.isEmpty {
                    Text("没有符合条件的心电图").font(.system(size: 13)).foregroundColor(T.ink3)
                        .frame(maxWidth: .infinity).padding(.vertical, 40)
                }
            }.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }.background(T.bg)
    }
}

private struct ListRow: View {
    let record: ECGRecord
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(record.dateText).font(.system(size: 14, weight: .semibold)).foregroundColor(T.ink)
                Spacer()
                StatusPill(text: record.classification.rawValue, classification: record.classification)
            }
            ECGWave(seed: Int(record.id) ?? 1, showGrid: false, beats: 8, lineColor: T.ecgRed).frame(height: 50)
            HStack(spacing: 14) {
                Label("\(record.heartRate) BPM", systemImage: "heart.fill").foregroundColor(T.red)
                Label("\(record.hrv) ms", systemImage: "waveform.path.ecg").foregroundColor(T.blue)
                Label("\(record.duration) 秒", systemImage: "timer").foregroundColor(T.ink2)
                Spacer()
                Text("质量 \(record.signalQuality)%").font(.system(size: 10)).foregroundColor(T.ink3)
            }.font(.system(size: 11))
        }.cardStyle(14)
    }
}

private struct StatusPill: View {
    let text: String, classification: ECGRecord.Classification
    var body: some View {
        let color: Color = classification == .normal ? T.green : (classification == .afib ? T.red : T.amber)
        Text(text).font(.system(size: 11, weight: .semibold)).foregroundColor(color)
            .padding(.horizontal, 9).padding(.vertical, 4).background(color.opacity(0.12)).clipShape(Capsule())
    }
}
