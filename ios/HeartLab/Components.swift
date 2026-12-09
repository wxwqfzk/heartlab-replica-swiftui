import SwiftUI

struct ScoreRing: View {
    let value: Int
    var size: CGFloat = 132
    var lineWidth: CGFloat = 12
    var body: some View {
        ZStack {
            Circle().stroke(T.blue.opacity(0.14), lineWidth: lineWidth)
            Circle().trim(from: 0, to: CGFloat(value) / 100)
                .stroke(T.gradBlue, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(value)").font(.system(size: size * 0.32, weight: .bold, design: .rounded)).foregroundColor(T.ink)
                Text("/ 100").font(.system(size: size * 0.11)).foregroundColor(T.ink3)
            }
        }.frame(width: size, height: size)
    }
}

struct GaugeRing: View {
    let value: Int
    var max: Int = 100
    var size: CGFloat = 78
    var body: some View {
        ZStack {
            Circle().stroke(T.amber.opacity(0.16), lineWidth: 9)
            Circle().trim(from: 0, to: CGFloat(min(value, max)) / CGFloat(max))
                .stroke(T.gradAmber, style: StrokeStyle(lineWidth: 9, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text("\(value)").font(.system(size: 20, weight: .bold, design: .rounded)).foregroundColor(T.ink)
        }.frame(width: size, height: size)
    }
}

struct IconBadge: View {
    let system: String
    let color: Color
    var size: CGFloat = 34
    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous).fill(color.opacity(0.14))
            Image(systemName: system).font(.system(size: size * 0.46, weight: .semibold)).foregroundColor(color)
        }.frame(width: size, height: size)
    }
}

struct InfoPill: View {
    let title: String
    let value: String
    var color: Color = T.blue
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(.system(size: 17, weight: .bold, design: .rounded)).foregroundColor(color)
            Text(title).font(.system(size: 11)).foregroundColor(T.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(color.opacity(0.07))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct StatusChip: View {
    let text: String
    let color: Color
    let system: String
    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: system).font(.system(size: 11, weight: .bold))
            Text(text).font(.system(size: 12, weight: .semibold))
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(color).foregroundColor(.white).clipShape(Capsule())
    }
}

struct TrendChart: View {
    let points: [TrendPoint]
    var color: Color = T.blue
    var showAverage: Bool = true
    var minY: CGFloat = 0
    var maxY: CGFloat = 200

    private var values: [Double] { points.map { $0.value } }
    private var avg: Double { values.isEmpty ? 0 : values.reduce(0,+) / Double(values.count) }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let padTop: CGFloat = 10, padBottom: CGFloat = 22
            let drawH = h - padTop - padBottom
            ZStack {
                ForEach(0..<4, id: \.self) { i in
                    let y = padTop + drawH * CGFloat(i) / 3
                    Path { p in p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: w, y: y)) }
                        .stroke(T.line, lineWidth: 1)
                }
                if showAverage {
                    let ay = padTop + drawH * CGFloat(1 - (avg - Double(minY)) / Double(maxY - minY))
                    Path { p in p.move(to: CGPoint(x: 0, y: ay)); p.addLine(to: CGPoint(x: w, y: ay)) }
                        .stroke(T.ink3.opacity(0.4), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
                if points.count > 1 {
                    let coords = points.enumerated().map { i, pt -> CGPoint in
                        let x = (CGFloat(i) / CGFloat(points.count - 1)) * w
                        let norm = CGFloat((pt.value - Double(minY)) / Double(maxY - minY))
                        return CGPoint(x: x, y: padTop + drawH * CGFloat(1 - min(max(norm, 0), 1)))
                    }
                    Path { p in
                        p.move(to: coords[0])
                        for i in 1..<coords.count {
                            let prev = coords[i-1], cur = coords[i]
                            let mid = CGPoint(x: (prev.x + cur.x)/2, y: (prev.y + cur.y)/2)
                            p.addCurve(to: mid, control1: CGPoint(x: mid.x, y: prev.y), control2: CGPoint(x: mid.x, y: cur.y))
                        }
                        p.addLine(to: coords.last!)
                    }.stroke(color, style: StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    ForEach(coords.indices, id: \.self) { i in
                        Circle().fill(color).frame(width: 6, height: 6).position(coords[i])
                    }
                }
            }
        }
    }
}
