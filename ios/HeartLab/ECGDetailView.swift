import SwiftUI

struct ECGDetailView: View {
    let record: ECGRecord
    @Environment(\.presentationMode) var presentationMode
    @State private var segment = 0
    @State private var showQTC = false
    @State private var showExport = false
    @State private var prediction: BeatPrediction = BeatPrediction(normal: 1, pac: 0, pvc: 0, other: 0)

    // 波形浏览状态：三档缩放 + 视口中心（秒），参考 ecg-analyzer 的交互方式
    @State private var signalData: ECGSignalData?
    @State private var zoomIdx = 1
    @State private var centerSec: Double = 0
    @State private var showMarkers = true
    @State private var showMinimap = true
    @State private var waveWidth: CGFloat = 390
    @State private var dragStartCenter: Double?
    private let levelLabels = ["0.5x", "1x", "2x"]
    private let levelSeconds: [Double] = [12, 6, 3]

    private var visibleSeconds: Double {
        min(levelSeconds[zoomIdx], signalData?.totalSeconds ?? 30)
    }

    private func setCenter(_ c: Double) {
        guard let d = signalData else { return }
        let half = visibleSeconds / 2
        centerSec = min(max(half, c), max(half, d.totalSeconds - half))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                VStack(spacing: 0) {
                    HStack(spacing: 8) {
                        StatusChip(text: "可能的房性早搏", color: prediction.hasPAC ? T.magenta : T.ink3, system: "A")
                        StatusChip(text: "可能的室性早搏", color: prediction.hasPVC ? T.teal : T.ink3, system: "V")
                        Spacer()
                        Button(action: { showExport = true }) {
                            Label("PDF", systemImage: "doc.text.fill").font(.system(size: 12, weight: .semibold))
                                .foregroundColor(T.blue).padding(.horizontal, 10).padding(.vertical, 6)
                                .background(T.blueSoft).clipShape(Capsule())
                        }
                    }.padding([.horizontal, .top], 12)

                    Text("R   \(record.duration) 秒心电图").font(.system(size: 10)).foregroundColor(T.ink3)
                        .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 12).padding(.top, 4)

                    if let data = signalData {
                        ECGInteractiveWave(data: data,
                                            visibleSeconds: visibleSeconds,
                                            centerSec: centerSec,
                                            showMarkers: showMarkers)
                            .frame(height: 220)
                            .padding(.horizontal, 8)
                            .background(
                                GeometryReader { geo in
                                    Color.clear
                                        .onAppear { waveWidth = max(1, geo.size.width) }
                                        .onChange(of: geo.size.width) { _, w in waveWidth = max(1, w) }
                                }
                            )
                            .contentShape(Rectangle())
                            .simultaneousGesture(
                                DragGesture(minimumDistance: 8)
                                    .onChanged { v in
                                        // translation 是相对起点的累计位移，必须基于起点中心计算
                                        let start = dragStartCenter ?? centerSec
                                        if dragStartCenter == nil { dragStartCenter = start }
                                        setCenter(start - Double(v.translation.width) / Double(waveWidth) * visibleSeconds)
                                    }
                                    .onEnded { _ in dragStartCenter = nil }
                            )
                            .accessibilityElement()
                            .accessibilityLabel("心电波形")
                            .accessibilityValue(String(format: "显示 %.1f 到 %.1f 秒",
                                                       max(0, centerSec - visibleSeconds / 2),
                                                       min(data.totalSeconds, centerSec + visibleSeconds / 2)))
                            .accessibilityHint("左右拖动平移波形")

                        if showMinimap {
                            ECGMiniMapView(data: data, centerSec: centerSec,
                                           visibleSec: visibleSeconds, onSeek: { newCenter in
                                setCenter(newCenter)
                            })
                            .frame(height: 40)
                            .padding(.horizontal, 12)
                            .accessibilityElement()
                            .accessibilityLabel("波形导航")
                            .accessibilityValue(String(format: "当前位置 %.0f 秒，共 %.0f 秒", centerSec, data.totalSeconds))
                            .accessibilityHint("拖动定位到不同时间")
                        }

                        HStack(spacing: 16) {
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) { showMinimap.toggle() }
                            } label: {
                                Image(systemName: "square.on.square")
                                    .foregroundColor(showMinimap ? T.blue : T.ink2)
                            }
                            Button {
                                withAnimation(.easeInOut(duration: 0.15)) { showMarkers.toggle() }
                            } label: {
                                Image(systemName: showMarkers ? "eye.fill" : "eye.slash.fill")
                                    .foregroundColor(T.ink2)
                            }
                            Button { setCenter(visibleSeconds / 2) } label: {
                                Image(systemName: "chevron.up.chevron.down").foregroundColor(T.ink2)
                            }
                            Button {
                                withAnimation(.easeInOut(duration: 0.2)) {
                                    zoomIdx = (zoomIdx + 1) % levelSeconds.count
                                    setCenter(centerSec)
                                }
                            } label: {
                                Text(levelLabels[zoomIdx])
                                    .font(.system(size: 11, weight: .semibold)).foregroundColor(T.blue)
                            }
                            Spacer()
                        }
                        .buttonStyle(.plain)
                        .font(.system(size: 14))
                        .padding(.horizontal, 14).padding(.vertical, 10)
                    } else {
                        ECGWave(seed: Int(record.id) ?? 1, showGrid: true, showLabels: true,
                                beats: 7, highlightPVC: record.pvc > 0)
                            .frame(height: 182).padding(.horizontal, 8)
                    }
                }.cardStyle(0)

                Picker("", selection: $segment) {
                    Text("详情").tag(0); Text("HRV").tag(1); Text("症状").tag(2)
                }.pickerStyle(.segmented).padding(.horizontal, 2)

                if segment == 0 { detailSection }
                else if segment == 1 { hrvSection }
                else { symptomSection }
            }
            .padding(.horizontal, 16).padding(.top, 4).padding(.bottom, 24)
        }
        .background(T.bg)
        .onAppear {
            prediction = BeatClassifierService.shared.classify(record: record)
            if signalData == nil {
                signalData = ECGKitFeatureExtractor.displaySignal(for: record)
            }
        }
        .navigationTitle("心电图详情")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { presentationMode.wrappedValue.dismiss() }) {
                    HStack(spacing: 2) { Image(systemName: "chevron.left"); Text("返回") }.foregroundColor(T.blue)
                }
            }
        }
        .sheet(isPresented: $showQTC) { QTCSheet(record: record) }
        .actionSheet(isPresented: $showExport) {
            ActionSheet(title: Text("导出"), message: Text("选择导出格式"), buttons: [
                .default(Text("导出 PDF 报告")) {},
                .default(Text("导出视频")) {},
                .default(Text("导出数据 (CSV)")) {},
                .cancel()
            ])
        }
    }

    /// 由原版 CoreML 模型 BeatClassifier 推理得到的四类概率。
    private var modelAnalysisCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: "cpu").foregroundColor(T.blue).font(.system(size: 15, weight: .semibold))
                Text("智能分类").font(.system(size: 14, weight: .bold)).foregroundColor(T.ink)
                Spacer()
                Text(BeatClassifierService.shared.isModelAvailable ? "CoreML 模型" : "启发式")
                    .font(.system(size: 10)).foregroundColor(T.ink3)
                    .padding(.horizontal, 8).padding(.vertical, 3).background(T.bg).clipShape(Capsule())
            }
            HStack(spacing: 6) {
                Image(systemName: "checkmark.seal.fill").foregroundColor(T.green).font(.system(size: 13))
                Text("分类结果：\(prediction.dominantLabel)")
                    .font(.system(size: 13, weight: .semibold)).foregroundColor(T.ink)
                Spacer()
                Text(String(format: "%.1f%%", prediction.dominantValue * 100))
                    .font(.system(size: 15, weight: .bold, design: .rounded)).foregroundColor(T.green)
            }
            VStack(spacing: 7) {
                ForEach(prediction.probabilities, id: \.label) { item in
                    HStack(spacing: 8) {
                        Text(item.label).font(.system(size: 11)).foregroundColor(T.ink2).frame(width: 52, alignment: .leading)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule().fill(T.bg)
                                Capsule().fill(barColor(for: item.label))
                                    .frame(width: max(2, geo.size.width * CGFloat(min(1, item.value))))
                            }
                        }.frame(height: 6)
                        Text(String(format: "%.0f%%", item.value * 100))
                            .font(.system(size: 11, weight: .medium)).foregroundColor(T.ink2).frame(width: 34, alignment: .trailing)
                    }
                }
            }
            Text("基于 512 Hz 单心搏波形与 RR 间期特征，由原版 BeatClassifier 模型推理。仅供参考，不构成医疗诊断。")
                .font(.system(size: 10)).foregroundColor(T.ink3).lineSpacing(3)
        }.cardStyle(14)
    }

    private func barColor(for label: String) -> Color {
        switch label {
        case "正常": return T.green
        case "房性早搏": return T.magenta
        case "室性早搏": return T.teal
        default: return T.amber
        }
    }

    private var detailSection: some View {
        VStack(spacing: 12) {
            modelAnalysisCard
            FindingCard(icon: "checkmark.circle.fill", iconColor: T.green, title: "窦性心律 (SR)", text: record.note,
                        metrics: [("\(record.heartRate)", "BPM 平均心率", T.blue), ("\(record.minHR)–\(record.maxHR)", "心率范围", T.teal)])
            FindingCard(icon: "waveform.path.ecg", iconColor: T.blue, title: "心率变异性 (HRV)", text: "正常 HRV (\(record.hrv) ms) - 在典型范围内",
                        metrics: [("\(record.hrv) ms", "rMSSD", T.blue), ("\(record.sdnn) ms", "SDNN", T.purple)])
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "heart.fill").foregroundColor(T.green).font(.system(size: 13))
                    Text("信号质量：\(record.signalQuality)%").font(.system(size: 13, weight: .semibold)).foregroundColor(T.ink)
                }
                HStack(spacing: 10) {
                    CountTile(title: "房性早搏 (PAC)", value: record.pac, color: T.magenta)
                    CountTile(title: "室性早搏 (PVC)", value: record.pvc, color: T.teal)
                    CountTile(title: "总负荷", value: Int(Double(record.pac + record.pvc) / 36.0 * 100), color: T.amber, suffix: "%")
                }
                Button(action: { showQTC = true }) {
                    HStack {
                        Image(systemName: "clock.arrow.circlepath").foregroundColor(T.blue)
                        VStack(alignment: .leading, spacing: 1) {
                            Text("QTc 间期分析").font(.system(size: 13, weight: .semibold)).foregroundColor(T.ink)
                            Text("\(record.qt) ms · 5 种校正公式").font(.system(size: 11)).foregroundColor(T.ink2)
                        }
                        Spacer(); Image(systemName: "chevron.right").foregroundColor(T.ink3).font(.system(size: 12))
                    }.padding(12).background(T.blueSoft).clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }.buttonStyle(.plain)
            }.cardStyle(14)
        }
    }

    private var hrvSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("HRV 分析").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
            HStack(spacing: 10) {
                InfoPill(title: "rMSSD", value: "\(record.rmssd) ms", color: T.blue)
                InfoPill(title: "SDNN", value: "\(record.sdnn) ms", color: T.purple)
            }
            HStack(spacing: 10) {
                InfoPill(title: "pNN50", value: "\(record.pnn50)%", color: T.teal)
                InfoPill(title: "平均 HRV", value: "\(record.hrv) ms", color: T.green)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("HRV 说明").font(.system(size: 14, weight: .semibold)).foregroundColor(T.ink)
                Text("心率变异性 (rMSSD) 表示心脏的适应能力。短时记录首选 rMSSD，24 小时监测首选 SDNN。\n\n• < 20 ms：低\n• 20–50 ms：偏低正常\n• 50–100 ms：良好\n• > 100 ms：优秀")
                    .font(.system(size: 12)).foregroundColor(T.ink2).lineSpacing(4)
            }.cardStyle(14)
        }
    }

    private var symptomSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("记录症状").font(.system(size: 16, weight: .bold)).foregroundColor(T.ink)
            Text("选择您在本次心电图记录期间或之前经历的症状，将包含在 PDF 报告中。").font(.system(size: 12)).foregroundColor(T.ink2)
            ForEach(["无症状", "心悸", "呼吸困难", "头晕", "胸痛", "焦虑/压力"], id: \.self) { s in
                HStack {
                    Image(systemName: "circle").foregroundColor(T.ink3).font(.system(size: 14))
                    Text(s).font(.system(size: 13)).foregroundColor(T.ink)
                    Spacer()
                }.padding(.vertical, 6)
            }
            Text("写下备注，更好地描述症状、背景或其他相关信息…").font(.system(size: 12)).foregroundColor(T.ink3)
                .frame(maxWidth: .infinity, alignment: .leading).padding(12).background(T.bg)
                .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }.cardStyle(14)
    }
}

private struct FindingCard: View {
    let icon: String, iconColor: Color, title: String, text: String
    let metrics: [(String, String, Color)]
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: icon).foregroundColor(iconColor).font(.system(size: 16, weight: .semibold))
                Text(title).font(.system(size: 14, weight: .bold)).foregroundColor(T.ink)
            }
            Text(text).font(.system(size: 12)).foregroundColor(T.ink2).fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                ForEach(metrics.indices, id: \.self) { i in
                    InfoPill(title: metrics[i].1, value: metrics[i].0, color: metrics[i].2)
                }
            }
        }.cardStyle(14)
    }
}

private struct CountTile: View {
    let title: String, value: Int, color: Color, suffix: String
    init(title: String, value: Int, color: Color, suffix: String = "") {
        self.title = title; self.value = value; self.color = color; self.suffix = suffix
    }
    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)\(suffix)").font(.system(size: 18, weight: .bold, design: .rounded)).foregroundColor(color)
            Text(title).font(.system(size: 10)).foregroundColor(T.ink2).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(.vertical, 10)
            .background(color.opacity(0.08)).clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct QTCSheet: View {
    let record: ECGRecord
    @Environment(\.presentationMode) var presentationMode
    private let formulas = [
        ("Bazett", "391 ms", "QT / √RR — 临床标准"),
        ("Fridericia", "381 ms", "QT / ∛RR — 高心率更准确"),
        ("Hodges", "380 ms", "QT + 1.75(HR−60)"),
        ("Framingham", "384 ms", "QT + 0.154(1−RR)"),
        ("Rautaharju", "383 ms", "性别年龄校正")
    ]
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 14) {
                    VStack(spacing: 6) {
                        Text("带波形标注的代表性心搏").font(.system(size: 13)).foregroundColor(T.ink2)
                        ECGWave(seed: 7, showGrid: true, showLabels: false, beats: 1, highlightPVC: false).frame(height: 160)
                        HStack(spacing: 18) {
                            Text("P").font(.system(size: 11, weight: .semibold)).foregroundColor(T.amber)
                            Text("QRS").font(.system(size: 11, weight: .semibold)).foregroundColor(T.green)
                            Text("T").font(.system(size: 11, weight: .semibold)).foregroundColor(T.red)
                        }
                    }.cardStyle(12)
                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                        InfoPill(title: "P", value: "56 ms", color: T.amber)
                        InfoPill(title: "PR", value: "132 ms", color: T.blue)
                        InfoPill(title: "QT", value: "\(record.qt) ms", color: T.purple)
                        InfoPill(title: "QRS", value: "68 ms", color: T.green)
                        InfoPill(title: "QRSA", value: "1.15 mV", color: T.teal)
                        InfoPill(title: "QTc", value: "\(record.qtc) ms", color: T.blue)
                    }
                    VStack(alignment: .leading, spacing: 8) {
                        Text("QTc 使用的公式：Fridericia").font(.system(size: 14, weight: .bold)).foregroundColor(T.ink)
                        ForEach(formulas.indices, id: \.self) { i in
                            HStack {
                                Text(formulas[i].0).font(.system(size: 12, weight: .medium)).foregroundColor(T.ink)
                                Spacer()
                                Text(formulas[i].1).font(.system(size: 12, weight: .bold)).foregroundColor(i == 1 ? T.green : T.ink2)
                                    .padding(.horizontal, 10).padding(.vertical, 4).background(i == 1 ? T.greenSoft : T.bg).clipShape(Capsule())
                            }
                            Text(formulas[i].2).font(.system(size: 10)).foregroundColor(T.ink3)
                        }
                        Text("Fridericia: QTc = QT / ∛RR").font(.system(size: 11)).foregroundColor(T.ink2)
                            .frame(maxWidth: .infinity).padding(.top, 6)
                    }.cardStyle(14)
                }.padding(16)
            }.background(T.bg)
            .navigationTitle("QTc 分析").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { presentationMode.wrappedValue.dismiss() }.foregroundColor(T.blue)
                }
            }
        }
    }
}
