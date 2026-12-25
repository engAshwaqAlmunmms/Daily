import Foundation

/// مواعيد تحديث الـ Widget: الآن، ثم كل منتصف ليل قادم بصفحته الجديدة جاهزة مسبقاً.
///
/// هكذا تظهر المهام المرحّلة في الـ Widget عند الثانية عشرة تماماً والتطبيق مغلق،
/// دون الاعتماد على أن iOS سيمنحنا وقت تنفيذ في تلك اللحظة.
enum TodayTimeline {
    struct Page: Equatable {
        var date: Date
        var log: DayLog
    }

    static func pages(
        tasks: [DailyTask],
        now: Date,
        ordering: TaskOrdering,
        calendar: Calendar = .daily,
        midnights: Int = 3
    ) -> [Page] {
        let today = DayKey(now, calendar: calendar)
        return (0...midnights).map { offset in
            let day = today.adding(days: offset)
            let date = offset == 0 ? now : day.startDate(calendar: calendar)
            let log = DayLogBuilder.log(for: day, tasks: tasks, today: day, now: date, ordering: ordering)
            return Page(date: date, log: log)
        }
    }
}
