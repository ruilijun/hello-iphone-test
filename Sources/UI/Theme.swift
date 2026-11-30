import SwiftUI

enum AccentPalette {
    static let colors: [Color] = [
        Color(hex: 0xE8C77E),
        Color(hex: 0x7FC8A9),
        Color(hex: 0x6FB3F2),
        Color(hex: 0xB79BE8),
        Color(hex: 0xE88B7A),
        Color(hex: 0xD9DBE0),
    ]

    static let names = ["金", "青", "蓝", "紫", "珊瑚", "银"]

    static func color(_ index: Int) -> Color {
        let safe = min(max(index, 0), colors.count - 1)
        return colors[safe]
    }
}

enum Theme {
    static func bg(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0x0C0E13) : Color(hex: 0xF4F1EB)
    }

    static func card(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0x16191F) : Color.white
    }

    static func raised(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0x1F232B) : Color(hex: 0xF2EDE5)
    }

    static func line(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0x262A33) : Color(hex: 0xE6E0D6)
    }

    static func text(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0xF2F3F5) : Color(hex: 0x1B1D22)
    }

    static func sub(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0x9AA1AC) : Color(hex: 0x6B7078)
    }

    static func faint(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0x646B77) : Color(hex: 0x9AA0A8)
    }

    static func track(_ s: ColorScheme) -> Color {
        return s == .dark ? Color(hex: 0x232833) : Color(hex: 0xE4DED3)
    }
}

extension Color {
    init(hex: UInt) {
        let r = Double((hex >> 16) & 0xFF) / 255
        let g = Double((hex >> 8) & 0xFF) / 255
        let b = Double(hex & 0xFF) / 255
        self.init(red: r, green: g, blue: b)
    }
}

extension View {
    func cardSurface(_ scheme: ColorScheme) -> some View {
        self
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(Theme.card(scheme)))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Theme.line(scheme), lineWidth: 1))
    }
}

struct CardBox<Content: View>: View {
    @Environment(\.colorScheme) var scheme
    var title: String
    var icon: String
    var tint: Color
    var content: Content

    init(title: String, icon: String, tint: Color, @ViewBuilder content: () -> Content) {
        self.title = title
        self.icon = icon
        self.tint = tint
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 7) {
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 18)
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(Theme.text(scheme))
                Spacer(minLength: 0)
            }
            content
        }
        .cardSurface(scheme)
    }
}

struct PageHeader: View {
    @Environment(\.colorScheme) var scheme
    var title: String
    var subtitle: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 26, weight: .bold))
                .foregroundStyle(Theme.text(scheme))
            Text(subtitle)
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct StatCell: View {
    @Environment(\.colorScheme) var scheme
    var label: String
    var value: String
    var tint: Color? = nil

    var body: some View {
        VStack(spacing: 3) {
            Text(value)
                .font(.system(size: 20, weight: .semibold, design: .monospaced))
                .foregroundStyle(tint ?? Theme.text(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.faint(scheme))
        }
        .frame(maxWidth: .infinity)
    }
}

struct Pill: View {
    var text: String
    var color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(Capsule().fill(color.opacity(0.15)))
    }
}

/// 天数 / 时长的统一说法
func daysText(_ seconds: Double) -> String {
    if seconds < 60 { return "不到 1 分钟" }
    let d = Int(seconds / 86400)
    let h = Int(seconds / 3600) % 24
    let m = Int(seconds / 60) % 60
    if d > 0 { return String(d) + " 天 " + String(h) + " 时" }
    if h > 0 { return String(h) + " 时 " + String(m) + " 分" }
    return String(m) + " 分"
}

func clockText(_ seconds: Double) -> String {
    let total = Int(max(0, seconds))
    let h = total / 3600
    let m = (total / 60) % 60
    let s = total % 60
    return String(format: "%02d:%02d:%02d", h, m, s)
}
