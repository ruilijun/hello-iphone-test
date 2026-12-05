import SwiftUI

struct TimerView: View {
    @EnvironmentObject var store: StreakStore
    @Environment(\.colorScheme) var scheme

    var goRank: () -> Void = {}

    @State private var showActions = false
    @State private var showAdd = false
    @State private var newName = ""

    /// 三个环的颜色：珊瑚 / 琥珀 / 青绿（健康三环那套）
    private let ringColors: [Color] = [
        Color(hex: 0xFF6F61),
        Color(hex: 0xF5A524),
        Color(hex: 0x23B59A)
    ]
    private let ringColorsLight: [Color] = [
        Color(hex: 0xFFA38C),
        Color(hex: 0xFFCF73),
        Color(hex: 0x7FE0C8)
    ]

    private var accent: Color { AccentPalette.color(0) }

    var body: some View {
        ZStack {
            AppBackground(scheme: scheme)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    header
                    trackerStrip
                    ringPanel
                    rankCard
                    actionArea
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
        }
        .confirmationDialog("计时操作", isPresented: $showActions, titleVisibility: .visible) {
            Button("结束计时", role: .destructive) { store.stop() }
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

    private var stopMessage: String {
        return "这次坚持 " + daysText(store.elapsed) + "，结束后计时将停止。"
    }

    // MARK: - 顶部

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(store.current?.title ?? "计时")
                .font(.system(size: 28, weight: .bold))
                .foregroundStyle(Theme.text(scheme))
            HStack(spacing: 5) {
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
                                .fill(isCurrent(t) ? Color.white : ringColor(t))
                                .frame(width: 6, height: 6)
                            Text(t.title)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(isCurrent(t) ? Color.white : Theme.text(scheme))
                                .lineLimit(1)
                            Text(chipStatus(t))
                                .font(.system(size: 10))
                                .foregroundStyle(isCurrent(t) ? Color.white.opacity(0.8) : Theme.faint(scheme))
                                .lineLimit(1)
                        }
                        .padding(.horizontal, 10)
                        .frame(height: 44)
                        .background(
                            Group {
                                if isCurrent(t) {
                                    GlassButtonBackground(color: accent, radius: 16)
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
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.sub(scheme))
                        .frame(width: 44, height: 44)
                        .background(GlassPanel(scheme: scheme, radius: 14))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 2)
        }
        .padding(7)
        .background(GlassPanel(scheme: scheme, radius: 18))
    }

    private func isCurrent(_ t: Tracker) -> Bool {
        return t.id == (store.current?.id ?? "")
    }

    private func ringColor(_ t: Tracker) -> Color {
        let idx = store.trackers.firstIndex { $0.id == t.id } ?? 0
        return ringColors[idx % ringColors.count]
    }

    /// 切换条上的状态：计满一天显示天数，已经开始但不足一天显示“已开始”，
    /// 从未开始才显示“未开始”。状态取决于 startDate 是否存在，而不是累计时长。
    private func chipStatus(_ t: Tracker) -> String {
        let d = Int(store.elapsed(t) / 86400)
        if d > 0 { return String(d) + " 天" }
        return t.startDate == nil ? "未开始" : "已开始"
    }

    // MARK: - 三环

    private var shownTrackers: [Tracker] {
        return Array(store.trackers.prefix(3))
    }

    private func progressOf(_ t: Tracker) -> Double {
        guard t.startDate != nil else { return 0 }
        return max(0.004, store.rankState(for: t).progress)
    }

    private func ringDiameter(_ index: Int) -> CGFloat {
        return 206 - CGFloat(index) * 40
    }

    private var ringPanel: some View {
        VStack(spacing: 0) {
            ringBlock
            legendRow
                .padding(.top, 10)
        }
        .padding(.vertical, 14)
        .padding(.horizontal, 12)
        .frame(maxWidth: .infinity)
        .background(GlassPanel(scheme: scheme, radius: 34))
    }

    private var ringBlock: some View {
        ZStack {
            ForEach(Array(shownTrackers.indices), id: \.self) { index in
                let t = shownTrackers[index]
                Circle()
                    .stroke(Theme.track(scheme).opacity(0.75), lineWidth: 15)
                    .frame(width: ringDiameter(index), height: ringDiameter(index))
                Circle()
                    .trim(from: 0, to: progressOf(t))
                    .stroke(
                        LinearGradient(colors: [ringColors[index % 3], ringColorsLight[index % 3]],
                                       startPoint: .topLeading, endPoint: .bottomTrailing),
                        style: StrokeStyle(lineWidth: 15, lineCap: .round))
                    .frame(width: ringDiameter(index), height: ringDiameter(index))
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.45), value: progressOf(t))
            }
            centerBlock
        }
        .frame(width: 244, height: 244)
    }

    private var centerBlock: some View {
        VStack(spacing: 2) {
            if store.isRunning {
                if store.dayCount >= 1 {
                    HStack(alignment: .firstTextBaseline, spacing: 3) {
                        Text(String(store.dayCount))
                            .font(.system(size: 56, weight: .bold))
                            .foregroundStyle(Theme.text(scheme))
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)
                        Text("天")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.sub(scheme))
                            .offset(y: -6)
                    }
                    timeRow
                        .padding(.top, 6)
                } else {
                    Text(clockText(store.elapsed))
                        .font(.system(size: 30, weight: .semibold, design: .monospaced))
                        .foregroundStyle(Theme.text(scheme))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text("不足 1 天")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.faint(scheme))
                        .padding(.top, 3)
                }
            } else {
                Text("还没开始")
                    .font(.system(size: 22, weight: .semibold))
                    .foregroundStyle(Theme.text(scheme))
            }
        }
        .padding(.horizontal, 16)
    }

    private var timeRow: some View {
        HStack(spacing: 0) {
            miniTime(String(format: "%02d", store.hourCount), "时")
            vline
            miniTime(String(format: "%02d", store.minuteCount), "分")
            vline
            miniTime(String(format: "%02d", store.secondCount), "秒")
        }
    }

    private func miniTime(_ value: String, _ label: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 14, weight: .semibold, design: .monospaced))
                .foregroundStyle(Theme.text(scheme))
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.faint(scheme))
        }
        .frame(width: 34)
    }

    private var vline: some View {
        Rectangle()
            .fill(Theme.line(scheme))
            .frame(width: 1, height: 18)
    }

    private var legendRow: some View {
        HStack(spacing: 0) {
            ForEach(Array(shownTrackers.indices), id: \.self) { index in
                let t = shownTrackers[index]
                VStack(spacing: 3) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(ringColors[index % 3])
                            .frame(width: 7, height: 7)
                        Text(t.title)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.text(scheme))
                            .lineLimit(1)
                    }
                    Text(percentText(t))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.text(scheme))
                    Text(goalText(t))
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.faint(scheme))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func percentText(_ t: Tracker) -> String {
        guard t.startDate != nil else { return "0%" }
        return String(Int((store.rankState(for: t).progress * 100).rounded())) + "%"
    }

    private func goalText(_ t: Tracker) -> String {
        let state = store.rankState(for: t)
        guard let next = state.next else { return "已到顶" }
        let left = max(0, Double(next.day) - store.elapsed(t) / 86400)
        return next.name + " · " + String(format: "%.1f", left) + " 天"
    }

    // MARK: - 荣誉等级卡

    private var rankCard: some View {
        let state = store.rankState()
        return Button(action: goRank) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.up.seal.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(accent)
                    Text("荣誉等级")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.sub(scheme))
                    Spacer(minLength: 0)
                    Text("第 " + String(store.rankIndex(of: state.current) + 1) + " 级 / " + String(rankTable.count))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.faint(scheme))
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(Theme.faint(scheme))
                }
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(state.current.name)
                        .font(.system(size: 23, weight: .bold))
                        .foregroundStyle(Theme.text(scheme))
                    Pill(text: "当前", color: Theme.ink(scheme))
                    Spacer(minLength: 0)
                    Text(balanceText(state))
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.sub(scheme))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                .padding(.top, 7)
                progressBar(state.progress)
                    .padding(.top, 10)
                rankRail(state)
                    .padding(.top, 10)
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(GlassPanel(scheme: scheme, radius: 26))
        }
        .buttonStyle(.plain)
    }

    private func balanceText(_ state: (current: Rank, next: Rank?, progress: Double)) -> String {
        guard let next = state.next else { return "已到最高等级" }
        let left = max(0, Double(next.day) - store.elapsed / 86400)
        return "距" + next.name + " " + String(format: "%.1f", left) + " 天"
    }

    private func progressBar(_ progress: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Theme.track(scheme))
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x7CBBF6), Color(hex: 0x4E98DC)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: CGFloat(max(0, min(1, progress))) * geo.size.width)
            }
        }
        .frame(height: 6)
    }

    private func rankRail(_ state: (current: Rank, next: Rank?, progress: Double)) -> some View {
        let currentIndex = store.rankIndex(of: state.current)
        let start = max(0, min(currentIndex, rankTable.count - 5))
        let window = Array(rankTable[start..<(start + 5)])
        return HStack(spacing: 0) {
            ForEach(Array(window.indices), id: \.self) { index in
                let rank = window[index]
                VStack(spacing: 3) {
                    ZStack {
                        if rank.day < state.current.day {
                            Circle().fill(accent).frame(width: 10, height: 10)
                        } else if rank.day == state.current.day {
                            Circle()
                                .stroke(accent.opacity(0.28), lineWidth: 3)
                                .frame(width: 16, height: 16)
                            Circle().fill(accent).frame(width: 10, height: 10)
                        } else {
                            Circle()
                                .fill(Theme.bg(scheme))
                                .frame(width: 10, height: 10)
                            Circle()
                                .strokeBorder(Theme.line(scheme), lineWidth: 1.5)
                                .frame(width: 10, height: 10)
                        }
                    }
                    .frame(height: 16)
                    Text(rank.name)
                        .font(.system(size: 10, weight: rank.day == state.current.day ? .semibold : .regular))
                        .foregroundStyle(rank.day == state.current.day ? Theme.ink(scheme) : Theme.sub(scheme))
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(String(rank.day) + " 天")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.faint(scheme))
                }
                .frame(maxWidth: .infinity)
            }
        }
        .background(alignment: .top) {
            Rectangle()
                .fill(Theme.track(scheme))
                .frame(height: 1.5)
                .padding(.horizontal, 34)
                .offset(y: 7)
        }
    }

    // MARK: - 按钮

    private var actionArea: some View {
        VStack(spacing: 10) {
            if store.isRunning {
                Button(action: { showActions = true }) {
                    HStack(spacing: 8) {
                        Image(systemName: "stopwatch")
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
                    .foregroundStyle(Color.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 14)
                    .background(GlassButtonBackground(color: accent, radius: 18))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 4)
    }
}
