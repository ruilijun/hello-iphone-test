import SwiftUI

/// 荣誉等级页：当前军衔汇总 + 16 级完整阶梯
struct RankView: View {
    @EnvironmentObject var store: StreakStore
    @Environment(\.colorScheme) var scheme

    private var accent: Color { AccentPalette.color(0) }

    var body: some View {
        ZStack {
            AppBackground(scheme: scheme)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 12) {
                    PageHeader(title: "荣誉等级",
                               subtitle: (store.current?.title ?? "计时器") + " · 多坚持一天，就多一级")
                    summaryCard
                    ladderCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
        }
    }

    // MARK: - 汇总卡

    private var summaryCard: some View {
        let state = store.rankState()
        let currentIndex = store.rankIndex(of: state.current)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom, spacing: 8) {
                Text(state.current.name)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Theme.text(scheme))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Pill(text: "当前", color: Theme.ink(scheme))
                    .padding(.bottom, 5)
                Spacer(minLength: 0)
                Text("第 " + String(currentIndex + 1) + " 级 / " + String(rankTable.count))
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.faint(scheme))
                    .padding(.bottom, 6)
            }
            progressBar(state.progress)
                .padding(.top, 10)
            Text(hintText(state))
                .font(.system(size: 12))
                .foregroundStyle(Theme.sub(scheme))
                .padding(.top, 10)
            Divider()
                .overlay(Theme.line(scheme))
                .padding(.top, 13)
            HStack(spacing: 0) {
                statCell(daysText(store.elapsed), "本次已坚持")
                statCell(daysText(store.totalSeconds(for: store.current)), "累计")
                statCell(String(unlockedCount()), "可晋等级")
            }
            .padding(.top, 13)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GlassPanel(scheme: scheme, radius: 28))
    }

    private func statCell(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(Theme.text(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(size: 10))
                .foregroundStyle(Theme.faint(scheme))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func hintText(_ state: (current: Rank, next: Rank?, progress: Double)) -> String {
        guard let next = state.next else { return "已经站上最高等级" }
        let left = max(0, Double(next.day) - store.elapsed / 86400)
        return "再坚持 " + String(format: "%.1f", left) + " 天，升到 " + next.name
    }

    /// 已经够天数到手的等级数
    private func unlockedCount() -> Int {
        let d = store.elapsed / 86400
        return rankTable.filter { d >= Double($0.day) }.count
    }

    private func progressBar(_ progress: Double) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Theme.track(scheme))
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0x7CBBF6), Color(hex: 0x4E98DC)],
                                         startPoint: .leading, endPoint: .trailing))
                    .frame(width: CGFloat(max(0, min(1, progress))) * geo.size.width)
            }
        }
        .frame(height: 8)
    }

    // MARK: - 等级阶梯

    private var ladderCard: some View {
        let state = store.rankState()
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 6) {
                Image(systemName: "chevron.up.seal.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(accent)
                Text("等级阶梯")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.sub(scheme))
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 6)

            VStack(spacing: 0) {
                ForEach(Array(rankTable.indices), id: \.self) { index in
                    ladderRow(index: index, rank: rankTable[index], state: state)
                    if index < rankTable.count - 1 {
                        Divider()
                            .overlay(Theme.line(scheme))
                            .padding(.leading, 47)
                    }
                }
            }
            .padding(.bottom, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(GlassPanel(scheme: scheme, radius: 28))
    }

    private func ladderRow(index: Int, rank: Rank, state: (current: Rank, next: Rank?, progress: Double)) -> some View {
        let isCurrent = rank.day == state.current.day
        let isDone = rank.day < state.current.day
        return HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(isDone ? accent.opacity(0.14) : Color.clear)
                    .frame(width: 22, height: 22)
                Circle()
                    .strokeBorder(isCurrent ? accent : Theme.line(scheme), lineWidth: 1.5)
                    .frame(width: 22, height: 22)
                Text(String(index + 1))
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(isCurrent ? Theme.ink(scheme) : Theme.faint(scheme))
            }
            .background(
                Group {
                    if isCurrent {
                        Circle().stroke(accent.opacity(0.22), lineWidth: 4).frame(width: 30, height: 30)
                    }
                }
            )
            .frame(width: 26, height: 30)

            Text(rank.name)
                .font(.system(size: 14, weight: isCurrent ? .bold : .regular))
                .foregroundStyle(isCurrent ? Theme.text(scheme) : (isDone ? Theme.sub(scheme) : Theme.faint(scheme)))
                .lineLimit(1)

            if isCurrent {
                Pill(text: "当前", color: Theme.ink(scheme))
            }

            Spacer(minLength: 0)

            Text(String(rank.day) + " 天")
                .font(.system(size: 11, weight: isCurrent ? .semibold : .regular))
                .foregroundStyle(isCurrent ? Theme.ink(scheme) : Theme.faint(scheme))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
}
