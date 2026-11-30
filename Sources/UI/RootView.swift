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
        .accentColor(AccentPalette.color(store.current?.accentIndex ?? 0))
    }
}

/// 液态玻璃背景：竖向渐变 + 可选自定义图片
struct AppBackground: View {
    var scheme: ColorScheme
    var image: UIImage?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: scheme == .dark
                    ? [Color(hex: 0x07080B), Color(hex: 0x141821), Color(hex: 0x08090D)]
                    : [Color(hex: 0xFAF8F4), Color(hex: 0xE6E2DA)],
                startPoint: .top, endPoint: .bottom)
            if let img = image {
                PhotoBackgroundView(image: img, scheme: scheme)
            }
        }
        .ignoresSafeArea()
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
                .opacity(scheme == .dark ? 0.5 : 0.36)
        }
        .ignoresSafeArea()
    }
}
