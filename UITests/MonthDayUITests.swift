import XCTest

/// 在模拟器里点月历上的一天，确认能打开这一天，并且左右滑动会换日。
final class MonthDayUITests: XCTestCase {
    func testTappingAMonthDayOpensItAndSwipeChangesTheDay() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-06-21"]
        launch(app)
        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            // The simulator sometimes drops the first launch before the tab bar appears.
            launch(app)
        }
        XCTAssertTrue(monthTab.waitForExistence(timeout: 10))
        monthTab.tap()

        let year = app.buttons["month-year-menu"]
        let month = app.buttons["month-month-menu"]
        XCTAssertTrue(year.waitForExistence(timeout: 5))
        XCTAssertEqual(year.label, "2026年")
        XCTAssertEqual(month.label, "6月")
        XCTAssertFalse(year.label.contains(","))
        XCTAssertFalse(app.buttons["month-back-to-today"].exists)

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
        launch(app)

        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            launch(app)
        }
        XCTAssertTrue(app.staticTexts["2026年12月5日"].waitForExistence(timeout: 10))
        let until = app.buttons["until-next-term"]
        XCTAssertTrue(until.waitForExistence(timeout: 5))
        XCTAssertTrue(until.label.contains("大雪"))

        monthTab.tap()
        let year = app.buttons["month-year-menu"]
        XCTAssertTrue(year.waitForExistence(timeout: 5))
        XCTAssertEqual(year.label, "2026年")
        XCTAssertEqual(app.buttons["month-month-menu"].label, "12月")
        XCTAssertFalse(app.buttons["month-back-to-today"].exists)
    }

    func testYearAndMonthMenusJumpWithoutPaging() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-06-21"]
        launch(app)
        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            launch(app)
        }
        XCTAssertTrue(monthTab.waitForExistence(timeout: 10))
        monthTab.tap()

        let yearMenu = app.buttons["month-year-menu"]
        XCTAssertTrue(yearMenu.waitForExistence(timeout: 5))
        yearMenu.tap()
        let currentYear = app.buttons["year-option-2026"]
        XCTAssertTrue(currentYear.waitForExistence(timeout: 5))
        app.buttons["year-option-2027"].tap()
        XCTAssertEqual(yearMenu.label, "2027年")
        XCTAssertEqual(app.buttons["month-month-menu"].label, "6月")
        let back = app.buttons["month-back-to-today"]
        XCTAssertTrue(back.waitForExistence(timeout: 3))

        app.buttons["month-month-menu"].tap()
        let august = app.buttons["month-option-8"]
        XCTAssertTrue(august.waitForExistence(timeout: 5))
        august.tap()
        XCTAssertEqual(yearMenu.label, "2027年")
        XCTAssertEqual(app.buttons["month-month-menu"].label, "8月")

        app.buttons["下个月"].tap()
        XCTAssertEqual(app.buttons["month-month-menu"].label, "9月")
        app.buttons["上个月"].tap()
        XCTAssertEqual(app.buttons["month-month-menu"].label, "8月")

        back.tap()
        XCTAssertEqual(yearMenu.label, "2026年")
        XCTAssertEqual(app.buttons["month-month-menu"].label, "6月")
        XCTAssertFalse(app.buttons["month-back-to-today"].exists)
    }

    func testMonthHolidayRegionMenuSwitchesTheResolvedRegion() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-06-21"]
        launch(app)
        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            launch(app)
        }
        XCTAssertTrue(monthTab.waitForExistence(timeout: 10))
        monthTab.tap()

        let regionMenu = app.buttons["month-holiday-region-menu"]
        XCTAssertTrue(regionMenu.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["month-year-menu"].exists)
        XCTAssertTrue(app.buttons["month-day-2026-6-21"].exists)

        regionMenu.tap()
        let mainland = app.buttons["month-holiday-region-mainland"]
        let automatic = app.buttons["month-holiday-region-automatic"]
        XCTAssertTrue(automatic.waitForExistence(timeout: 5) || app.buttons["自动（跟随系统 · 当前：中国大陆）"].waitForExistence(timeout: 2))
        if mainland.waitForExistence(timeout: 3) {
            mainland.tap()
        } else {
            app.buttons["中国大陆"].tap()
        }
        XCTAssertTrue(regionMenu.waitForExistence(timeout: 5))
        XCTAssertTrue(regionMenu.label.contains("中国大陆"))

        app.buttons["month-year-menu"].tap()
        XCTAssertTrue(app.buttons["year-option-2027"].waitForExistence(timeout: 5))
        app.buttons["year-option-2027"].tap()
        XCTAssertEqual(app.buttons["month-month-menu"].label, "6月")
        // 月份菜单高度只露出前几个月，10 月要先滑列表。这里改用下个月按钮翻到十月。
        for _ in 0..<4 {
            app.buttons["下个月"].tap()
        }
        XCTAssertEqual(app.buttons["month-month-menu"].label, "10月")

        let nationalDay = app.buttons["month-day-2027-10-1"]
        XCTAssertTrue(nationalDay.waitForExistence(timeout: 5))
        XCTAssertTrue(nationalDay.label.contains("法定节假日国庆节"))
        XCTAssertFalse(nationalDay.label.contains("圣诞节"))
        nationalDay.tap()
        XCTAssertTrue(app.staticTexts["法定节假日 · 国庆节"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["圣诞节"].exists)
        app.buttons["返回月历"].tap()

        regionMenu.tap()
        if app.buttons["month-holiday-region-hidden"].waitForExistence(timeout: 3) {
            app.buttons["month-holiday-region-hidden"].tap()
        } else {
            app.buttons["不显示法定节假日"].tap()
        }
        XCTAssertTrue(regionMenu.label.contains("不显示假日"))

        regionMenu.tap()
        if app.buttons["month-holiday-region-automatic"].waitForExistence(timeout: 3) {
            app.buttons["month-holiday-region-automatic"].tap()
        } else {
            app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "自动（跟随系统")).firstMatch.tap()
        }
    }

    func testNoteEditorOffersAlarmAndNotificationReminderStyles() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-06-21"]
        launch(app)
        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            launch(app)
        }
        XCTAssertTrue(monthTab.waitForExistence(timeout: 10))
        monthTab.tap()

        let add = app.buttons["note-add"]
        XCTAssertTrue(add.waitForExistence(timeout: 5))
        add.tap()
        let toggle = app.switches["note-reminder-toggle"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 5))
        toggle.tap()
        XCTAssertTrue(app.buttons["闹钟提醒"].waitForExistence(timeout: 5) || app.segmentedControls["note-reminder-style"].waitForExistence(timeout: 2))
        XCTAssertTrue(app.buttons["普通通知"].exists || app.segmentedControls.buttons["普通通知"].exists)
        let alarmNote = app.staticTexts["note-reminder-alarm-note"]
        XCTAssertTrue(
            alarmNote.waitForExistence(timeout: 5)
                || app.staticTexts["到点后以系统闹钟响铃，静音或专注模式下也能提醒"].waitForExistence(timeout: 2)
                || app.staticTexts["当前系统版本不支持系统闹钟，将改用高优先级时效性通知"].waitForExistence(timeout: 2)
        )
        app.buttons["普通通知"].tap()
        XCTAssertFalse(app.staticTexts["note-reminder-alarm-note"].exists)
        app.buttons["取消"].tap()
    }

    func testTappingAnAdjacentMonthDaySwitchesTheMonth() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-06-21"]
        launch(app)
        let monthTab = app.tabBars.buttons["月历"]
        if !monthTab.waitForExistence(timeout: 8) {
            launch(app)
        }
        XCTAssertTrue(monthTab.waitForExistence(timeout: 10))
        monthTab.tap()

        app.buttons["month-month-menu"].tap()
        XCTAssertTrue(app.buttons["month-option-8"].waitForExistence(timeout: 5))
        app.buttons["month-option-8"].tap()
        XCTAssertEqual(app.buttons["month-month-menu"].label, "8月")

        let padding = app.buttons["month-day-2026-7-27"]
        XCTAssertTrue(padding.waitForExistence(timeout: 5))
        padding.tap()
        XCTAssertEqual(app.buttons["month-month-menu"].label, "7月")
        XCTAssertTrue(app.buttons["month-day-2026-7-27"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["2026年7月27日"].exists)
    }

    func testTermDayIntroOpensAndIntervalDayHasNone() {
        let app = XCUIApplication()
        app.launchArguments = ["-fixed-date", "2026-02-04"]
        launch(app)
        let intro = app.buttons["day-intro"]
        if !intro.waitForExistence(timeout: 8) {
            launch(app)
        }
        XCTAssertTrue(intro.waitForExistence(timeout: 10))
        XCTAssertTrue(intro.label.contains("展开"))
        intro.tap()
        let detail = app.staticTexts["intro-detail"]
        XCTAssertTrue(detail.waitForExistence(timeout: 5))
        XCTAssertTrue(detail.label.contains("东风解冻"))

        app.launchArguments = ["-fixed-date", "2026-12-05"]
        launch(app)
        XCTAssertTrue(app.staticTexts["2026年12月5日"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["day-intro"].exists)
    }

    /// 启动应用。若模拟器没有把进程拉到前台，再启动一次。
    private func launch(_ app: XCUIApplication) {
        app.launch()
        if !app.wait(for: .runningForeground, timeout: 6) {
            app.launch()
        }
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
