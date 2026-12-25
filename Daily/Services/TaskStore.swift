import Foundation
import Observation
import WidgetKit

/// حالة التطبيق الحية. كل تعديل يمر من هنا: حفظ، ثم ترحيل، ثم قراءة، ثم تحديث الـ Widgets والتذكيرات.
@MainActor
@Observable
final class TaskStore {
    struct UndoableDeletion: Equatable {
        var id = UUID()
        var task: DailyTask
    }

    private(set) var tasks: [DailyTask] = []
    private(set) var today: DayKey
    var errorMessage: String?
    private(set) var lastDeletion: UndoableDeletion?

    @ObservationIgnored private let repository: TaskRepository
    @ObservationIgnored private let reminders: ReminderScheduling?
    @ObservationIgnored private let clock: () -> Date
    @ObservationIgnored private let reloadWidgets: () -> Void

    init(
        repository: TaskRepository,
        reminders: ReminderScheduling? = nil,
        clock: @escaping () -> Date = { Date() },
        reloadWidgets: @escaping () -> Void = { WidgetCenter.shared.reloadAllTimelines() }
    ) {
        self.repository = repository
        self.reminders = reminders
        self.clock = clock
        self.reloadWidgets = reloadWidgets
        self.today = DayKey(clock())
        refresh()
    }

    // MARK: القراءة

    /// يُستدعى عند فتح التطبيق، وعند تغيّر اليوم أو المنطقة الزمنية أو ساعة الجهاز.
    func refresh() {
        perform {}
    }

    func log(for day: DayKey, ordering: TaskOrdering = .time) -> DayLog {
        DayLogBuilder.log(for: day, tasks: tasks, today: today, now: clock(), ordering: ordering)
    }

    func task(_ id: UUID) -> DailyTask? {
        tasks.first { $0.id == id }
    }

    // MARK: التعديل

    @discardableResult
    func add(_ draft: TaskDraft) -> Bool {
        guard draft.isValid else { return false }
        return perform { _ = try repository.add(draft, now: clock()) }
    }

    @discardableResult
    func update(_ id: UUID, with draft: TaskDraft) -> Bool {
        guard draft.isValid else { return false }
        return perform { try repository.update(id, with: draft) }
    }

    func setCompleted(_ id: UUID, _ isCompleted: Bool) {
        let now = clock()
        perform { try repository.setCompleted(id, isCompleted, today: DayKey(now), now: now) }
    }

    func delete(_ id: UUID) {
        guard let task = task(id) else { return }
        if perform({ try repository.delete(id, today: today) }) {
            lastDeletion = UndoableDeletion(task: task)
        }
    }

    func undoDeletion() {
        guard let deletion = lastDeletion else { return }
        lastDeletion = nil
        perform { try repository.restore(deletion.task) }
    }

    func dismissUndo(_ deletion: UndoableDeletion) {
        if lastDeletion == deletion { lastDeletion = nil }
    }

    func reorder(_ ids: [UUID]) {
        perform { try repository.reorder(ids) }
    }

    @discardableResult
    private func perform(_ change: () throws -> Void) -> Bool {
        var succeeded = true
        do {
            try change()
        } catch {
            succeeded = false
            errorMessage = "تعذّر حفظ التغيير. بياناتك السابقة كما هي، ويمكن إعادة المحاولة."
        }
        let now = clock()
        today = DayKey(now)
        do {
            try repository.rollOver(today: today, now: now)
            tasks = try repository.fetchAll()
        } catch {
            succeeded = false
            errorMessage = "تعذّرت قراءة المهام. إغلاق التطبيق وفتحه من جديد قد يحل المشكلة."
        }
        reminders?.sync(tasks: tasks, today: today, now: now)
        reloadWidgets()
        return succeeded
    }
}
