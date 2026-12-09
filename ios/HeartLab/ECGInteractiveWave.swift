import SwiftUI

/// 逐搏标注类型，与 ECGSignalData.kinds 的数值对应。
/// 保留 HeartLab 原版的 R / A / V 圆形标注视觉。
enum ECGBeatKind: Int {
    case normal = 0
    case pac = 1
    case pvc = 2

    var label: String {
        switch self {
        case .normal: return "R"
        case .pac: return "A"
        case .pvc: return "V"
        }
    }

    var color: Color {
        switch self {
        case .normal: return T.blue
        case .pac: return T.magenta
        case .pvc: return T.teal
        }
    }
}

/// 可平移浏览的主波形：红色心电纸网格 + 时间轴 + R/A/V 标记带 + 波形 + 定标。
/// 绘制逻辑参考 ecg-analyzer 的 ECGZoomView，视觉沿用 HeartLab 原版。
struct ECGInteractiveWave: View {
    let data: ECGSignalData
    let visibleSeconds: Double
    let centerSec: Double
    var showMarkers: Bool = true
    var showGrid: Bool = true

    private let axisH: CGFloat = 20
    private let markerH: CGFloat = 46
    private let bottomH: CGFloat = 26

    private static let msFmt: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.usesGroupingSeparator = true
        f.maximumFractionDigits = 0
        return f
    }()

    var body: some View {
        Canvas { ctx, size in
            let waveTop = axisH + markerH
            // 防御：首次布局 size 可能为 0，负数尺寸会产生 NaN 坐标触发绘制陷阱
            guard size.width > 10, size.height > waveTop + bottomH,
                  data.volts.count > 2, data.fs > 0 else { return }

            let total = data.totalSeconds
            let vis = min(visibleSeconds, total)
            guard vis.isFinite, vis > 0.01 else { return }
            let start = max(0, min(centerSec - vis / 2, total - vis))
            let startSample = min(max(0, Int(start * data.fs)), data.volts.count - 1)
            let count = max(0, min(data.volts.count - startSample, Int(vis * data.fs)))
            guard count > 2 else { return }

            let pxPerSec = size.width / vis
            let waveH = size.height - waveTop - bottomH
            let midY = waveTop + waveH / 2
            let pxPerMV = max(0.5, waveH / 3.2)

            ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .color(.white))

            // 红色心电纸：小格 0.04 s × 0.1 mV，每 5 格一条粗线。
            // 竖线锚定绝对时间，拖动时网格随波形一起平移。
            if showGrid {
                let colPx = 0.04 * pxPerSec
                let rowPx = 0.1 * pxPerMV
                guard colPx.isFinite, rowPx.isFinite, colPx > 0, rowPx > 0 else { return }
                let drawMinor = colPx >= 4 && rowPx >= 4
                var minor = Path(), major = Path()
                let firstCol = Int(floor(start / 0.04))
                let lastCol = Int(ceil((start + vis) / 0.04))
                if lastCol - firstCol < 5000 {
                    for c in firstCol...lastCol {
                        let px = CGFloat((Double(c) * 0.04 - start) * pxPerSec)
                        guard px >= -1, px <= size.width + 1 else { continue }
                        let isMajor = c % 5 == 0
                        guard isMajor || drawMinor else { continue }
                        var p = Path()
                        p.move(to: CGPoint(x: px, y: waveTop))
                        p.addLine(to: CGPoint(x: px, y: waveTop + waveH))
                        if isMajor { major.addPath(p) } else { minor.addPath(p) }
                    }
                }
                let rowsUp = Int(ceil((midY - waveTop) / rowPx))
                let rowsDown = Int(ceil((waveTop + waveH - midY) / rowPx))
                let rowBound = max(rowsUp, rowsDown)
                if rowBound < 500 {
                    for r in -rowBound...rowBound {
                        let py = midY - CGFloat(r) * rowPx
                        guard py >= waveTop - 1, py <= waveTop + waveH + 1 else { continue }
                        let isMajor = r % 5 == 0
                        guard isMajor || drawMinor else { continue }
                        var p = Path()
                        p.move(to: CGPoint(x: 0, y: py))
                        p.addLine(to: CGPoint(x: size.width, y: py))
                        if isMajor { major.addPath(p) } else { minor.addPath(p) }
                    }
                }
                ctx.stroke(minor, with: .color(T.ecgRed.opacity(0.09)), lineWidth: 0.5)
                ctx.stroke(major, with: .color(T.ecgRed.opacity(0.20)), lineWidth: 0.8)
            }

            // 顶部时间轴：刻度随视口移动，标签太密时自动跳秒
            let labelStep = max(1, Int(ceil(44.0 / max(1, pxPerSec))))
            var t = ceil(start / Double(labelStep)) * Double(labelStep)
            var tickCount = 0
            while t <= start + vis && tickCount < 100 {
                let px = CGFloat((t - start) * pxPerSec)
                var tick = Path()
                tick.move(to: CGPoint(x: px, y: 2))
                tick.addLine(to: CGPoint(x: px, y: axisH - 2))
                ctx.stroke(tick, with: .color(T.ink3), lineWidth: 1)
                ctx.draw(Text("\(Int(t))秒").font(.system(size: 10, weight: .medium))
                            .foregroundColor(T.ink2),
                         at: CGPoint(x: px + 3, y: axisH / 2), anchor: .leading)
                t += Double(labelStep)
                tickCount += 1
            }

            // 视口内的 R 峰
            var inView: [(k: Int, sample: Int)] = []
            for (k, pk) in data.peaks.enumerated()
            where pk >= startSample && pk < startSample + count {
                inView.append((k, pk))
            }

            let markerMidY = axisH + markerH / 2

            if showMarkers {
                // 相邻 R 之间：虚线 + 两端箭头，上方 RR 毫秒、下方瞬时心率
                for i in inView.indices.dropFirst() {
                    let a = inView[i - 1], b = inView[i]
                    let xa = CGFloat(Double(a.sample - startSample) / data.fs * pxPerSec)
                    let xb = CGFloat(Double(b.sample - startSample) / data.fs * pxPerSec)
                    let l = xa + 12, r = xb - 12
                    guard r - l > 8 else { continue }
                    var dash = Path()
                    dash.move(to: CGPoint(x: l, y: markerMidY))
                    dash.addLine(to: CGPoint(x: r, y: markerMidY))
                    ctx.stroke(dash, with: .color(T.ink3),
                               style: StrokeStyle(lineWidth: 0.8, dash: [3, 3]))
                    var heads = Path()
                    heads.move(to: CGPoint(x: l + 4, y: markerMidY - 3))
                    heads.addLine(to: CGPoint(x: l, y: markerMidY))
                    heads.addLine(to: CGPoint(x: l + 4, y: markerMidY + 3))
                    heads.move(to: CGPoint(x: r - 4, y: markerMidY - 3))
                    heads.addLine(to: CGPoint(x: r, y: markerMidY))
                    heads.addLine(to: CGPoint(x: r - 4, y: markerMidY + 3))
                    ctx.stroke(heads, with: .color(T.ink3), lineWidth: 0.8)

                    let rrSec = Double(b.sample - a.sample) / data.fs
                    guard xb - xa > 64, rrSec > 0.2, rrSec.isFinite else { continue }
                    let bpm = Int((60 / rrSec).rounded())
                    let kind = b.k < data.kinds.count
                        ? (ECGBeatKind(rawValue: data.kinds[b.k]) ?? .normal) : .normal
                    let rrMs = Int((rrSec * 1000).rounded())
                    let rrText = Self.msFmt.string(from: NSNumber(value: rrMs)) ?? "\(rrMs)"
                    let midX = (xa + xb) / 2
                    ctx.draw(Text("\(rrText) ms").font(.system(size: 9, weight: .medium))
                                .foregroundColor(T.ink2),
                             at: CGPoint(x: midX, y: markerMidY - 11))
                    ctx.draw(Text("\(bpm) bpm").font(.system(size: 9, weight: .medium))
                                .foregroundColor(kind.color),
                             at: CGPoint(x: midX, y: markerMidY + 12))
                }

                // R / A / V 圆形标注，沿用 HeartLab 原版配色
                for (k, pk) in inView {
                    let px = CGFloat(Double(pk - startSample) / data.fs * pxPerSec)
                    let kind = k < data.kinds.count
                        ? (ECGBeatKind(rawValue: data.kinds[k]) ?? .normal) : .normal
                    let circleR: CGFloat = 8
                    let circle = Path(ellipseIn: CGRect(x: px - circleR,
                                                        y: markerMidY - circleR,
                                                        width: circleR * 2,
                                                        height: circleR * 2))
                    ctx.fill(circle, with: .color(.white))
                    ctx.stroke(circle, with: .color(kind.color),
                               lineWidth: kind == .normal ? 1.2 : 1.8)
                    ctx.draw(Text(kind.label).font(.system(size: 9, weight: .bold))
                                .foregroundColor(kind.color),
                             at: CGPoint(x: px, y: markerMidY))
                }
            }

            // 早搏间期竖向色带（画在波形下面）
            var prevX: CGFloat? = nil
            for (k, pk) in inView {
                let px = CGFloat(Double(pk - startSample) / data.fs * pxPerSec)
                let kind = k < data.kinds.count
                    ? (ECGBeatKind(rawValue: data.kinds[k]) ?? .normal) : .normal
                if kind != .normal, let from = prevX {
                    var band = Path()
                    band.addRect(CGRect(x: min(from, px), y: waveTop,
                                        width: max(2, abs(px - from)), height: waveH))
                    ctx.fill(band, with: .color(kind.color.opacity(0.08)))
                }
                prevX = px
            }

            // 主波形：真实信号逐点绘制
            var wave = Path()
            for i in 0..<count {
                let v = Double(data.volts[startSample + i])
                let px = CGFloat(Double(i) / data.fs * pxPerSec)
                let py = midY - CGFloat(v) * pxPerMV
                if i == 0 { wave.move(to: CGPoint(x: px, y: py)) }
                else { wave.addLine(to: CGPoint(x: px, y: py)) }
            }
            ctx.stroke(wave, with: .color(T.ecgRed),
                       style: StrokeStyle(lineWidth: 1.5, lineCap: .round, lineJoin: .round))

            // 左侧 1mV 定标括号
            let bx: CGFloat = 12
            let bTop = midY - pxPerMV / 2
            let bBot = midY + pxPerMV / 2
            var br = Path()
            br.move(to: CGPoint(x: bx + 6, y: bTop))
            br.addLine(to: CGPoint(x: bx, y: bTop))
            br.addLine(to: CGPoint(x: bx, y: bBot))
            br.addLine(to: CGPoint(x: bx + 6, y: bBot))
            ctx.stroke(br, with: .color(T.ink3), lineWidth: 1)
            ctx.draw(Text("1mV").font(.system(size: 8)).foregroundColor(T.ink2),
                     at: CGPoint(x: bx + 20, y: (bTop + bBot) / 2))

            // 底部 1 秒比例尺
            let sbX: CGFloat = 12
            let sbY = size.height - 10
            var sb = Path()
            sb.move(to: CGPoint(x: sbX, y: sbY - 5))
            sb.addLine(to: CGPoint(x: sbX, y: sbY))
            sb.addLine(to: CGPoint(x: sbX + pxPerSec, y: sbY))
            sb.addLine(to: CGPoint(x: sbX + pxPerSec, y: sbY - 5))
            ctx.stroke(sb, with: .color(T.ink3), lineWidth: 1)
            ctx.draw(Text("1秒").font(.system(size: 9)).foregroundColor(T.ink2),
                     at: CGPoint(x: sbX + pxPerSec / 2, y: sbY + 7))
        }
    }
}

/// 小地图：全览波形 + 可拖动视口框，快速定位到 30 秒中的任意位置。
struct ECGMiniMapView: View {
    let data: ECGSignalData
    let centerSec: Double
    let visibleSec: Double
    let onSeek: (Double) -> Void

    var body: some View {
        GeometryReader { geo in
            let total = data.totalSeconds
            let pxPerSec = geo.size.width / max(0.001, total)
            let vx = (centerSec - visibleSec / 2) * pxPerSec
            let vw = visibleSec * pxPerSec

            ZStack(alignment: .topLeading) {
                Canvas { ctx, size in
                    let n = data.volts.count
                    guard n > 1, size.width > 1, size.height > 1 else { return }
                    let midY = size.height / 2
                    let pxPerMV = size.height / 3.2

                    // 早搏着色带
                    for (k, pk) in data.peaks.enumerated() {
                        guard k < data.kinds.count else { break }
                        let raw = data.kinds[k]
                        guard raw != 0, let kind = ECGBeatKind(rawValue: raw) else { continue }
                        let x = CGFloat(Double(pk) / Double(n - 1) * size.width)
                        let w = CGFloat(max(3, 0.15 * pxPerSec))
                        var band = Path()
                        band.addRect(CGRect(x: x - w / 2, y: 0, width: w, height: size.height))
                        ctx.fill(band, with: .color(kind.color.opacity(0.18)))
                    }

                    // 全览波形（抽点绘制）
                    var wave = Path()
                    let step = max(1, n / max(1, Int(size.width * 2)))
                    var i = 0
                    var first = true
                    while i < n {
                        let x = CGFloat(Double(i) / Double(n - 1) * size.width)
                        let y = midY - CGFloat(data.volts[i]) * pxPerMV
                        if first { wave.move(to: CGPoint(x: x, y: y)); first = false }
                        else { wave.addLine(to: CGPoint(x: x, y: y)) }
                        i += step
                    }
                    ctx.stroke(wave, with: .color(T.ecgRed.opacity(0.85)), lineWidth: 0.8)
                }

                // 视口框：圆角红框 + 浅红填充，位置钳制在小地图内
                let boxW = max(12, min(geo.size.width, vw.isFinite ? vw : 12))
                let boxX = max(0, min(geo.size.width - boxW, vx.isFinite ? vx : 0))
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .fill(T.ecgRed.opacity(0.07))
                    .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(T.ecgRed, lineWidth: 2))
                    .frame(width: boxW, height: geo.size.height)
                    .offset(x: boxX)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        onSeek(Double(v.location.x) / max(0.001, pxPerSec))
                    }
            )
        }
    }
}
