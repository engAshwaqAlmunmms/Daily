import XCTest

final class DailyUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
    }

    private func launch(_ arguments: String...) {
        app.launchArguments = ["-uiTesting"] + arguments
        app.launch()
    }

    private func capture(_ name: String) {
        // انتظار انتهاء الحركة قبل التصوير.
        Thread.sleep(forTimeInterval: 1.6)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// النظام يحيط عنوان المهمة بمحارف اتجاه غير مرئية، فلا تصلح المطابقة الحرفية.
    private func button(startingWith prefix: String, containing title: String) -> XCUIElement {
        app.buttons.matching(
            NSPredicate(format: "label BEGINSWITH %@ AND label CONTAINS %@", prefix, title)
        ).firstMatch
    }

    private func tab(_ name: String) -> XCUIElement { app.buttons["tab-\(name)"] }

    /// الرئيسية في أقصى اليمين والإعدادات في أقصى اليسار، في كل شاشة.
    private func assertRightToLeft(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertGreaterThan(tab("home").frame.midX, app.buttons["add-task"].frame.midX, file: file, line: line)
        XCTAssertGreaterThan(app.buttons["add-task"].frame.midX, tab("settings").frame.midX, file: file, line: line)
    }

    func testEmptyDayThenAddThenComplete() {
        launch()
        XCTAssertTrue(app.buttons["add-task"].waitForExistence(timeout: 10))
        capture("01-empty-home")

        app.buttons["إضافة مهمة"].firstMatch.tap()
        let title = app.descendants(matching: .any)["title"].firstMatch
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["save"].isEnabled)
        title.tap()
        title.typeText("قراءة كتاب")
        capture("02-editor")
        app.buttons["save"].tap()

        let complete = button(startingWith: "إكمال", containing: "قراءة كتاب")
        XCTAssertTrue(complete.waitForExistence(timeout: 5))
        complete.tap()
        XCTAssertTrue(button(startingWith: "إلغاء إكمال", containing: "قراءة كتاب").waitForExistence(timeout: 5))
        capture("03-all-done")
    }

    func testEveryScreenIsRightToLeft() {
        launch("-seed")
        XCTAssertTrue(tab("home").waitForExistence(timeout: 20))
        for name in ["home", "calendar", "history", "settings"] {
            tab(name).tap()
            assertRightToLeft()
            capture("1-\(name)")
        }
    }

    func testCarriedTaskShowsItsJourney() {
        launch("-seed")
        let card = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "ممارسة الرياضة", "مرحّلة")).firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: 20))
        card.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "رُحّلت من")).firstMatch.waitForExistence(timeout: 5)
            || app.otherElements.matching(NSPredicate(format: "label CONTAINS %@", "رُحّلت من")).firstMatch.exists)
        capture("20-details")
    }

    func testLightMode() {
        launch("-seed", "-light")
        XCTAssertTrue(tab("home").waitForExistence(timeout: 20))
        capture("30-light-home")
        tab("history").tap()
        capture("31-light-history")
        tab("calendar").tap()
        capture("32-light-calendar")
    }
}
