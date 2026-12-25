import XCTest
@testable import Daily

final class PresentationTests: XCTestCase {
    private let day = DayKey(year: 2026, month: 12, day: 25)
    private let arabic = ArabicText(digits: .arabic)
    private let western = ArabicText(digits: .western)

    func testArabicPlurals() {
        XCTAssertEqual(arabic.tasks(1), "مهمة واحدة")
        XCTAssertEqual(arabic.tasks(2), "مهمتان")
        XCTAssertEqual(arabic.tasks(3), "٣ مهام")
        XCTAssertEqual(arabic.tasks(11), "١١ مهمة")
        XCTAssertEqual(arabic.tasks(103), "١٠٣ مهام")
        XCTAssertEqual(arabic.days(11), "١١ يوماً")
        XCTAssertEqual(arabic.days(100), "١٠٠ يوم")
        XCTAssertEqual(arabic.remaining(2), "بقيت مهمتان")
    }

    func testDatesAndTimes() {
        XCTAssertEqual(arabic.fullDate(day), "الجمعة، ٢٥ ديسمبر")
        XCTAssertEqual(western.fullDate(day), "الجمعة، 25 ديسمبر")
        XCTAssertEqual(arabic.percent(28), "\u{200F}٢٨٪")
        XCTAssertEqual(western.percent(28), "28%")
        XCTAssertEqual(arabic.time(minutes: 0), "١٢:٠٠ ص")
        XCTAssertEqual(western.time(minutes: 13 * 60 + 5), "1:05 م")
        XCTAssertEqual(arabic.relativeDate(day.adding(days: -1), today: day), "أمس")
    }

    /// اليوم الفارغ يرحّب ولا يلوم، ولا يدعو إلى إضافة مهمة في الماضي.
    func testEmptyDayCopy() {
        let today = EmptyDayCopy.make(for: day, today: day)
        let past = EmptyDayCopy.make(for: day.adding(days: -1), today: day)
        let future = EmptyDayCopy.make(for: day.adding(days: 1), today: day)
        XCTAssertNotNil(today.action)
        XCTAssertNotNil(future.action)
        XCTAssertNil(past.action)
        for offset in 0..<31 {
            let copy = EmptyDayCopy.make(for: day.adding(days: offset), today: day.adding(days: offset))
            for word in ["لم ", "٠", "0", "لا مهام", "فشل"] {
                XCTAssertFalse((copy.title + copy.message).contains(word))
            }
        }
    }

    func testPercentReachesHundredOnlyWhenAllDone() {
        let entries = (0..<300).map { index in
            DayLog.Entry(
                task: DailyTask(title: "\(index)", scheduledDay: day, originalDay: day),
                status: index == 0 ? .pending : .completed
            )
        }
        let log = DayLog(day: day, entries: entries)
        XCTAssertEqual(log.percent, 99)
        XCTAssertEqual(log.pills(limit: 28).count, 28)
        XCTAssertNotEqual(log.pills(limit: 28).last, .done)
    }

    func testOrderingByTimeThenPriority() {
        func make(_ title: String, _ minutes: Int?, _ priority: TaskPriority, _ order: Double) -> DailyTask {
            DailyTask(title: title, scheduledDay: day, scheduledMinutes: minutes, priority: priority, originalDay: day, sortOrder: order)
        }
        let tasks = [make("أ", nil, .normal, 1), make("ب", 600, .normal, 2), make("ج", nil, .high, 3), make("د", 480, .normal, 4)]
        XCTAssertEqual(tasks.sorted(by: TaskOrdering.time.sort).map(\.title), ["د", "ب", "ج", "أ"])
        XCTAssertEqual(tasks.sorted(by: TaskOrdering.manual.sort).map(\.title), ["أ", "ب", "ج", "د"])
    }

    func testReminderPlanSkipsPastAndCompleted() {
        var timed = DailyTask(title: "أ", scheduledDay: day, scheduledMinutes: 600, originalDay: day)
        let plans = ReminderPlan.make(tasks: [timed], today: day, nowMinutes: 660, lead: 10)
        XCTAssertEqual(plans.map(\.day), [day.adding(days: 1), day.adding(days: 2)])
        XCTAssertEqual(plans.first?.minutes, 590)
        timed.isCompleted = true
        XCTAssertTrue(ReminderPlan.make(tasks: [timed], today: day, nowMinutes: 0, lead: 0).isEmpty)
    }
}
