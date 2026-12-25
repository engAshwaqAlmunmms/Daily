import Foundation

enum TaskPriority: Int, CaseIterable, Codable, Sendable {
    case normal = 0
    case high = 1

    var title: String {
        switch self {
        case .normal: return "عادية"
        case .high: return "عالية"
        }
    }
}

/// انتقال واحد للمهمة من يوم إلى يوم. غياب المستخدم عدة أيام ينتج انتقالاً واحداً يغطي الفترة كلها.
struct CarryOver: Hashable, Codable, Sendable {
    var from: DayKey
    var to: DayKey
    var carriedAt: Date

    /// هل كانت المهمة معلّقة في هذا اليوم قبل أن تُرحّل منه؟
    func covers(_ day: DayKey) -> Bool {
        from <= day && day < to
    }
}

/// نسخة قيمية من المهمة تستخدمها الواجهات والـ Widgets ومنطق الترحيل، بلا أي ارتباط بـ SwiftData.
struct DailyTask: Identifiable, Hashable, Sendable {
    var id: UUID = UUID()
    var title: String
    var details: String = ""
    var createdAt: Date = Date()
    /// اليوم الذي تقع فيه المهمة الآن.
    var scheduledDay: DayKey
    /// دقائق من منتصف الليل، أو nil إذا كانت بلا وقت.
    var scheduledMinutes: Int?
    var isCompleted: Bool = false
    var completedAt: Date?
    /// اليوم المحلي الذي أُنجزت فيه. يُثبّت لحظة الإنجاز.
    var completedDay: DayKey?
    var priority: TaskPriority = .normal
    /// اليوم الذي خُطّط له أول مرة. لا يتغيّر بالترحيل.
    var originalDay: DayKey
    var lastCarriedOverAt: Date?
    var sortOrder: Double = 0
    /// يُعبّأ عند حذف مهمة لها سجل سابق: تختفي من اليوم وما بعده وتبقى في سجل أيامها.
    var archivedDay: DayKey?
    var carryOvers: [CarryOver] = []

    var isArchived: Bool { archivedDay != nil }
    var isCarriedOver: Bool { !carryOvers.isEmpty }

    /// عدد الأيام بين اليوم الأصلي واليوم المعطى.
    func daysLate(on day: DayKey) -> Int {
        max(0, originalDay.days(until: day))
    }
}

/// الحقول التي يحررها المستخدم.
struct TaskDraft: Equatable, Sendable {
    var title: String = ""
    var details: String = ""
    var day: DayKey
    var minutes: Int?
    var priority: TaskPriority = .normal

    var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var isValid: Bool { !trimmedTitle.isEmpty }
}
