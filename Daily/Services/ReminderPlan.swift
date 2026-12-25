import Foundation

/// يحسب مواعيد التذكير. منفصل عن UserNotifications ليسهل اختباره.
struct ReminderPlan: Equatable {
    var taskID: UUID
    var index: Int
    var title: String
    var day: DayKey
    var minutes: Int

    /// iOS يحتفظ بأقرب ٦٤ تذكيراً فقط لكل تطبيق.
    static let limit = 60

    /// - Parameter nowMinutes: الوقت الحالي بالدقائق من منتصف الليل.
    static func make(tasks: [DailyTask], today: DayKey, nowMinutes: Int, lead: Int) -> [ReminderPlan] {
        let plans = tasks.flatMap { task -> [ReminderPlan] in
            guard !task.isCompleted, !task.isArchived, let scheduled = task.scheduledMinutes else { return [] }
            let firstDay = max(task.scheduledDay, today)
            return (0..<ReminderID.horizon).compactMap { index in
                var day = firstDay.adding(days: index)
                var minutes = scheduled - lead
                if minutes < 0 {
                    // تذكير قبل منتصف الليل لمهمة بعده بقليل.
                    minutes += 24 * 60
                    day = day.adding(days: -1)
                }
                guard day > today || (day == today && minutes > nowMinutes) else { return nil }
                return ReminderPlan(taskID: task.id, index: index, title: task.title, day: day, minutes: minutes)
            }
        }
        return Array(plans.sorted { ($0.day, $0.minutes) < ($1.day, $1.minutes) }.prefix(limit))
    }
}
