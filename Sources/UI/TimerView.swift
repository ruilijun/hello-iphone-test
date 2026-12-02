import SwiftUI
import UIKit

struct TimerView: View {
    @EnvironmentObject var store: StreakStore
    @Environment(\.colorScheme) var scheme

    @State private var showActions = false
    @State private var showAdd = false
    @State private var newName = ""

    private var accent: Color { AccentPalette.color(store.current?.accentIndex ?? 0) }

    var body: some View {
        ZStack {
            AppBackground(scheme: scheme)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 16) {
                    header
                    trackerStrip
                    ringPanel
                    actionArea
                    summaryRow
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 34)
            }
        }
        .confirmationDialog("计时操作", isPresented: $showActions, titleVisibility: .visible) {
            Button("结束并记录", role: .destructive) { store.stop() }
            Button("重新开始", role: .destructive) { store.restart() }
            Button("取消", role: .cancel) {}
        } message: {
            Text(stopMessage)
        }
        .alert("新建计时器", isPresented: $showAdd) {
            TextField("名称", text: $newName)
            Button("创建") {
                store.addTracker(title: newName)
                newName = ""
            }
            Button("取消", role: .cancel) {}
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

    // MARK: - 顶部

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(store.current?.title ?? "计时")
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
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    private var rankTitle: String {
        let state = store.rankState()
        if let next = state.next {
            return state.current.name + " · 下一级 " + next.name
        }
        return state.current.name + " · 已到顶"
    }

    // MARK: - 计时器切换条

    private var trackerStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(store.trackers) { t in
                    Button(action: { store.setCurrent(t) }) {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(isCurrent(t) ? Color.black.opacity(0.75) : accentOf(t))
                                .frame(width: 6, height: 6)
                            Text(t.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(isCurrent(t) ? Color.black : Theme.text(scheme))
                                .lineLimit(1)
                            Text(chipStatus(t))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(isCurrent(t) ? Color.black.opacity(0.7) : Theme.faint(scheme))
                        }
                        .padding(.horizontal, 13)
                        .frame(height: 34)
                        .background(
                            Group {
                                if isCurrent(t) {
                                    GlassButtonBackground(color: accentOf(t), radius: 16)
                                } else {
                                    GlassPanel(scheme: scheme, radius: 16)
                                }
                            }
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        Button(role: .destructive, action: { store.removeTracker(t) }) {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
                Button(action: { showAdd = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.sub(scheme))
                        .frame(width: 34, height: 34)
                        .background(GlassPanel(scheme: scheme, radius: 12))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 2)
        }
        .padding(8)
        .background(GlassPanel(scheme: scheme, radius: 18))
    }

    private func isCurrent(_ t: Tracker) -> Bool {
        return t.id == (store.current?.id ?? "")
    }

    private func accentOf(_ t: Tracker) -> Color {
        return AccentPalette.color(t.accentIndex)
    }

    /// 切换条上的状态：计满一天显示天数，已经开始但不足一天显示“已开始”，
    /// 从未开始才显示“未开始”。状态取决于 startDate 是否存在，而不是累计时长。
    private func chipStatus(_ t: Tracker) -> String {
        let d = Int(store.elapsed(t) / 86400)
        if d > 0 { return String(d) + " 天" }
        return t.startDate == nil ? "未开始" : "已开始"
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
                Button(action: { showActions = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 14, weight: .bold))
                        Text("结束 / 重新开始")
                            .font(.system(size: 16, weight: .semibold))
                    }
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(GlassButtonBackground(color: accent, radius: 18))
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
        VStack(spacing: 10) {
            HStack(spacing: 5) {
                Text("当前计时器")
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.faint(scheme))
                Text(store.current?.title ?? "计时")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(accent)
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            HStack(spacing: 0) {
                StatCell(label: "最长纪录", value: daysShort(store.bestSeconds))
                dividerTall
                StatCell(label: "累计", value: daysShort(store.totalSeconds))
                dividerTall
                StatCell(label: "完成次数", value: String(store.current?.records.count ?? 0) + " 次")
            }
        }
        .padding(14)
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
