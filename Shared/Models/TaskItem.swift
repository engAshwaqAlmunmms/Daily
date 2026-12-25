import Foundation
import SwiftData

/// المهمة كما تُحفظ في SwiftData.
///
/// الأيام محفوظة كأرقام (`DayKey`) لا كتواريخ، والخصائص `scheduledDate` و`scheduledTime`
/// و`originalDate` تُشتق منها حسب منطقة الجهاز الحالية.
@Model
final class TaskItem {
    @Attribute(.unique) var id: UUID
    var title: String
    /// وصف المهمة. الاسم `description` محجوز في SwiftData.
    var details: String
    var createdAt: Date
    var scheduledDayValue: Int
    var scheduledMinutes: Int?
    var completedAt: Date?
    var completedDayValue: Int?
    var isCompleted: Bool
    var priorityValue: Int
    var originalDayValue: Int
    var lastCarriedOverAt: Date?
    var sortOrder: Double
    var archivedDayValue: Int?

    init(_ task: DailyTask) {
        id = task.id
        title = task.title
        details = task.details
        createdAt = task.createdAt
        scheduledDayValue = task.scheduledDay.rawValue
        scheduledMinutes = task.scheduledMinutes
        completedAt = task.completedAt
        completedDayValue = task.completedDay?.rawValue
        isCompleted = task.isCompleted
        priorityValue = task.priority.rawValue
        originalDayValue = task.originalDay.rawValue
        lastCarriedOverAt = task.lastCarriedOverAt
        sortOrder = task.sortOrder
        archivedDayValue = task.archivedDay?.rawValue
    }

    func apply(_ task: DailyTask) {
        title = task.title
        details = task.details
        scheduledDayValue = task.scheduledDay.rawValue
        scheduledMinutes = task.scheduledMinutes
        completedAt = task.completedAt
        completedDayValue = task.completedDay?.rawValue
        isCompleted = task.isCompleted
        priorityValue = task.priority.rawValue
        originalDayValue = task.originalDay.rawValue
        lastCarriedOverAt = task.lastCarriedOverAt
        sortOrder = task.sortOrder
        archivedDayValue = task.archivedDay?.rawValue
    }

    func snapshot(carryOvers: [CarryOver]) -> DailyTask {
        DailyTask(
            id: id,
            title: title,
            details: details,
            createdAt: createdAt,
            scheduledDay: DayKey(rawValue: scheduledDayValue),
            scheduledMinutes: scheduledMinutes,
            isCompleted: isCompleted,
            completedAt: completedAt,
            completedDay: completedDayValue.map { DayKey(rawValue: $0) },
            priority: TaskPriority(rawValue: priorityValue) ?? .normal,
            originalDay: DayKey(rawValue: originalDayValue),
            lastCarriedOverAt: lastCarriedOverAt,
            sortOrder: sortOrder,
            archivedDay: archivedDayValue.map { DayKey(rawValue: $0) },
            carryOvers: carryOvers
        )
    }

    // MARK: خصائص مشتقة

    var priority: TaskPriority { TaskPriority(rawValue: priorityValue) ?? .normal }
    var scheduledDate: Date { DayKey(rawValue: scheduledDayValue).startDate() }
    var originalDate: Date { DayKey(rawValue: originalDayValue).startDate() }
    var scheduledTime: Date? {
        guard let scheduledMinutes else { return nil }
        return Calendar.daily.date(
            bySettingHour: scheduledMinutes / 60,
            minute: scheduledMinutes % 60,
            second: 0,
            of: scheduledDate
        )
    }
}

/// سجل ترحيل واحد. المفتاح الفريد (المهمة + اليوم الذي غادرته) يمنع التكرار على مستوى
/// قاعدة البيانات، حتى لو رحّل التطبيق والـ Widget المهمة نفسها في اللحظة نفسها.
@Model
final class CarryOverRecord {
    @Attribute(.unique) var key: String
    var taskID: UUID
    var fromDayValue: Int
    var toDayValue: Int
    var carriedAt: Date

    init(taskID: UUID, carryOver: CarryOver) {
        key = Self.key(taskID: taskID, from: carryOver.from)
        self.taskID = taskID
        fromDayValue = carryOver.from.rawValue
        toDayValue = carryOver.to.rawValue
        carriedAt = carryOver.carriedAt
    }

    static func key(taskID: UUID, from: DayKey) -> String {
        "\(taskID.uuidString)-\(from.rawValue)"
    }

    var carryOver: CarryOver {
        CarryOver(
            from: DayKey(rawValue: fromDayValue),
            to: DayKey(rawValue: toDayValue),
            carriedAt: carriedAt
        )
    }
}
