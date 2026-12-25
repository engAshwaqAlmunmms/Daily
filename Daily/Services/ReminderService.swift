import Foundation
import UserNotifications

@MainActor
protocol ReminderScheduling: AnyObject {
    func sync(tasks: [DailyTask], today: DayKey, now: Date)
}

/// التذكيرات المحلية للمهام التي لها وقت.
@MainActor
final class ReminderService: ReminderScheduling {
    private let center = UNUserNotificationCenter.current()
    private var running: Task<Void, Never>?

    func requestPermission() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func sync(tasks: [DailyTask], today: DayKey, now: Date) {
        let defaults = SharedStore.defaults
        let enabled = defaults.bool(forKey: SettingsKey.remindersEnabled)
        let lead = defaults.integer(forKey: SettingsKey.reminderLead)
        let parts = Calendar.daily.dateComponents([.hour, .minute], from: now)
        let nowMinutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        let plans = enabled
            ? ReminderPlan.make(tasks: tasks, today: today, nowMinutes: nowMinutes, lead: lead)
            : []
        let text = ArabicText.current

        let previous = running
        previous?.cancel()
        running = Task { [center] in
            await previous?.value
            guard !Task.isCancelled else { return }
            center.removeAllPendingNotificationRequests()
            for plan in plans {
                guard !Task.isCancelled else { return }
                let content = UNMutableNotificationContent()
                content.title = plan.title
                content.body = lead == 0 ? "حان وقتها." : "بعد \(text.number(lead)) دقيقة."
                content.sound = .default
                // بلا منطقة زمنية: التاسعة صباحاً تبقى التاسعة في أي بلد.
                let components = DateComponents(
                    year: plan.day.year, month: plan.day.month, day: plan.day.day,
                    hour: plan.minutes / 60, minute: plan.minutes % 60
                )
                let request = UNNotificationRequest(
                    identifier: ReminderID.make(for: plan.taskID, index: plan.index),
                    content: content,
                    trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                )
                try? await center.add(request)
            }
        }
    }
}
