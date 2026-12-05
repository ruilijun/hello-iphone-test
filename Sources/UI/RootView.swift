import SwiftUI

struct RootView: View {
    @EnvironmentObject var store: StreakStore
    @State private var tab: Int = 0

    var body: some View {
        TabView(selection: $tab) {
            TimerView(goRank: { tab = 1 })
                .tabItem { Label("计时", systemImage: "timer") }
                .tag(0)

            RankView()
                .tabItem { Label("等级", systemImage: "rosette") }
                .tag(1)

            SettingsView()
                .tabItem { Label("设置", systemImage: "slider.horizontal.3") }
                .tag(2)
        }
        .tint(AccentPalette.color(0))
        // 只有鲜艳的白天主题：不跟随系统深色
        .preferredColorScheme(.light)
    }
}

/// 液态玻璃背景：竖向渐变 + 可选自定义图片
struct AppBackground: View {
    var scheme: ColorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: 0xFFF3E3), Color(hex: 0xFFE9F2), Color(hex: 0xE7F1FF)],
                startPoint: .topLeading, endPoint: .bottomTrailing)
        }
        .ignoresSafeArea()
    }
}
