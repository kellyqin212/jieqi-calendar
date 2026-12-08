import XCTest

/// 在模拟器里点月历上的一天，确认能打开这一天，并且左右滑动会换日。
final class MonthDayUITests: XCTestCase {
    func testTappingAMonthDayOpensItAndSwipeChangesTheDay() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-06-21"]
        app.launch()
        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            // The simulator sometimes drops the first launch before the tab bar appears.
            app.terminate()
            app.launch()
        }
        XCTAssertTrue(monthTab.waitForExistence(timeout: 10))
        monthTab.tap()

        let title = app.staticTexts["month-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "2026年6月")
        XCTAssertFalse(title.label.contains(","))

        let day = app.buttons["month-day-2026-6-21"]
        XCTAssertTrue(day.waitForExistence(timeout: 5))
        day.tap()

        XCTAssertTrue(app.staticTexts["2026年6月21日"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["农历五月初七"].exists)
        XCTAssertTrue(app.staticTexts["丙午年 甲午月 丙寅日 · 马"].exists)
        XCTAssertFalse(app.staticTexts["2,026年6月21日"].exists)

        drag(app, forward: false)
        XCTAssertTrue(app.staticTexts["2026年6月20日"].waitForExistence(timeout: 5))
        app.buttons["back-to-today"].tap()
        XCTAssertTrue(app.staticTexts["2026年6月21日"].waitForExistence(timeout: 5))

        drag(app, forward: true)
        XCTAssertTrue(app.staticTexts["2026年6月22日"].waitForExistence(timeout: 5))
        app.buttons["back-to-today"].tap()
        XCTAssertTrue(app.staticTexts["2026年6月21日"].waitForExistence(timeout: 5))

        app.buttons["返回月历"].tap()
        XCTAssertTrue(app.buttons["month-day-2026-6-21"].waitForExistence(timeout: 5))
    }

    func testDarkSystemAppearanceStillShowsTheRicePaperPages() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-12-05"]
        XCUIDevice.shared.appearance = .dark
        defer { XCUIDevice.shared.appearance = .light }
        app.launch()

        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            app.terminate()
            app.launch()
        }
        XCTAssertTrue(app.staticTexts["2026年12月5日"].waitForExistence(timeout: 10))
        let until = app.buttons["until-next-term"]
        XCTAssertTrue(until.waitForExistence(timeout: 5))
        XCTAssertTrue(until.label.contains("大雪"))

        monthTab.tap()
        let title = app.staticTexts["month-title"]
        XCTAssertTrue(title.waitForExistence(timeout: 5))
        XCTAssertEqual(title.label, "2026年12月")
    }

    /// 在屏幕中部横拖，避开顶上的返回和底下的标签栏。向左是下一天。
    private func drag(_ app: XCUIApplication, forward: Bool) {
        let startX: CGFloat = forward ? 0.82 : 0.18
        let endX: CGFloat = forward ? 0.12 : 0.88
        let start = app.coordinate(withNormalizedOffset: CGVector(dx: startX, dy: 0.45))
        let end = app.coordinate(withNormalizedOffset: CGVector(dx: endX, dy: 0.45))
        start.press(forDuration: 0.05, thenDragTo: end)
    }
}
