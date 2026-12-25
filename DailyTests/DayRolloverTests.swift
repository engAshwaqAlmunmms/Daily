import XCTest
@testable import Daily

/// منطق الترحيل النقي. الاثنين هنا هو 21 ديسمبر 2026.
final class DayRolloverTests: XCTestCase {
    private let monday = DayKey(year: 2026, month: 12, day: 21)
    private var tuesday: DayKey { monday.adding(days: 1) }
    private var thursday: DayKey { monday.adding(days: 3) }
    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    private func task(_ title: String, on day: DayKey, doneOn: DayKey? = nil) -> DailyTask {
        DailyTask(
            title: title, scheduledDay: day, isCompleted: doneOn != nil,
            completedAt: doneOn.map { _ in now }, completedDay: doneOn, originalDay: day
        )
    }

    func testSpecExampleMondayToTuesday() {
        let tasks = [
            task("قراءة كتاب", on: monday, doneOn: monday),
            task("ممارسة الرياضة", on: monday),
            task("إنهاء مشروع", on: monday)
        ]
        let mondayLog = DayLogBuilder.log(for: monday, tasks: tasks, today: tuesday, now: now)
        let tuesdayLog = DayLogBuilder.log(for: tuesday, tasks: tasks, today: tuesday, now: now)

        XCTAssertEqual(mondayLog.completed.map(\.task.title), ["قراءة كتاب"])
        XCTAssertEqual(mondayLog.remaining.count, 2)
        XCTAssertEqual(mondayLog.percent, 33)
        XCTAssertEqual(Set(tuesdayLog.entries.map(\.task.title)), ["ممارسة الرياضة", "إنهاء مشروع"])
        XCTAssertTrue(tuesdayLog.entries.allSatisfy { $0.task.isCarriedOver && $0.status == .pending })
    }

    func testKeepsOriginalDateAndStampsCarryDate() {
        let rolled = DayRolloverEngine.roll(task("أ", on: monday), today: tuesday, now: now)
        XCTAssertEqual(rolled.originalDay, monday)
        XCTAssertEqual(rolled.scheduledDay, tuesday)
        XCTAssertEqual(rolled.lastCarriedOverAt, now)
        XCTAssertEqual(rolled.daysLate(on: tuesday), 1)
    }

    func testThreeDaysAwayMakesOneCarryOverAndFillsHistory() {
        let rolled = DayRolloverEngine.roll(task("أ", on: monday), today: thursday, now: now)
        XCTAssertEqual(rolled.carryOvers, [CarryOver(from: monday, to: thursday, carriedAt: now)])

        for offset in 0..<3 {
            let day = monday.adding(days: offset)
            let log = DayLogBuilder.log(for: day, tasks: [rolled], today: thursday, now: now)
            XCTAssertEqual(log.entries.map(\.status), [.carriedAway(to: day.adding(days: 1))])
        }
    }

    /// فتح التطبيق كل يوم أو بعد غياب يجب أن يعطي السجل نفسه.
    func testDailyOpeningMatchesAbsence() {
        let original = task("أ", on: monday)
        let away = DayRolloverEngine.roll(original, today: thursday, now: now)
        var daily = original
        for offset in 1...3 {
            daily = DayRolloverEngine.roll(daily, today: monday.adding(days: offset), now: now)
        }
        XCTAssertEqual(daily.scheduledDay, away.scheduledDay)
        XCTAssertEqual(daily.originalDay, away.originalDay)
        for offset in -1...4 {
            let day = monday.adding(days: offset)
            XCTAssertEqual(DayLogBuilder.status(of: daily, on: day), DayLogBuilder.status(of: away, on: day))
        }
    }

    func testRollingTwiceChangesNothing() {
        let once = DayRolloverEngine.roll([task("أ", on: monday)], today: tuesday, now: now).changed
        XCTAssertEqual(once.count, 1)
        XCTAssertTrue(DayRolloverEngine.roll(once, today: tuesday, now: now.addingTimeInterval(60)).changed.isEmpty)
    }

    func testCompletedAndFutureTasksStayPut() {
        let done = task("أ", on: monday, doneOn: monday)
        let future = task("ب", on: thursday)
        XCTAssertTrue(DayRolloverEngine.roll([done, future], today: tuesday, now: now).changed.isEmpty)
    }

    func testDateMovingBackwardsUndoesCarryOver() {
        let original = task("أ", on: monday)
        let rolled = DayRolloverEngine.roll(original, today: tuesday, now: now)
        XCTAssertEqual(DayRolloverEngine.roll(rolled, today: monday, now: now), original)

        let far = DayRolloverEngine.roll(original, today: thursday, now: now)
        let corrected = DayRolloverEngine.roll(far, today: tuesday, now: now)
        XCTAssertEqual(corrected.scheduledDay, tuesday)
        XCTAssertEqual(corrected.carryOvers, [CarryOver(from: monday, to: tuesday, carriedAt: now)])
    }

    func testUncompletingAnOldTaskBringsItToToday() {
        var old = task("أ", on: monday, doneOn: monday)
        old.isCompleted = false
        old.completedDay = nil
        XCTAssertEqual(DayRolloverEngine.roll(old, today: thursday, now: now).scheduledDay, thursday)
    }

    func testArchivedTaskStaysInOldDaysOnly() {
        var rolled = DayRolloverEngine.roll(task("أ", on: monday), today: tuesday, now: now)
        rolled.archivedDay = tuesday
        XCTAssertEqual(DayLogBuilder.log(for: monday, tasks: [rolled], today: thursday, now: now).total, 1)
        XCTAssertTrue(DayLogBuilder.log(for: tuesday, tasks: [rolled], today: thursday, now: now).isEmpty)
        XCTAssertTrue(DayLogBuilder.log(for: thursday, tasks: [rolled], today: thursday, now: now).isEmpty)
    }

    // MARK: المنطقة الزمنية

    func testSameInstantFallsOnDifferentDaysAcrossTimeZones() throws {
        var riyadh = Calendar(identifier: .gregorian)
        riyadh.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Riyadh"))
        var london = riyadh
        london.timeZone = try XCTUnwrap(TimeZone(identifier: "Europe/London"))
        // 00:30 الثلاثاء في الرياض = 21:30 الاثنين في لندن.
        let instant = tuesday.startDate(calendar: riyadh).addingTimeInterval(30 * 60)
        XCTAssertEqual(DayKey(instant, calendar: riyadh), tuesday)
        XCTAssertEqual(DayKey(instant, calendar: london), monday)

        let original = task("أ", on: monday)
        let inRiyadh = DayRolloverEngine.roll(original, today: DayKey(instant, calendar: riyadh), now: instant)
        XCTAssertEqual(inRiyadh.scheduledDay, tuesday)
        XCTAssertEqual(DayRolloverEngine.roll(inRiyadh, today: DayKey(instant, calendar: london), now: instant), original)
    }

    func testDayBoundaryIsExactlyMidnight() throws {
        var riyadh = Calendar(identifier: .gregorian)
        riyadh.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Riyadh"))
        let midnight = tuesday.startDate(calendar: riyadh)
        XCTAssertEqual(DayKey(midnight.addingTimeInterval(-1), calendar: riyadh), monday)
        XCTAssertEqual(DayKey(midnight, calendar: riyadh), tuesday)
    }

    func testDayMathAcrossDaylightSavingAndYearEnd() throws {
        XCTAssertEqual(DayKey(year: 2026, month: 12, day: 31).adding(days: 1), DayKey(year: 2027, month: 1, day: 1))
        XCTAssertEqual(DayKey(year: 2028, month: 2, day: 10).daysInMonth.count, 29)
        XCTAssertEqual(monday.weekday, 2)
        // في القاهرة يبدأ التوقيت الصيفي عند منتصف الليل، فلا وجود للساعة 00:00 ذلك اليوم.
        var cairo = Calendar(identifier: .gregorian)
        cairo.timeZone = try XCTUnwrap(TimeZone(identifier: "Africa/Cairo"))
        let springDay = DayKey(year: 2026, month: 4, day: 24)
        XCTAssertEqual(DayKey(springDay.startDate(calendar: cairo), calendar: cairo), springDay)
    }

    // MARK: Widget

    func testWidgetTimelineHasNextDayReadyAtMidnight() throws {
        var riyadh = Calendar(identifier: .gregorian)
        riyadh.timeZone = try XCTUnwrap(TimeZone(identifier: "Asia/Riyadh"))
        let evening = monday.startDate(calendar: riyadh).addingTimeInterval(22 * 3600)
        let tasks = [task("أ", on: monday), task("ب", on: monday, doneOn: monday), task("ج", on: tuesday)]
        let pages = TodayTimeline.pages(tasks: tasks, now: evening, ordering: .time, calendar: riyadh)

        XCTAssertEqual(pages.count, 4)
        XCTAssertEqual(pages[0].log.total, 2)
        XCTAssertEqual(pages[1].date, tuesday.startDate(calendar: riyadh))
        XCTAssertEqual(Set(pages[1].log.entries.map(\.task.title)), ["أ", "ج"])
        XCTAssertEqual(pages[2].log.total, 2)
    }
}
