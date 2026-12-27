import XCTest
import JieqiCore

final class MonthGridTests: XCTestCase {
    func testJune2026FillsTheTrailingWeekWithoutLeadingDays() {
        let page = Almanac.month(year: 2026, month: 6)
        XCTAssertEqual(page.leadingBlanks, 0)
        XCTAssertEqual(page.trailingBlanks, 5)
        XCTAssertEqual(page.days.count, 30)
        XCTAssertEqual(page.cells.count, 35)
        XCTAssertEqual(page.cells.count % 7, 0)
        XCTAssertTrue(page.cells.prefix(30).allSatisfy(\.inMonth))
        XCTAssertEqual(page.cells[30].day.date, CivilDate(year: 2026, month: 7, day: 1))
        XCTAssertFalse(page.cells[30].inMonth)
        XCTAssertEqual(page.cells.last?.day.date, CivilDate(year: 2026, month: 7, day: 5))
    }

    func testAugust2026PadsBothThePreviousAndNextMonth() {
        let page = Almanac.month(year: 2026, month: 8)
        XCTAssertEqual(page.leadingBlanks, 5)
        XCTAssertEqual(page.days.count, 31)
        XCTAssertEqual(page.cells.count % 7, 0)
        XCTAssertEqual(page.cells.first?.day.date, CivilDate(year: 2026, month: 7, day: 27))
        XCTAssertFalse(page.cells.first?.inMonth ?? true)
        XCTAssertEqual(page.cells[5].day.date, CivilDate(year: 2026, month: 8, day: 1))
        XCTAssertTrue(page.cells[5].inMonth)
        XCTAssertEqual(page.cells.last?.inMonth, false)
        XCTAssertEqual(page.cells.filter(\.inMonth).count, 31)
        XCTAssertEqual(page.cells.filter { !$0.inMonth }.count, page.leadingBlanks + page.trailingBlanks)
    }

    func testJanuary1900AndDecember2100StillFillCompleteWeeks() {
        let january = Almanac.month(year: 1900, month: 1)
        XCTAssertEqual(january.leadingBlanks, 0)
        XCTAssertEqual(january.cells.count % 7, 0)
        XCTAssertEqual(january.cells.first?.day.date, CivilDate(year: 1900, month: 1, day: 1))
        XCTAssertEqual(january.cells.filter(\.inMonth).count, 31)

        let december = Almanac.month(year: 2100, month: 12)
        XCTAssertEqual(december.cells.count % 7, 0)
        XCTAssertEqual(december.days.count, 31)
        XCTAssertEqual(december.cells.filter(\.inMonth).count, 31)
        if december.trailingBlanks > 0 {
            XCTAssertEqual(december.cells.last?.day.date.year, 2101)
            XCTAssertEqual(december.cells.last?.inMonth, false)
        }
    }

    func testEverySupportedMonthKeepsARectangularGrid() {
        for year in [1900, 2025, 2026, 2027, 2035, 2100] {
            for month in 1...12 {
                let page = Almanac.month(year: year, month: month)
                XCTAssertEqual(page.cells.count % 7, 0, "\(year)-\(month)")
                XCTAssertEqual(page.cells.filter(\.inMonth).map(\.day.date), page.days.map(\.date))
                XCTAssertGreaterThanOrEqual(page.cells.count, page.days.count)
                XCTAssertLessThanOrEqual(page.leadingBlanks, 6)
                XCTAssertLessThanOrEqual(page.trailingBlanks, 6)
            }
        }
    }
}
