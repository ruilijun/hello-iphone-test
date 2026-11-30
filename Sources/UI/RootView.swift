import SwiftUI
import UIKit

struct RootView: View {
    @EnvironmentObject var store: StreakStore

    var body: some View {
        TabView {
            TimerView()
                .tabItem { Label("计时", systemImage: "timer") }

            RecordsView()
                .tabItem { Label("记录", systemImage: "list.bullet.rectangle") }

            SettingsView()
                .tabItem { Label("设置", systemImage: "slider.horizontal.3") }
        }
        .accentColor(AccentPalette.color(store.settings.accentIndex))
    }
}

/// 自定义图片背景：模糊后压暗，保证文字可读
struct PhotoBackgroundView: View {
    var image: UIImage
    var scheme: ColorScheme

    var body: some View {
        GeometryReader { geo in
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
                .opacity(scheme == .dark ? 0.55 : 0.4)
        }
        .ignoresSafeArea()
    }
}
