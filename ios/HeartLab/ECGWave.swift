import SwiftUI

struct ECGWave: View {
    let seed: Int
    var showGrid: Bool = true
    var showLabels: Bool = false
    var lineColor: Color = T.ecgRed
    var beats: Int = 7
    var highlightPVC: Bool = false

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            ZStack {
                if showGrid { GridLayer().fill(T.gridLine) }
                if showGrid { GridMajorLayer().stroke(T.gridMajor, lineWidth: 0.8) }
                WaveShape(seed: seed, beats: beats, highlightPVC: highlightPVC)
                    .stroke(lineColor, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                if showLabels { LabelLayer(seed: seed, beats: beats) }
            }
            .clipped()
        }
    }
}

private struct GridLayer: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let step: CGFloat = 8
        var x: CGFloat = 0
        while x <= r.width { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: r.height)); x += step }
        var y: CGFloat = 0
        while y <= r.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: r.width, y: y)); y += step }
        return p
    }
}

private struct GridMajorLayer: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        let step: CGFloat = 40
        var x: CGFloat = 0
        while x <= r.width { p.move(to: CGPoint(x: x, y: 0)); p.addLine(to: CGPoint(x: x, y: r.height)); x += step }
        var y: CGFloat = 0
        while y <= r.height { p.move(to: CGPoint(x: 0, y: y)); p.addLine(to: CGPoint(x: r.width, y: y)); y += step }
        return p
    }
}

private func beatValue(_ phase: Double, pvc: Bool) -> Double {
    let p = 0.10 * exp(-pow((phase - 0.10) / 0.028, 2))
    let q = -0.09 * exp(-pow((phase - 0.17) / 0.012, 2))
    let rHeight = pvc ? 0.72 : 1.0
    let rWidth = pvc ? 0.030 : 0.013
    let r = rHeight * exp(-pow((phase - 0.20) / rWidth, 2))
    let s = (pvc ? -0.18 : -0.26) * exp(-pow((phase - 0.245) / 0.018, 2))
    let t = (pvc ? -0.20 : 0.24) * exp(-pow((phase - (pvc ? 0.52 : 0.46)) / 0.055, 2))
    return p + q + r + s + t
}

private struct WaveShape: Shape {
    let seed: Int
    let beats: Int
    var highlightPVC: Bool
    func path(in r: CGRect) -> Path {
        var p = Path()
        let base = r.height * 0.60
        let amp = r.height * 0.42
        let perBeat = r.width / CGFloat(beats)
        let samplesPerBeat = 46
        var first = true
        for b in 0..<beats {
            let isPVC = highlightPVC && (b == beats/2 || (seed + b) % 7 == 0)
            let jitterSeed = seed + b * 13
            for s in 0...samplesPerBeat {
                let phase = Double(s) / Double(samplesPerBeat)
                var v = beatValue(phase, pvc: isPVC)
                let noise = sin(Double(jitterSeed) * 1.7 + phase * 22.0) * 0.012
                v += noise
                let x = r.minX + CGFloat(b) * perBeat + CGFloat(phase) * perBeat
                let y = base - CGFloat(v) * amp
                let pt = CGPoint(x: x, y: y)
                if first { p.move(to: pt); first = false } else { p.addLine(to: pt) }
            }
        }
        return p
    }
}

private struct LabelLayer: View {
    let seed: Int
    let beats: Int
    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let perBeat = w / CGFloat(beats)
            ForEach(0..<beats, id: \.self) { b in
                let x = perBeat * CGFloat(b) + perBeat * 0.20
                let y = h * 0.60 - h * 0.42 * 1.0
                BeatBadge(text: "R", color: T.blue).position(x: x, y: max(12, y - 12))
                if (seed + b) % 3 == 0 {
                    BeatBadge(text: "A", color: T.magenta).position(x: x + perBeat * 0.55, y: h * 0.60 - h * 0.42 * 0.10 - 12)
                }
                if (seed + b) % 5 == 0 {
                    BeatBadge(text: "V", color: T.teal).position(x: x + perBeat * 0.72, y: h * 0.60 + h * 0.42 * 0.26 + 10)
                }
            }
        }
    }
}

private struct BeatBadge: View {
    let text: String
    let color: Color
    var body: some View {
        ZStack {
            Circle().fill(color).frame(width: 17, height: 17)
            Text(text).font(.system(size: 10, weight: .bold)).foregroundColor(.white)
        }
    }
}
