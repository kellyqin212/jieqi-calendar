import XCTest

/// 在模拟器里点月历上的一天，确认能打开这一天，并且左右滑动会换日。
final class MonthDayUITests: XCTestCase {
    func testTappingAMonthDayOpensItAndSwipeChangesTheDay() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-06-21"]
        app.launch()

        let monthTab = app.tabBars.buttons["月历"]
        XCTAssertTrue(monthTab.waitForExistence(timeout: 10))
        monthTab.tap()

        let title = app.staticTexts["month-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "2026年6月")
        XCTAssertFalse(title.label.contains(","))

        let day = app.buttons["month-day-2026-6-21"]
        XCTAssertTrue(day.waitForExistence(timeout: 5))
        day.tap()

        XCTAssertTrue(app.staticTexts["day-gregorian"].waitForExistence(timeout: 5))
        expectGregorian(app, "2026年6月21日")
        XCTAssertEqual(app.staticTexts["day-lunar"].label, "农历五月初七")
        XCTAssertEqual(app.staticTexts["day-ganzhi"].label, "丙午年 甲午月 丙寅日 · 马")
        XCTAssertFalse(app.staticTexts["day-gregorian"].label.contains(","))

        drag(app, forward: false)
        expectGregorian(app, "2026年6月20日")
        app.buttons["back-to-today"].tap()
        expectGregorian(app, "2026年6月21日")

        drag(app, forward: true)
        expectGregorian(app, "2026年6月22日")
        app.buttons["back-to-today"].tap()
        expectGregorian(app, "2026年6月21日")

        app.buttons["back-to-month"].tap()
        XCTAssertTrue(app.buttons["month-day-2026-6-21"].waitForExistence(timeout: 5))
    }

    /// 在屏幕中部横拖，避开顶上的返回和底下的标签栏。向左是下一天。
    private func drag(_ app: XCUIApplication, forward: Bool) {
        let startX: CGFloat = forward ? 0.82 : 0.18
        let endX: CGFloat = forward ? 0.12 : 0.88
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: startX, dy: 0.45))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: endX, dy: 0.45))
        start.press(forDuration: 0.05, thenDragTo: end)
    }

    private func expectGregorian(_ app: XCUIApplication, _ text: String) {
        let element = app.staticTexts["day-gregorian"]
        let matched = expectation(for: NSPredicate(format: "label == %@", text), evaluatedWith: element)
        wait(for: [matched], timeout: 5)
    }
}
