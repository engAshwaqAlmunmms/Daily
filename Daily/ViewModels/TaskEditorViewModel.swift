import Foundation
import Observation

/// ما الذي تعرضه لوحة الإدخال: مهمة جديدة ليوم معيّن، أو تعديل مهمة موجودة.
enum EditorMode: Identifiable, Equatable {
    case new(DayKey)
    case edit(DailyTask)

    var id: String {
        switch self {
        case .new(let day): return "new-\(day.rawValue)"
        case .edit(let task): return task.id.uuidString
        }
    }
}

@MainActor
@Observable
final class TaskEditorViewModel {
    var draft: TaskDraft
    let mode: EditorMode

    @ObservationIgnored private let store: TaskStore

    init(mode: EditorMode, store: TaskStore, now: Date = Date()) {
        self.mode = mode
        self.store = store
        switch mode {
        case .new(let day):
            draft = TaskDraft(day: max(day, store.today))
        case .edit(let task):
            draft = TaskDraft(
                title: task.title,
                details: task.details,
                day: task.scheduledDay,
                minutes: task.scheduledMinutes,
                priority: task.priority
            )
        }
    }

    var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    /// يوم المهمة المكتملة جزء من السجل فلا يُغيّر.
    var canChangeDay: Bool {
        if case .edit(let task) = mode { return !task.isCompleted }
        return true
    }

    var today: DayKey { store.today }
    var canSave: Bool { draft.isValid }

    var hasTime: Bool {
        get { draft.minutes != nil }
        set {
            guard newValue != hasTime else { return }
            draft.minutes = newValue ? Self.nextHour(after: Date()) : nil
        }
    }

    /// جسر إلى DatePicker الذي يتعامل مع Date.
    var date: Date {
        get { draft.day.startDate() }
        set { draft.day = DayKey(newValue) }
    }

    var time: Date {
        get {
            let minutes = draft.minutes ?? 0
            return Calendar.daily.date(
                bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()
            ) ?? Date()
        }
        set {
            let parts = Calendar.daily.dateComponents([.hour, .minute], from: newValue)
            draft.minutes = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
        }
    }

    func save() -> Bool {
        switch mode {
        case .new: return store.add(draft)
        case .edit(let task): return store.update(task.id, with: draft)
        }
    }

    static func nextHour(after date: Date) -> Int {
        let hour = Calendar.daily.component(.hour, from: date)
        return min(hour + 1, 23) * 60
    }
}
