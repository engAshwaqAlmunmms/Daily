import Foundation

/// صفحة يوم واحد: ما أُنجز فيه، وما بقي معلقاً، وما رُحّل منه.
struct DayLog: Equatable, Sendable {
    struct Entry: Identifiable, Hashable, Sendable {
        enum Status: Hashable, Sendable {
            case completed
            case pending
            /// بقيت غير مكتملة حتى نهاية ذلك اليوم وانتقلت إلى اليوم المذكور.
            case carriedAway(to: DayKey)
        }

        var task: DailyTask
        var status: Status

        var id: UUID { task.id }
        var isCompleted: Bool { status == .completed }
    }

    var day: DayKey
    var entries: [Entry]

    var completed: [Entry] { entries.filter(\.isCompleted) }
    var remaining: [Entry] { entries.filter { !$0.isCompleted } }
    var total: Int { entries.count }
    var isEmpty: Bool { entries.isEmpty }

    /// من 0 إلى 1.
    var progress: Double {
        total == 0 ? 0 : Double(completed.count) / Double(total)
    }

    /// لا تظهر 100 إلا إذا اكتمل كل شيء فعلاً.
    var percent: Int {
        Int((progress * 100).rounded(.down))
    }

    var isAllDone: Bool { total > 0 && remaining.isEmpty }
}

enum TaskOrdering: String, CaseIterable, Sendable {
    case time
    case manual

    var title: String {
        switch self {
        case .time: return "حسب الوقت"
        case .manual: return "ترتيبي الخاص"
        }
    }

    func sort(_ lhs: DailyTask, _ rhs: DailyTask) -> Bool {
        if self == .time {
            let left = lhs.scheduledMinutes ?? Int.max
            let right = rhs.scheduledMinutes ?? Int.max
            if left != right { return left < right }
            if lhs.priority != rhs.priority { return lhs.priority.rawValue > rhs.priority.rawValue }
        }
        if lhs.sortOrder != rhs.sortOrder { return lhs.sortOrder < rhs.sortOrder }
        return lhs.createdAt < rhs.createdAt
    }
}

enum DayLogBuilder {
    /// يبني صفحة أي يوم. يُطبّق الترحيل في الذاكرة أولاً، لذلك يصلح لبناء صفحة الغد
    /// قبل حلوله، وهذا ما يعتمد عليه الـ Widget عند منتصف الليل والتطبيق مغلق.
    static func log(
        for day: DayKey,
        tasks: [DailyTask],
        today: DayKey,
        now: Date = Date(),
        ordering: TaskOrdering = .time
    ) -> DayLog {
        let entries = tasks
            .map { DayRolloverEngine.roll($0, today: today, now: now) }
            .compactMap { task in
                status(of: task, on: day).map { DayLog.Entry(task: task, status: $0) }
            }
            .sorted { lhs, rhs in
                if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
                return ordering.sort(lhs.task, rhs.task)
            }
        return DayLog(day: day, entries: entries)
    }

    static func status(of task: DailyTask, on day: DayKey) -> DayLog.Entry.Status? {
        if task.isCompleted, task.completedDay == day {
            if let archived = task.archivedDay, archived <= day { return nil }
            return .completed
        }
        if task.carryOvers.contains(where: { $0.covers(day) }) {
            // إذا غاب المستخدم أياماً، فالمهمة انتقلت يوماً بيوم من وجهة نظر السجل.
            return .carriedAway(to: day.adding(days: 1))
        }
        guard !task.isCompleted, !task.isArchived, task.scheduledDay == day else { return nil }
        return .pending
    }
}
