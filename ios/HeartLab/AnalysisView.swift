import SwiftUI

struct AnalysisView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("分析").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(T.ink)

                VStack(spacing: 8) {
                    HStack {
                        Text("心脏评分").font(.system(size: 15, weight: .medium)).foregroundColor(T.ink2)
                        Spacer()
                        Text("基于 \(DataStore.records.count) 份心电图").font(.system(size: 11)).foregroundColor(T.ink3)
                    }
                    ScoreRing(value: DataStore.cardiacScore, size: 150)
                    Text("良好").font(.system(size: 14, weight: .semibold)).foregroundColor(T.green)
                }.frame(maxWidth: .infinity).cardStyle(14)

                VStack(alignment: .leading, spacing: 10) {
                    Text("关键指标").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                    HStack(spacing: 10) {
                        InfoPill(title: "平均心率", value: "72 BPM", color: T.red)
                        InfoPill(title: "平均 HRV", value: "35 ms", color: T.blue)
                    }
                    HStack(spacing: 10) {
                        InfoPill(title: "总 PAC", value: "\(DataStore.totalPAC)", color: T.magenta)
                        InfoPill(title: "总 PVC", value: "\(DataStore.totalPVC)", color: T.teal)
                    }
                }.cardStyle(14)

                VStack(alignment: .leading, spacing: 12) {
                    Text("心律分布").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                    DistributionRow(label: "正常窦性心律", value: 62, color: T.green)
                    DistributionRow(label: "房性早搏 (PAC)", value: 18, color: T.magenta)
                    DistributionRow(label: "室性早搏 (PVC)", value: 15, color: T.teal)
                    DistributionRow(label: "其他", value: 5, color: T.ink3)
                }.cardStyle(14)

                VStack(alignment: .leading, spacing: 10) {
                    Text("分析说明").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                    Text("该评分是三个关键因素的加权平均值，仅考虑信号质量良好的心电图。分析结果仅供信息和一般健康目的，不构成医疗诊断。")
                        .font(.system(size: 12)).foregroundColor(T.ink2).lineSpacing(4)
                }.cardStyle(14)
            }.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }.background(T.bg)
    }
}

private struct DistributionRow: View {
    let label: String, value: Int, color: Color
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                Text(label).font(.system(size: 12)).foregroundColor(T.ink)
                Spacer()
                Text("\(value)%").font(.system(size: 12, weight: .semibold)).foregroundColor(color)
            }
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(T.line).frame(height: 8)
                    Capsule().fill(color).frame(width: geo.size.width * CGFloat(value) / 100, height: 8)
                }
            }.frame(height: 8)
        }
    }
}
