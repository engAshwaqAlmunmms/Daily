import AppIntents
import Foundation
import UserNotifications
import WidgetKit

/// إكمال مهمة من الـ Widget مباشرة، دون فتح التطبيق.
struct ToggleTaskIntent: AppIntent {
    static var title: LocalizedStringResource = "إكمال مهمة"
    static var description = IntentDescription("تبديل حالة إنجاز المهمة.")
    static var isDiscoverable: Bool = false

    @Parameter(title: "معرّف المهمة")
    var taskID: String

    /// الحالة المطلوبة وليست «اعكس»، حتى لا يلغي الضغط المزدوج نفسه.
    @Parameter(title: "مكتملة")
    var isCompleted: Bool

    init() {}

    init(taskID: UUID, isCompleted: Bool) {
        self.taskID = taskID.uuidString
        self.isCompleted = isCompleted
    }

    func perform() async throws -> some IntentResult {
        if let id = UUID(uuidString: taskID) {
            let repository = try TaskRepository.shared()
            let now = Date()
            let today = DayKey(now)
            try repository.rollOver(today: today, now: now)
            try repository.setCompleted(id, isCompleted, today: today, now: now)
            if isCompleted {
                UNUserNotificationCenter.current().removePendingNotificationRequests(
                    withIdentifiers: ReminderID.all(for: id)
                )
            }
        }
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

/// معرّفات التذكيرات. تُجدول المهمة لثلاثة أيام متتالية لأنها ستُرحّل إن لم تكتمل.
enum ReminderID {
    static let horizon = 3

    static func make(for id: UUID, index: Int) -> String {
        "task-\(id.uuidString)-\(index)"
    }

    static func all(for id: UUID) -> [String] {
        (0..<horizon).map { make(for: id, index: $0) }
    }
}
