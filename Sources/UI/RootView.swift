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
                .tabItem { Label("等级", systemImage: "chevron.up.seal") }
                .tag(1)

            SettingsView()
                .tabItem { Label("设置", systemImage: "slider.horizontal.3") }
                .tag(2)
        }
        .tint(AccentPalette.color(0))
    }
}

/// 液态玻璃背景：竖向渐变 + 可选自定义图片
struct AppBackground: View {
    var scheme: ColorScheme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Color(hex: 0x07080B), Color(hex: 0x141821), Color(hex: 0x08090D)]
                    : [Color(hex: 0xFAF8F4), Color(hex: 0xE6E2DA)],
                startPoint: .top, endPoint: .bottom)
        }
        .ignoresSafeArea()
    }
}
