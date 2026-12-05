import SwiftUI
import UIKit
import UserNotifications

struct SettingsView: View {
    @EnvironmentObject var store: StreakStore
    @Environment(\.colorScheme) var scheme


    private var accent: Color { AccentPalette.color(store.current?.accentIndex ?? 0) }
    private var currentName: String { store.current?.title ?? "计时" }

    var body: some View {
        ZStack {
            AppBackground(scheme: scheme)
            ScrollView(showsIndicators: false) {
                VStack(spacing: 14) {
                    PageHeader(title: "设置", subtitle: "开始时间、提醒")
                    startCard
                    reminderCard
                }
                .padding(.horizontal, 20)
                .padding(.top, 10)
                .padding(.bottom, 34)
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
            return store.current?.startDate ?? Date()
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
            store.save()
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
            store.save()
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
                    store.save()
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
}
