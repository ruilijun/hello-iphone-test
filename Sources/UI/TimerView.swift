import SwiftUI
import UIKit

private enum TimerConfirm: String, Identifiable {
    case stop
    case restart
    var id: String { rawValue }
}

struct TimerView: View {
    @EnvironmentObject var store: StreakStore
    @Environment(\.colorScheme) var scheme

    @State private var pending: TimerConfirm? = nil

    private var accent: Color { AccentPalette.color(store.settings.accentIndex) }

    var body: some View {
        ZStack {
            AppBackground(scheme: scheme,
                          image: store.loadImage(store.settings.backgroundName))
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    ringPanel
                    actionArea
                    summaryRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 34)
            }
        }
        .alert(item: $pending) { action in
            if action == .stop {
                return Alert(title: Text("结束本次计时？"),
                             message: Text(stopMessage),
                             primaryButton: .destructive(Text("结束并记录")) { store.stop() },
                             secondaryButton: .cancel(Text("继续坚持")))
            }
            return Alert(title: Text("重新开始？"),
                         message: Text(restartMessage),
                         primaryButton: .destructive(Text("记录并重开")) { store.restart() },
                         secondaryButton: .cancel(Text("继续坚持")))
        }
    }

    private var ringPanel: some View {
        VStack(spacing: 12) {
            ringBlock
            nextRankLine
        }
        .padding(.vertical, 22)
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity)
        .background(GlassPanel(scheme: scheme, radius: 36))
    }

    private var stopMessage: String {
        return "这次坚持 " + daysText(store.elapsed) + "，结束后会记进历史。"
    }

    private var restartMessage: String {
        return "这次坚持 " + daysText(store.elapsed) + " 会先记进历史，然后从 0 重新开始。"
    }

    // MARK: - 顶部

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(store.settings.title)
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Theme.text(scheme))
                HStack(spacing: 6) {
                    Image(systemName: "chevron.up.seal.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(accent)
                    Text(rankTitle)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.sub(scheme))
                }
            }
            Spacer(minLength: 0)
            avatar
        }
        .padding(.top, 4)
    }

    private var rankTitle: String {
        let state = store.rankState()
        if let next = state.next {
            return state.current.name + " · 下一级 " + next.name
        }
        return state.current.name + " · 已到顶"
    }

    @ViewBuilder
    private var avatar: some View {
        if let img = store.loadImage(store.settings.avatarName) {
            Image(uiImage: img)
                .resizable()
                .scaledToFill()
                .frame(width: 46, height: 46)
                .clipShape(Circle())
                .overlay(Circle().stroke(accent.opacity(0.5), lineWidth: 1.5))
        } else {
            ZStack {
                Circle().fill(accent.opacity(0.14))
                Image(systemName: "timer")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(accent)
            }
            .frame(width: 46, height: 46)
        }
    }

    // MARK: - 圆环

    private var ringBlock: some View {
        let state = store.rankState()
        return ZStack {
            Circle()
                .stroke(Theme.track(scheme), lineWidth: 18)
            Circle()
                .trim(from: 0, to: store.isRunning ? max(0.004, state.progress) : 0)
                .stroke(accent, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.45), value: state.progress)

            VStack(spacing: 2) {
                if store.dayCount >= 1 {
                    Text(String(store.dayCount))
                        .font(.system(size: 76, weight: .bold, design: .rounded))
                        .foregroundStyle(Theme.text(scheme))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                    Text("天")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Theme.sub(scheme))
                } else {
                    Text(clockText(store.elapsed))
                        .font(.system(size: 34, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Theme.text(scheme))
                    Text(store.isRunning ? "不足 1 天" : "还没开始")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.faint(scheme))
                }
                timeRow
                    .padding(.top, store.dayCount >= 1 ? 10 : 8)
            }
            .padding(.horizontal, 30)
        }
        .frame(width: 286, height: 286)
        .padding(.vertical, 6)
    }

    private var timeRow: some View {
        HStack(spacing: 0) {
            miniTime(String(format: "%02d", store.hourCount), "时")
            divider
            miniTime(String(format: "%02d", store.minuteCount), "分")
            divider
            miniTime(String(format: "%02d", store.secondCount), "秒")
        }
    }

    private func miniTime(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .monospaced))
                .foregroundStyle(Theme.text(scheme))
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(Theme.faint(scheme))
        }
        .frame(width: 54)
    }

    private var divider: some View {
        Rectangle()
            .fill(Theme.line(scheme))
            .frame(width: 1, height: 22)
    }

    // MARK: - 下一级

    private var nextRankLine: some View {
        let state = store.rankState()
        return VStack(spacing: 6) {
            if let next = state.next {
                Text(remainText(next))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.sub(scheme))
            } else {
                Text("已经站上最高等级")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(accent)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func remainText(_ next: Rank) -> String {
        let d = store.elapsed / 86400
        let left = max(0, Double(next.day) - d)
        let days = Int(ceil(left))
        if days <= 0 {
            return "马上晋升 " + next.name
        }
        return "再坚持 " + String(days) + " 天升到 " + next.name
    }

    // MARK: - 按钮

    private var actionArea: some View {
        VStack(spacing: 10) {
            if store.isRunning {
                Button(action: { pending = .stop }) {
                    HStack(spacing: 8) {
                        Image(systemName: "stop.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("结束并记录")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(GlassButtonBackground(color: accent, radius: 18))
                }
                .buttonStyle(.plain)

                Button(action: { pending = .restart }) {
                    Text("重新开始")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.sub(scheme))
                        .padding(.vertical, 6)
                }
                .buttonStyle(.plain)
            } else {
                Button(action: { store.start() }) {
                    HStack(spacing: 8) {
                        Image(systemName: "play.fill")
                            .font(.system(size: 14, weight: .bold))
                        Text("开始计时")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundStyle(scheme == .dark ? Color.black : Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(GlassButtonBackground(color: accent, radius: 18))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
    }

    // MARK: - 汇总

    private var summaryRow: some View {
        HStack(spacing: 0) {
            StatCell(label: "最长纪录", value: daysShort(store.bestSeconds))
            dividerTall
            StatCell(label: "累计", value: daysShort(store.totalSeconds))
            dividerTall
            StatCell(label: "完成次数", value: String(store.records.count) + " 次")
        }
        .padding(.vertical, 14)
        .cardSurface(scheme)
        .padding(.top, 4)
    }

    private var dividerTall: some View {
        Rectangle()
            .fill(Theme.line(scheme))
            .frame(width: 1, height: 30)
    }

    private func daysShort(_ seconds: Double) -> String {
        if seconds < 86400 {
            let h = Int(seconds / 3600)
            if h > 0 { return String(h) + " 时" }
            return String(Int(seconds / 60)) + " 分"
        }
        return String(Int(seconds / 86400)) + " 天"
    }
}
