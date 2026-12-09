import SwiftUI

struct TrendsView: View {
    @State private var period = 1
    @State private var metric = 0
    private let periods = ["7天", "30天", "90天", "全部"]
    private let metrics = ["HRV", "BPM", "QTc", "Stress", "All"]

    private var points: [TrendPoint] {
        switch metric {
        case 1: return DataStore.hrTrend
        case 2: return DataStore.qtcTrend
        case 3: return DataStore.stressTrend
        default: return DataStore.hrvTrend
        }
    }
    private var chartColor: Color {
        switch metric { case 1: return T.teal; case 2: return T.purple; case 3: return T.amber; default: return T.blue }
    }
    private var chartMax: CGFloat {
        switch metric { case 1: return 140; case 2: return 450; case 3: return 100; default: return 200 }
    }
    private var chartMin: CGFloat {
        switch metric { case 2: return 300; default: return 0 }
    }
    private var metricTitle: String {
        switch metric { case 1: return "心率趋势 (BPM)"; case 2: return "QTc 趋势 (ms)"; case 3: return "压力水平趋势"; default: return "HRV 趋势 (rMSSD)" }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("趋势").font(.system(size: 28, weight: .bold, design: .rounded)).foregroundColor(T.ink)
                    Spacer()
                    HStack(spacing: 6) {
                        Button(action: {}) { SmallDocButton(label: "CSV", color: T.green) }
                        Button(action: {}) { SmallDocButton(label: "PDF", color: T.red) }
                    }
                }
                HStack(spacing: 6) {
                    ForEach(periods.indices, id: \.self) { i in
                        Button(action: { period = i }) {
                            Text(periods[i]).font(.system(size: 12, weight: .semibold))
                                .foregroundColor(period == i ? .white : T.ink2)
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(period == i ? T.blue : T.card).clipShape(Capsule())
                                .shadow(color: T.shadowColor, radius: 3, x: 0, y: 1)
                        }.buttonStyle(.plain)
                    }
                    Spacer()
                    Image(systemName: "calendar").foregroundColor(T.ink2).font(.system(size: 14))
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(metrics.indices, id: \.self) { i in
                            Chip(text: metrics[i], selected: metric == i, color: T.blue, system: i == 0 ? "waveform.path.ecg" : (i == 1 ? "heart.fill" : (i == 2 ? "clock" : "gauge.badge.plus"))) { metric = i }
                        }
                    }
                }
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        Chip(text: "All", selected: false, color: T.ink2, system: "line.3.horizontal") {}
                        Chip(text: "Sinuses 24", selected: false, color: T.green, system: "checkmark.circle.fill") {}
                        Chip(text: "AFib", selected: false, color: T.red, system: "heart.fill") {}
                        Chip(text: "PAC 6", selected: false, color: T.amber, system: "bolt.fill") {}
                        Chip(text: "PVC 3", selected: false, color: T.red, system: "bolt.heart.fill") {}
                        Chip(text: "Pauses", selected: false, color: T.purple, system: "pause.circle.fill") {}
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        IconBadge(system: "waveform.path.ecg", color: T.blue, size: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(metricTitle).font(.system(size: 15, weight: .bold)).foregroundColor(T.ink)
                            Text("\(periods[period])").font(.system(size: 11)).foregroundColor(T.ink2)
                        }
                        Spacer()
                        HStack(spacing: 3) {
                            Image(systemName: "arrow.up.right").font(.system(size: 11, weight: .bold))
                            Text("增加").font(.system(size: 11, weight: .semibold))
                        }.foregroundColor(T.green).padding(.horizontal, 9).padding(.vertical, 5)
                        .background(T.greenSoft).clipShape(Capsule())
                    }
                    TrendChart(points: points, color: chartColor, minY: chartMin, maxY: chartMax).frame(height: 176)
                    HStack {
                        Text("10月5日").font(.system(size: 10)).foregroundColor(T.ink3)
                        Spacer()
                        Text("10月25日").font(.system(size: 10)).foregroundColor(T.ink3)
                        Spacer()
                        Text("11月3日").font(.system(size: 10)).foregroundColor(T.ink3)
                    }
                    HStack {
                        Spacer()
                        Text("\(points.count) 次读数").font(.system(size: 11, weight: .semibold)).foregroundColor(T.blue)
                    }
                }.cardStyle(14)
            }.padding(.horizontal, 16).padding(.top, 8).padding(.bottom, 24)
        }.background(T.bg)
    }
}

private struct SmallDocButton: View {
    let label: String, color: Color
    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "doc.fill").font(.system(size: 10))
            Text(label).font(.system(size: 11, weight: .bold))
        }.foregroundColor(.white).padding(.horizontal, 9).padding(.vertical, 6).background(color)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
    }
}

private struct Chip: View {
    let text: String, selected: Bool, color: Color, system: String, action: () -> Void
    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: system).font(.system(size: 11))
                Text(text).font(.system(size: 12, weight: .semibold))
            }.foregroundColor(selected ? .white : color)
            .padding(.horizontal, 12).padding(.vertical, 7)
            .background(selected ? color : color.opacity(0.10)).clipShape(Capsule())
        }.buttonStyle(.plain)
    }
}
