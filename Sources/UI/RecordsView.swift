import SwiftUI

struct RecordsView: View {
    @EnvironmentObject var store: StreakStore
    @Environment(\.colorScheme) var scheme

    private var accent: Color { AccentPalette.color(store.current?.accentIndex ?? 0) }

    var body: some View {
        ZStack {
            AppBackground(scheme: scheme, image: nil)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    PageHeader(title: "记录", subtitle: "等级阶梯 · 每一次坚持")
                    statsCard
                    rankCard
                    historyCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 32)
            }
        }
    }

    // MARK: - 统计

    private var statsCard: some View {
        HStack(spacing: 0) {
            StatCell(label: "最长纪录", value: shortDays(store.bestSeconds), tint: accent)
            verticalDivider
            StatCell(label: "累计", value: shortDays(store.totalSeconds))
            verticalDivider
            StatCell(label: "完成次数", value: String(store.current?.records.count ?? 0) + " 次")
        }
        .padding(.vertical, 16)
        .cardSurface(scheme)
    }

    private var verticalDivider: some View {
        Rectangle()
            .fill(Theme.line(scheme))
            .frame(width: 1, height: 30)
    }

    private func shortDays(_ seconds: Double) -> String {
        if seconds < 86400 {
            let h = Int(seconds / 3600)
            if h > 0 { return String(h) + " 时" }
            return String(Int(seconds / 60)) + " 分"
        }
        return String(Int(seconds / 86400)) + " 天"
    }

    // MARK: - 等级

    private var rankCard: some View {
        let state = store.rankState()
        return CardBox(title: "等级", icon: "chevron.up.seal", tint: accent) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Text(state.current.name)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Theme.text(scheme))
                    if let next = state.next {
                        Text("距离 " + next.name)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.faint(scheme))
                    }
                    Spacer(minLength: 0)
                    Text(String(format: "%.0f%%", state.progress * 100))
                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                        .foregroundStyle(accent)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.track(scheme))
                        Capsule()
                            .fill(accent)
                            .frame(width: max(4, geo.size.width * CGFloat(max(0.004, state.progress))))
                    }
                }
                .frame(height: 7)

                VStack(spacing: 2) {
                    ForEach(Array(rankTable.enumerated()), id: \.offset) { _, rank in
                        rankRow(rank, current: rank.name == state.current.name)
                    }
                }
                .padding(.top, 4)
            }
        }
    }

    private func rankRow(_ rank: Rank, current: Bool) -> some View {
        let reached = store.elapsed / 86400 >= Double(rank.day)
        return HStack(spacing: 9) {
            ZStack {
                Circle()
                    .fill(reached ? accent.opacity(0.16) : Theme.track(scheme))
                    .frame(width: 22, height: 22)
                if reached {
                    Image(systemName: "checkmark")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(accent)
                } else {
                    Text(String(rank.day))
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(Theme.faint(scheme))
                }
            }
            Text(rank.name)
                .font(.system(size: 13, weight: current ? .semibold : .regular))
                .foregroundStyle(reached ? Theme.text(scheme) : Theme.faint(scheme))
            Spacer(minLength: 0)
            Text(String(rank.day) + " 天")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(reached ? Theme.sub(scheme) : Theme.faint(scheme))
            if current {
                Pill(text: "当前", color: accent)
            }
        }
        .padding(.vertical, 5)
        .padding(.horizontal, 7)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous)
                        .fill(current ? accent.opacity(0.10) : Color.clear))
    }

    // MARK: - 历史

    private var historyCard: some View {
        CardBox(title: "历史记录", icon: "clock.arrow.circlepath", tint: Theme.sub(scheme)) {
            VStack(alignment: .leading, spacing: 8) {
                if store.current?.records.isEmpty ?? true {
                    Text("还没有结束过一段计时。结束后会记在这里。")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.faint(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 4)
                } else {
                    ForEach(store.current?.records ?? []) { r in
                        historyRow(r)
                    }
                }
            }
        }
    }

    private func historyRow(_ r: StreakRecord) -> some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text(dateRange(r))
                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                    .foregroundStyle(Theme.text(scheme))
                Text(durationLine(r))
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.faint(scheme))
            }
            Spacer(minLength: 0)
            Text(shortDays(r.seconds))
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .foregroundStyle(accent)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .fill(Theme.raised(scheme).opacity(0.7)))
    }

    private func dateRange(_ r: StreakRecord) -> String {
        let f = DateFormatter()
        f.dateFormat = "MM-dd HH:mm"
        return f.string(from: r.start) + " → " + f.string(from: r.end)
    }

    private func durationLine(_ r: StreakRecord) -> String {
        let days = r.days
        let hours = Int(r.seconds / 3600) % 24
        return String(days) + " 天 " + String(hours) + " 小时"
    }
}
