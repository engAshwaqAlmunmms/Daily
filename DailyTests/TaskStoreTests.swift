import SwiftData
import SwiftUI
import XCTest
@testable import Daily

/// التخزين الحقيقي بـ SwiftData، وما يراه التطبيق والـ Widget منه.
@MainActor
final class TaskStoreTests: XCTestCase {
    private var container: ModelContainer!
    private var now = DayKey(year: 2026, month: 12, day: 21).startDate().addingTimeInterval(10 * 3600)
    private var widgetReloads = 0
    private var today: DayKey { DayKey(now) }

    override func setUp() async throws {
        container = try SharedStore.makeContainer(inMemory: true)
    }

    private func makeStore() -> TaskStore {
        TaskStore(
            repository: TaskRepository(container: container),
            clock: { [unowned self] in now },
            reloadWidgets: { [unowned self] in widgetReloads += 1 }
        )
    }

    private func pass(days: Int) {
        now = now.addingTimeInterval(Double(days) * 24 * 3600)
    }

    func testAddAndCompleteReloadsWidget() throws {
        let store = makeStore()
        XCTAssertFalse(store.add(TaskDraft(title: "   ", day: today)))
        XCTAssertTrue(store.add(TaskDraft(title: " قراءة ", day: today)))
        let task = try XCTUnwrap(store.tasks.first)
        XCTAssertEqual(task.title, "قراءة")

        let before = widgetReloads
        store.setCompleted(task.id, true)
        XCTAssertGreaterThan(widgetReloads, before)
        XCTAssertTrue(store.log(for: today).isAllDone)
    }

    func testReopeningAfterDaysCarriesOnceWithoutDuplicates() throws {
        let first = makeStore()
        first.add(TaskDraft(title: "أ", day: today))
        first.add(TaskDraft(title: "ب", day: today))
        first.setCompleted(try XCTUnwrap(first.tasks.first { $0.title == "ب" }).id, true)
        let monday = today
        pass(days: 3)

        let reopened = makeStore()
        reopened.refresh()
        reopened.refresh()
        XCTAssertEqual(reopened.tasks.count, 2)
        XCTAssertEqual(reopened.log(for: today).entries.map(\.task.title), ["أ"])
        XCTAssertEqual(reopened.log(for: monday).completed.map(\.task.title), ["ب"])
        let records = try ModelContext(container).fetch(FetchDescriptor<CarryOverRecord>())
        XCTAssertEqual(records.count, 1)
    }

    /// الـ Widget يكمل المهمة من مستودع مستقل، والتطبيق يراها عند العودة إليه.
    func testCompletionFromWidgetAppearsInApp() throws {
        let store = makeStore()
        store.add(TaskDraft(title: "أ", day: today))
        let id = try XCTUnwrap(store.tasks.first).id
        try TaskRepository(container: container).setCompleted(id, true, today: today, now: now)
        store.refresh()
        XCTAssertTrue(try XCTUnwrap(store.task(id)).isCompleted)
    }

    func testAppAndWidgetRollingTogetherDoNotDuplicate() throws {
        makeStore().add(TaskDraft(title: "أ", day: today))
        pass(days: 1)
        let widget = TaskRepository(container: container)
        XCTAssertTrue(try widget.rollOver(today: today, now: now))
        XCTAssertFalse(try TaskRepository(container: container).rollOver(today: today, now: now))
        XCTAssertEqual(try widget.fetchAll().first?.carryOvers.count, 1)
    }

    func testDeletingCarriedTaskKeepsHistoryAndUndoRestoresIt() throws {
        let store = makeStore()
        store.add(TaskDraft(title: "أ", day: today))
        let monday = today
        pass(days: 1)
        store.refresh()
        let task = try XCTUnwrap(store.tasks.first)

        store.delete(task.id)
        XCTAssertTrue(store.log(for: today).isEmpty)
        XCTAssertEqual(store.log(for: monday).total, 1)

        store.undoDeletion()
        XCTAssertEqual(store.task(task.id), task)
    }

    func testDeletingFreshTaskRemovesItCompletely() throws {
        let store = makeStore()
        store.add(TaskDraft(title: "أ", day: today))
        let task = try XCTUnwrap(store.tasks.first)
        store.delete(task.id)
        XCTAssertTrue(store.tasks.isEmpty)
        store.undoDeletion()
        XCTAssertEqual(store.tasks, [task])
    }

    func testReschedulingKeepsOriginalDateOnlyAfterCarryOver() throws {
        let store = makeStore()
        store.add(TaskDraft(title: "أ", day: today))
        let id = try XCTUnwrap(store.tasks.first).id
        store.update(id, with: TaskDraft(title: "أ", day: today.adding(days: 1)))
        XCTAssertEqual(store.task(id)?.originalDay, today.adding(days: 1))

        let original = today.adding(days: 1)
        pass(days: 2)
        store.refresh()
        store.update(id, with: TaskDraft(title: "أ", day: today.adding(days: 5)))
        XCTAssertEqual(store.task(id)?.originalDay, original)
    }

    func testManualOrder() throws {
        let store = makeStore()
        ["أ", "ب", "ج"].forEach { store.add(TaskDraft(title: $0, day: today)) }
        let preferences = AppPreferences(defaults: try XCTUnwrap(UserDefaults(suiteName: "tests.order")))
        preferences.ordering = .manual
        let home = HomeViewModel(store: store, preferences: preferences)
        let ids = home.log.remaining.map(\.id)
        home.move(ids[2], onto: ids[0])
        XCTAssertEqual(home.log.remaining.map(\.task.title), ["ج", "أ", "ب"])
    }

    func testModelExposesRequiredFields() throws {
        let store = makeStore()
        store.add(TaskDraft(title: "أ", day: today, minutes: 570, priority: .high))
        let item = try XCTUnwrap(try ModelContext(container).fetch(FetchDescriptor<TaskItem>()).first)
        XCTAssertEqual(DayKey(item.scheduledDate), today)
        XCTAssertEqual(DayKey(item.originalDate), today)
        XCTAssertEqual(item.scheduledTime.map { ArabicText(digits: .western).time($0) }, "9:30 ص")
        XCTAssertEqual(item.priority, .high)
    }

    /// البيانات تبقى بعد إغلاق التطبيق: حاويتان متتاليتان على الملف نفسه.
    func testDataSurvivesRelaunch() throws {
        let url = FileManager.default.temporaryDirectory.appending(path: "\(UUID().uuidString).store")
        defer { try? FileManager.default.removeItem(at: url) }
        func open() throws -> TaskRepository {
            let schema = Schema([TaskItem.self, CarryOverRecord.self])
            return TaskRepository(container: try ModelContainer(
                for: schema, configurations: [ModelConfiguration(schema: schema, url: url)]
            ))
        }
        try open().add(TaskDraft(title: "باقية", day: today), now: now)
        XCTAssertEqual(try open().fetchAll().map(\.title), ["باقية"])
    }

    // MARK: اللغة والخطوط

    func testAppIsArabicAndRightToLeft() {
        XCTAssertEqual(Bundle.main.preferredLocalizations.first, "ar")
        XCTAssertEqual(Bundle.main.developmentLocalization, "ar")
        XCTAssertNotNil(UIFont(name: "Alexandria-Bold", size: 12))
        XCTAssertNotNil(UIFont(name: "IBMPlexSansArabic-Regular", size: 12))
    }

    // MARK: صور الـ Widgets

    func testRenderWidgets() throws {
        let repository = TaskRepository(container: container)
        try DemoData.seed(repository, now: now)
        let log = DayLogBuilder.log(for: today, tasks: try repository.fetchAll(), today: today, now: now)
        let full = TodayWidgetData(log: log, text: ArabicText(digits: .arabic))
        let empty = TodayWidgetData(log: DayLog(day: today, entries: []), text: ArabicText(digits: .arabic))

        for (name, data) in [("full", full), ("empty", empty)] {
            try render(SmallWidgetView(data: data), "small-\(name)", 158, 158, Palette.charcoal)
            try render(MediumWidgetView(data: data), "medium-\(name)", 338, 158, Palette.white)
            try render(LargeWidgetView(data: data), "large-\(name)", 338, 354, Palette.charcoal)
            try render(RectangularLockView(data: data).foregroundStyle(.white), "lock-\(name)", 192, 104, Palette.charcoal)
            try render(CircularLockView(data: data).foregroundStyle(.white), "circle-\(name)", 108, 108, Palette.charcoal)
        }
    }

    private func render<V: View>(_ view: V, _ name: String, _ width: CGFloat, _ height: CGFloat, _ background: Color) throws {
        let renderer = ImageRenderer(
            content: view
                .padding(16)
                .frame(width: width, height: height)
                .background(background)
                .environment(\.colorScheme, .dark)
                .arabicEnvironment(ArabicText(digits: .arabic))
        )
        renderer.scale = 3
        let attachment = XCTAttachment(image: try XCTUnwrap(renderer.uiImage))
        attachment.name = "widget-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
