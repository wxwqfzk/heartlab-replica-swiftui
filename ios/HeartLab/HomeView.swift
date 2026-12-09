import SwiftUI

struct HomeView: View {
    @Binding var selectedTab: Int
    let onOpenRecord: (ECGRecord) -> Void
    let onOpenAnalysis: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("晚上好 🌙").font(.system(size: 15)).foregroundColor(T.ink2)
                        Text("Max").font(.system(size: 27, weight: .bold, design: .rounded)).foregroundColor(T.ink)
                    }
                    Spacer()
                    ZStack {
                        Circle().fill(T.purpleSoft).frame(width: 40, height: 40)
                        Image(systemName: "person.crop.circle.fill").font(.system(size: 26)).foregroundColor(T.purple)
                    }
                }.padding(.horizontal, 2)

                Button(action: onOpenAnalysis) {
                    ZStack {
                        LinearGradient(colors: [Color(uiColor: UIColor(red: 0.85, green: 0.95, blue: 1.0, alpha: 1)), Color(uiColor: UIColor(red: 0.92, green: 0.97, blue: 1.0, alpha: 1))], startPoint: .topLeading, endPoint: .bottomTrailing)
                        VStack(spacing: 8) {
                            Text("您的心脏评分").font(.system(size: 14, weight: .medium)).foregroundColor(T.ink2)
                            ScoreRing(value: DataStore.cardiacScore, size: 128)
                            HStack(spacing: 4) {
                                Image(systemName: "heart.fill").font(.system(size: 12)).foregroundColor(T.green)
                                Text("良好").font(.system(size: 14, weight: .semibold)).foregroundColor(T.green)
                            }
                        }.padding(.vertical, 16)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: T.cardR, style: .continuous))
                    .shadow(color: T.shadowColor, radius: 10, x: 0, y: 3)
                }.buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 10) {
                    Text("心律失常概览").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                    SummaryRow(icon: "heart.text.square.fill", color: T.red, title: "可能的早搏 (PAC/PVC)", detail: "\(DataStore.totalPAC) 次 PAC · \(DataStore.totalPVC) 次 PVC", value: "\(DataStore.rhythmDisturbance)")
                    SummaryRow(icon: "waveform.path.ecg", color: T.blue, title: "心动过缓/心动过速", detail: "心率异常记录", value: "\(DataStore.tachycardiaCount)")
                    SummaryRow(icon: "timer", color: T.amber, title: "可能的QT间期变异", detail: "QTc 异常记录", value: "\(DataStore.qtcVariation)")
                    SummaryRow(icon: "bolt.heart.fill", color: T.magenta, title: "可能的异位节律", detail: "二联律 / 三联律", value: "—")
                }.cardStyle(14)

                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("压力").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                        Spacer()
                        Text("基于 HRV").font(.system(size: 11)).foregroundColor(T.ink3)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 6) {
                            Text("中等").font(.system(size: 24, weight: .bold, design: .rounded)).foregroundColor(T.amber)
                            HStack(spacing: 12) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("最小").font(.system(size: 10)).foregroundColor(T.ink3)
                                    Text("\(DataStore.stressMin)").font(.system(size: 14, weight: .semibold)).foregroundColor(T.green)
                                }
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("最大").font(.system(size: 10)).foregroundColor(T.ink3)
                                    Text("\(DataStore.stressMax)").font(.system(size: 14, weight: .semibold)).foregroundColor(T.red)
                                }
                            }
                        }
                        Spacer()
                        GaugeRing(value: DataStore.stressValue, size: 76)
                    }
                }.cardStyle(14)

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("最近的心电图").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                        Spacer()
                        Button("查看全部 ›") { selectedTab = 1 }.font(.system(size: 13)).foregroundColor(T.blue)
                    }
                    ForEach(Array(DataStore.records.prefix(3))) { rec in
                        Button { onOpenRecord(rec) } label: { RecentRow(record: rec) }.buttonStyle(.plain)
                    }
                }.cardStyle(14)
            }
            .padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }.background(T.bg)
    }
}

private struct SummaryRow: View {
    let icon: String, color: Color, title: String, detail: String, value: String
    var body: some View {
        HStack(spacing: 12) {
            IconBadge(system: icon, color: color, size: 38)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .semibold)).foregroundColor(T.ink)
                Text(detail).font(.system(size: 11)).foregroundColor(T.ink2)
            }
            Spacer()
            Text(value).font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(color)
        }.padding(.vertical, 4)
    }
}

private struct RecentRow: View {
    let record: ECGRecord
    var body: some View {
        HStack(spacing: 12) {
            ECGWave(seed: Int(record.id) ?? 1, showGrid: false, beats: 5, lineColor: T.ecgRed)
                .frame(width: 84, height: 34).background(T.bg)
                .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(record.dateText).font(.system(size: 13, weight: .semibold)).foregroundColor(T.ink)
                Text("\(record.heartRate) BPM · HRV \(record.hrv) ms").font(.system(size: 11)).foregroundColor(T.ink2)
            }
            Spacer()
            Text(record.classification.rawValue).font(.system(size: 11, weight: .medium)).foregroundColor(record.classification == .normal ? T.green : T.amber)
        }.padding(.vertical, 6)
    }
}
