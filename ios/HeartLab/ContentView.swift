import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0
    @State private var activeRecord: ECGRecord? = nil
    @State private var showAnalysis = false

    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationView {
                HomeView(selectedTab: $selectedTab, onOpenRecord: { activeRecord = $0 }, onOpenAnalysis: { showAnalysis = true })
                    .navigationTitle("HeartLab")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .principal) {
                            HStack(spacing: 4) {
                                Image(systemName: "heart.fill").foregroundColor(T.red).font(.system(size: 15))
                                Text("HeartLab").font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(T.ink)
                            }
                        }
                    }
            }.navigationViewStyle(.stack)
            .tabItem { Label("首页", systemImage: "house.fill") }.tag(0)

            NavigationView {
                ECGListView(onOpen: { activeRecord = $0 })
                    .navigationTitle("心电图")
                    .navigationBarTitleDisplayMode(.inline)
            }.navigationViewStyle(.stack)
            .tabItem { Label("心电图", systemImage: "waveform.path.ecg") }.tag(1)

            NavigationView {
                HealthView().navigationTitle("健康").navigationBarTitleDisplayMode(.inline)
            }.navigationViewStyle(.stack)
            .tabItem { Label("健康", systemImage: "heart.circle.fill") }.tag(2)

            NavigationView {
                TrendsView().navigationTitle("趋势").navigationBarTitleDisplayMode(.inline)
            }.navigationViewStyle(.stack)
            .tabItem { Label("趋势", systemImage: "chart.xyaxis.line") }.tag(3)
        }
        .accentColor(T.blue)
        .sheet(item: $activeRecord) { rec in
            NavigationView { ECGDetailView(record: rec) }.navigationViewStyle(.stack)
        }
        .sheet(isPresented: $showAnalysis) {
            NavigationView { AnalysisView() }.navigationViewStyle(.stack)
        }
    }
}
