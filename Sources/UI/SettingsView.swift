import SwiftUI
import UIKit
import UserNotifications

private struct IconOption {
    let name: String?
    let image: String
    let label: String
}

struct SettingsView: View {
    @EnvironmentObject var store: StreakStore
    @Environment(\.colorScheme) var scheme

    @State private var nameText = ""
    @State private var savedHint = ""
    @State private var showPicker = false
    @State private var iconHint = ""
    @State private var confirmClear = false

    private var accent: Color { AccentPalette.color(store.settings.accentIndex) }

    private let iconOptions: [IconOption] = [
        IconOption(name: nil, image: "AppIcon60x60", label: "默认"),
        IconOption(name: "AltForest", image: "AltForest60x60", label: "森林"),
        IconOption(name: "AltOcean", image: "AltOcean60x60", label: "海洋"),
        IconOption(name: "AltSunset", image: "AltSunset60x60", label: "暖阳"),
        IconOption(name: "AltMono", image: "AltMono60x60", label: "墨黑"),
    ]

    var body: some View {
        ZStack {
            AppBackground(scheme: scheme,
                          image: store.loadImage(store.settings.backgroundName))
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    PageHeader(title: "设置", subtitle: "名字、颜色、背景、图标")
                    nameCard
                    colorCard
                    backgroundCard
                    iconCard
                    startCard
                    reminderCard
                    dataCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 34)
            }
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder),
                                                        to: nil, from: nil, for: nil)
                    }
                }
            }
        }
        .sheet(isPresented: $showPicker) {
            PhotoPicker { image in
                store.saveCustomImage(image)
            }
        }
        .onAppear {
            nameText = store.settings.title
        }
        .alert(isPresented: $confirmClear) {
            Alert(title: Text("清空全部记录？"),
                  message: Text("当前计时和历史记录都会删除，无法恢复。"),
                  primaryButton: .destructive(Text("清空")) { store.clearAll() },
                  secondaryButton: .cancel(Text("取消")))
        }
    }

    // MARK: - 名称

    private var nameCard: some View {
        CardBox(title: "名称", icon: "textformat", tint: accent) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    TextField("禁欲", text: $nameText)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(Theme.text(scheme))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 9, style: .continuous)
                                        .fill(Theme.raised(scheme)))
                        .onChange(of: nameText) { _ in savedHint = "" }
                    Button(action: saveName) {
                        Text("保存")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(accent))
                    }
                    .buttonStyle(.plain)
                }
                if !savedHint.isEmpty {
                    Text(savedHint)
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.faint(scheme))
                }
            }
        }
    }

    private func saveName() {
        let trimmed = nameText.trimmingCharacters(in: .whitespacesAndNewlines)
        store.settings.title = trimmed.isEmpty ? "禁欲" : trimmed
        store.saveSettings()
        nameText = store.settings.title
        savedHint = "已保存"
    }

    // MARK: - 颜色

    private var colorCard: some View {
        CardBox(title: "主题色", icon: "paintpalette", tint: accent) {
            HStack(spacing: 12) {
                ForEach(0..<AccentPalette.colors.count, id: \.self) { i in
                    Button(action: { selectColor(i) }) {
                        ZStack {
                            Circle()
                                .fill(AccentPalette.colors[i])
                                .frame(width: 34, height: 34)
                            if store.settings.accentIndex == i {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundStyle(scheme == .dark ? Color.black : Color.white)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 2)
        }
    }

    private func selectColor(_ index: Int) {
        store.settings.accentIndex = index
        store.saveSettings()
    }

    // MARK: - 背景

    private var backgroundCard: some View {
        CardBox(title: "背景图片", icon: "photo", tint: accent) {
            VStack(alignment: .leading, spacing: 10) {
                if let img = store.loadImage(store.settings.avatarName) {
                    Image(uiImage: img)
                        .resizable()
                        .scaledToFill()
                        .frame(height: 110)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                } else {
                    Text("没选图片时使用纯色背景")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.faint(scheme))
                }
                HStack(spacing: 10) {
                    Button(action: { showPicker = true }) {
                        Text("从相册选择")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(Color.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(Capsule().fill(accent))
                    }
                    .buttonStyle(.plain)

                    if store.settings.avatarName != nil {
                        Button(action: removePhoto) {
                            Text("移除")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundStyle(Theme.sub(scheme))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(Capsule().fill(Theme.raised(scheme)))
                        }
                        .buttonStyle(.plain)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func removePhoto() {
        store.removeCustomImage()
    }

    // MARK: - 图标

    private var iconCard: some View {
        CardBox(title: "桌面图标", icon: "app.badge", tint: accent) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 14) {
                    ForEach(Array(iconOptions.enumerated()), id: \.offset) { _, option in
                        iconButton(option)
                    }
                    Spacer(minLength: 0)
                }
                Text(iconHint.isEmpty ? "点一下就换成对应的桌面图标" : iconHint)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.faint(scheme))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func iconButton(_ option: IconOption) -> some View {
        let selected = (store.settings.iconName ?? "") == (option.name ?? "")
        return Button(action: { switchIcon(option.name) }) {
            VStack(spacing: 4) {
                Image(option.image)
                    .resizable()
                    .frame(width: 46, height: 46)
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .stroke(selected ? accent : Color.clear, lineWidth: 2))
                Text(option.label)
                    .font(.system(size: 9))
                    .foregroundStyle(selected ? accent : Theme.faint(scheme))
            }
        }
        .buttonStyle(.plain)
    }

    private func switchIcon(_ name: String?) {
        guard UIApplication.shared.supportsAlternateIcons else {
            iconHint = "这台设备不支持更换图标"
            return
        }
        UIApplication.shared.setAlternateIconName(name) { error in
            DispatchQueue.main.async {
                if let e = error {
                    iconHint = "换图标失败：" + e.localizedDescription
                } else {
                    store.settings.iconName = name
                    store.saveSettings()
                    iconHint = "已切换图标"
                }
            }
        }
    }

    // MARK: - 开始时间

    private var startCard: some View {
        CardBox(title: "开始时间", icon: "clock", tint: accent) {
            VStack(alignment: .leading, spacing: 8) {
                if store.isRunning {
                    DatePicker("本次开始",
                               selection: startBinding,
                               displayedComponents: [.date, .hourAndMinute])
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.text(scheme))
                    Text("可以补录。改完之后，显示的时长会按新的起点重新算。")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.faint(scheme))
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("还没开始计时")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.faint(scheme))
                }
            }
        }
    }

    private var startBinding: Binding<Date> {
        Binding(get: {
            return store.settings.startDate ?? Date()
        }, set: { newValue in
            store.adjustStart(newValue)
        })
    }

    // MARK: - 提醒

    private var reminderCard: some View {
        CardBox(title: "每日提醒", icon: "bell", tint: accent) {
            VStack(alignment: .leading, spacing: 10) {
                Toggle("每天提醒一次", isOn: reminderBinding)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.text(scheme))
                    .toggleStyle(SwitchToggleStyle(tint: accent))
                if store.settings.reminderOn {
                    DatePicker("提醒时间",
                               selection: reminderTimeBinding,
                               displayedComponents: .hourAndMinute)
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.text(scheme))
                }
            }
        }
    }

    private var reminderBinding: Binding<Bool> {
        Binding(get: {
            return store.settings.reminderOn
        }, set: { newValue in
            store.settings.reminderOn = newValue
            store.saveSettings()
            scheduleReminder()
        })
    }

    private var reminderTimeBinding: Binding<Date> {
        Binding(get: {
            var comps = DateComponents()
            comps.hour = store.settings.reminderHour
            comps.minute = store.settings.reminderMinute
            return Calendar.current.date(from: comps) ?? Date()
        }, set: { newValue in
            let comps = Calendar.current.dateComponents([.hour, .minute], from: newValue)
            store.settings.reminderHour = comps.hour ?? 22
            store.settings.reminderMinute = comps.minute ?? 0
            store.saveSettings()
            scheduleReminder()
        })
    }

    private func scheduleReminder() {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["daily.streak"])
        guard store.settings.reminderOn else { return }
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else {
                DispatchQueue.main.async {
                    store.settings.reminderOn = false
                    store.saveSettings()
                }
                return
            }
            let content = UNMutableNotificationContent()
            content.title = "继续坚持"
            content.body = "打开看看你已经坚持了多久。"
            content.sound = .default
            var comps = DateComponents()
            comps.hour = store.settings.reminderHour
            comps.minute = store.settings.reminderMinute
            let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            center.add(UNNotificationRequest(identifier: "daily.streak",
                                             content: content,
                                             trigger: trigger))
        }
    }

    // MARK: - 数据

    private var dataCard: some View {
        CardBox(title: "数据", icon: "trash", tint: Theme.sub(scheme)) {
            VStack(alignment: .leading, spacing: 8) {
                Text("会删除当前计时和全部历史记录。")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.faint(scheme))
                Button(action: { confirmClear = true }) {
                    Text("清空全部记录")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Capsule().fill(Color(hex: 0xB3382F)))
                }
                .buttonStyle(.plain)
            }
        }
    }
}
