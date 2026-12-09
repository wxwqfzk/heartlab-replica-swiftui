import SwiftUI

struct HealthView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("健康").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(T.ink)

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("压力水平").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                        Spacer()
                        Text("来自 HRV").font(.system(size: 11)).foregroundColor(T.ink3)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("中等").font(.system(size: 26, weight: .bold, design: .rounded)).foregroundColor(T.amber)
                            Text("压力水平处于常见范围内。心率变异性提示自主神经反应较为平衡。")
                                .font(.system(size: 11)).foregroundColor(T.ink2).fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        GaugeRing(value: DataStore.stressValue, size: 92)
                    }
                }.cardStyle(14)

                VStack(alignment: .leading, spacing: 10) {
                    Text("心率变异性 (HRV)").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                    HStack(spacing: 10) {
                        InfoPill(title: "rMSSD", value: "30 ms", color: T.blue)
                        InfoPill(title: "SDNN", value: "38 ms", color: T.purple)
                    }
                    HStack(spacing: 10) {
                        InfoPill(title: "pNN50", value: "12%", color: T.teal)
                        InfoPill(title: "平均 HRV", value: "30 ms", color: T.green)
                    }
                    Text("正常 HRV (30 ms) - 在典型范围内。心率变异性测量心跳之间的时间变化。高 HRV 表明自主神经系统健康，压力适应性良好。")
                        .font(.system(size: 11)).foregroundColor(T.ink2).lineSpacing(3)
                }.cardStyle(14)

                VStack(alignment: .leading, spacing: 8) {
                    Text("信号质量").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                    HStack {
                        Image(systemName: "checkmark.circle.fill").foregroundColor(T.green)
                        Text("83%").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundColor(T.ink)
                        Spacer()
                        Text("良好").font(.system(size: 13, weight: .semibold)).foregroundColor(T.green)
                    }
                    Text("信号质量衡量心电图记录的清晰度和可靠性。自动评估，仅供参考。").font(.system(size: 11)).foregroundColor(T.ink2)
                }.cardStyle(14)

                VStack(alignment: .leading, spacing: 10) {
                    Text("改善建议").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
                    ForEach(["深而慢的呼吸", "规律、高质量的睡眠", "适度的体育锻炼", "冥想或瑜伽", "限制酒精和咖啡因摄入"], id: \.self) { s in
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill").foregroundColor(T.green).font(.system(size: 13))
                            Text(s).font(.system(size: 12)).foregroundColor(T.ink)
                            Spacer()
                        }.padding(.vertical, 3)
                    }
                }.cardStyle(14)

                Text("分析和评分仅供参考，不构成医疗诊断。请务必咨询医生。")
                    .font(.system(size: 10)).foregroundColor(T.ink3)
                    .frame(maxWidth: .infinity, alignment: .center).padding(.horizontal, 20)
            }.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }.background(T.bg)
    }
}
