import Foundation
import SwiftData

/// نقطة الوصول الوحيدة إلى قاعدة البيانات، للتطبيق والـ Widgets معاً.
///
/// كل عملية تستخدم `ModelContext` جديداً: الـ Widget يكتب من عملية (process) أخرى،
/// والسياق الطويل العمر قد يُظهر نسخة قديمة من المهمة بعد إكمالها من الشاشة الرئيسية.
struct TaskRepository {
    enum RepositoryError: Error {
        case taskNotFound
    }

    let container: ModelContainer

    static func shared() throws -> TaskRepository {
        TaskRepository(container: try SharedStore.container.get())
    }

    // MARK: القراءة

    func fetchAll() throws -> [DailyTask] {
        try snapshots(in: ModelContext(container))
    }

    private func snapshots(in context: ModelContext) throws -> [DailyTask] {
        let records = try context.fetch(FetchDescriptor<CarryOverRecord>())
        let grouped = Dictionary(grouping: records, by: { $0.taskID })
        return try context.fetch(FetchDescriptor<TaskItem>()).map { item in
            let carryOvers = (grouped[item.id] ?? [])
                .map { $0.carryOver }
                .sorted { $0.from < $1.from }
            return item.snapshot(carryOvers: carryOvers)
        }
    }

    // MARK: تجديد اليوم

    /// يُطبّق الترحيل ويحفظه إن لزم. آمن للاستدعاء في أي وقت وبأي تكرار.
    /// - Returns: صحيح إذا تغيّر شيء.
    @discardableResult
    func rollOver(today: DayKey, now: Date = Date()) throws -> Bool {
        let context = ModelContext(container)
        let outcome = DayRolloverEngine.roll(try snapshots(in: context), today: today, now: now)
        guard !outcome.changed.isEmpty else { return false }
        for task in outcome.changed {
            try write(task, in: context)
        }
        try context.save()
        return true
    }

    // MARK: الكتابة

    @discardableResult
    func add(_ draft: TaskDraft, now: Date = Date()) throws -> DailyTask {
        let context = ModelContext(container)
        let lastOrder = try context.fetch(FetchDescriptor<TaskItem>()).map { $0.sortOrder }.max() ?? 0
        let task = DailyTask(
            title: draft.trimmedTitle,
            details: draft.details.trimmingCharacters(in: .whitespacesAndNewlines),
            createdAt: now,
            scheduledDay: draft.day,
            scheduledMinutes: draft.minutes,
            priority: draft.priority,
            originalDay: draft.day,
            sortOrder: lastOrder + 1
        )
        context.insert(TaskItem(task))
        try context.save()
        return task
    }

    func update(_ id: UUID, with draft: TaskDraft) throws {
        try modify(id) { task in
            task.title = draft.trimmedTitle
            task.details = draft.details.trimmingCharacters(in: .whitespacesAndNewlines)
            task.scheduledMinutes = draft.minutes
            task.priority = draft.priority
            if task.scheduledDay != draft.day {
                task.scheduledDay = draft.day
                // تغيير موعد مهمة لم تُرحّل بعد هو تخطيط جديد. أما المرحّلة فتحتفظ بأصلها.
                if !task.isCarriedOver {
                    task.originalDay = draft.day
                }
            }
        }
    }

    func setCompleted(_ id: UUID, _ isCompleted: Bool, today: DayKey, now: Date = Date()) throws {
        try modify(id) { task in
            guard task.isCompleted != isCompleted else { return }
            task.isCompleted = isCompleted
            task.completedAt = isCompleted ? now : nil
            task.completedDay = isCompleted ? today : nil
        }
    }

    func reorder(_ ids: [UUID]) throws {
        let context = ModelContext(container)
        let items = Dictionary(
            uniqueKeysWithValues: try context.fetch(FetchDescriptor<TaskItem>()).map { ($0.id, $0) }
        )
        let moved = ids.compactMap { items[$0] }
        // تُوزّع القيم الموجودة نفسها، فلا يتأثر ترتيب مهام الأيام الأخرى.
        let slots = moved.map { $0.sortOrder }.sorted()
        for (item, slot) in zip(moved, slots) {
            item.sortOrder = slot
        }
        try context.save()
    }

    /// المهمة التي تركت أثراً في أيام سابقة تُؤرشف حتى لا يتغيّر سجل تلك الأيام،
    /// وما عداها يُحذف نهائياً.
    func delete(_ id: UUID, today: DayKey) throws {
        let context = ModelContext(container)
        guard let item = try item(id, in: context) else { throw RepositoryError.taskNotFound }
        let hasHistory = try !records(of: id, in: context).isEmpty
        if hasHistory {
            item.archivedDayValue = today.rawValue
        } else {
            context.delete(item)
        }
        try context.save()
    }

    /// للتراجع عن الحذف: يعيد المهمة كما كانت بالضبط.
    func restore(_ task: DailyTask) throws {
        let context = ModelContext(container)
        try write(task, in: context)
        try context.save()
    }

    // MARK: أدوات داخلية

    private func modify(_ id: UUID, _ change: (inout DailyTask) -> Void) throws {
        let context = ModelContext(container)
        guard let item = try item(id, in: context) else { throw RepositoryError.taskNotFound }
        var task = item.snapshot(carryOvers: try records(of: id, in: context).map { $0.carryOver })
        change(&task)
        item.apply(task)
        try context.save()
    }

    private func write(_ task: DailyTask, in context: ModelContext) throws {
        if let existing = try item(task.id, in: context) {
            existing.apply(task)
        } else {
            context.insert(TaskItem(task))
        }

        let existing = try records(of: task.id, in: context)
        var kept = Set<Int>()
        for record in existing {
            if let match = task.carryOvers.first(where: { $0.from.rawValue == record.fromDayValue }) {
                record.toDayValue = match.to.rawValue
                record.carriedAt = match.carriedAt
                kept.insert(record.fromDayValue)
            } else {
                context.delete(record)
            }
        }
        for carryOver in task.carryOvers where !kept.contains(carryOver.from.rawValue) {
            context.insert(CarryOverRecord(taskID: task.id, carryOver: carryOver))
        }
    }

    private func item(_ id: UUID, in context: ModelContext) throws -> TaskItem? {
        var descriptor = FetchDescriptor<TaskItem>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func records(of id: UUID, in context: ModelContext) throws -> [CarryOverRecord] {
        try context.fetch(FetchDescriptor<CarryOverRecord>(predicate: #Predicate { $0.taskID == id }))
    }
}
