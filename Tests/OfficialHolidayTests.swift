import XCTest
import JieqiCore

final class OfficialHolidayTests: XCTestCase {
    func testCoveredYearsMatchTheStateCouncilNotices() {
        XCTAssertEqual(OfficialHolidays.coveredYears, 2025...2027)
        XCTAssertEqual(OfficialHolidays.yearPlan(2025, region: .mainland)?.document, "国办发明电〔2024〕12号")
        XCTAssertEqual(OfficialHolidays.yearPlan(2026, region: .mainland)?.document, "国办发明电〔2025〕7号")
        XCTAssertEqual(OfficialHolidays.yearPlan(2027, region: .mainland)?.document, "国办发明电〔2026〕10号")
        XCTAssertNil(OfficialHolidays.yearPlan(2024, region: .mainland))
        XCTAssertNil(OfficialHolidays.yearPlan(2028, region: .mainland))
    }

    func testYear2025RestAndMakeupDays() {
        assertRest(2025, 1, 1, named: "元旦")
        assertWork(2025, 1, 2)
        assertMakeup(2025, 1, 26)
        assertRest(2025, 1, 28, named: "春节")
        assertRest(2025, 2, 4, named: "春节")
        assertMakeup(2025, 2, 8)
        assertRest(2025, 4, 4, named: "清明节")
        assertRest(2025, 4, 6, named: "清明节")
        assertMakeup(2025, 4, 27)
        assertRest(2025, 5, 1, named: "劳动节")
        assertRest(2025, 5, 5, named: "劳动节")
        assertRest(2025, 5, 31, named: "端午节")
        assertRest(2025, 6, 2, named: "端午节")
        assertMakeup(2025, 9, 28)
        assertRest(2025, 10, 1, named: "国庆节、中秋节")
        assertRest(2025, 10, 6, named: "国庆节、中秋节")
        assertRest(2025, 10, 8, named: "国庆节、中秋节")
        assertMakeup(2025, 10, 11)
        XCTAssertEqual(OfficialHolidays.yearPlan(2025, region: .mainland)?.restDays.count, 28)
        XCTAssertEqual(OfficialHolidays.yearPlan(2025, region: .mainland)?.makeupWorkdays.count, 5)
    }

    func testYear2026RestAndMakeupDays() {
        assertRest(2026, 1, 1, named: "元旦")
        assertRest(2026, 1, 3, named: "元旦")
        assertMakeup(2026, 1, 4)
        assertMakeup(2026, 2, 14)
        assertRest(2026, 2, 15, named: "春节")
        assertRest(2026, 2, 17, named: "春节")
        assertRest(2026, 2, 23, named: "春节")
        assertMakeup(2026, 2, 28)
        assertRest(2026, 4, 4, named: "清明节")
        assertRest(2026, 4, 6, named: "清明节")
        assertRest(2026, 5, 1, named: "劳动节")
        assertRest(2026, 5, 5, named: "劳动节")
        assertMakeup(2026, 5, 9)
        assertRest(2026, 6, 19, named: "端午节")
        assertRest(2026, 6, 21, named: "端午节")
        XCTAssertEqual(OfficialHolidays.duty(on: Almanac.day(year: 2026, month: 6, day: 21), region: .mainland).holidayName, "端午节")
        XCTAssertTrue(OfficialHolidays.duty(on: Almanac.day(year: 2026, month: 6, day: 21), region: .mainland).isRest)
        assertMakeup(2026, 9, 20)
        assertRest(2026, 9, 25, named: "中秋节")
        assertRest(2026, 9, 27, named: "中秋节")
        assertRest(2026, 10, 1, named: "国庆节")
        assertRest(2026, 10, 7, named: "国庆节")
        assertMakeup(2026, 10, 10)
        XCTAssertEqual(OfficialHolidays.yearPlan(2026, region: .mainland)?.restDays.count, 33)
        XCTAssertEqual(OfficialHolidays.yearPlan(2026, region: .mainland)?.makeupWorkdays.count, 6)
    }

    func testYear2027RestAndMakeupDays() {
        assertRest(2027, 1, 1, named: "元旦")
        assertRest(2027, 1, 3, named: "元旦")
        assertMakeup(2027, 1, 31)
        assertRest(2027, 2, 5, named: "春节")
        assertRest(2027, 2, 13, named: "春节")
        assertMakeup(2027, 2, 14)
        assertRest(2027, 4, 3, named: "清明节")
        assertRest(2027, 4, 5, named: "清明节")
        assertRest(2027, 5, 1, named: "劳动节")
        assertRest(2027, 5, 5, named: "劳动节")
        assertMakeup(2027, 5, 8)
        assertRest(2027, 6, 9, named: "端午节")
        assertWork(2027, 6, 10)
        assertRest(2027, 9, 15, named: "中秋节")
        assertMakeup(2027, 9, 26)
        assertRest(2027, 10, 1, named: "国庆节")
        assertRest(2027, 10, 7, named: "国庆节")
        assertMakeup(2027, 10, 9)
        XCTAssertEqual(OfficialHolidays.yearPlan(2027, region: .mainland)?.restDays.count, 29)
        XCTAssertEqual(OfficialHolidays.yearPlan(2027, region: .mainland)?.makeupWorkdays.count, 5)
    }

    func testWeekendAndWeekdayFallbackOutsideTheOfficialTables() {
        let saturday = Almanac.day(year: 2024, month: 6, day: 1)
        XCTAssertEqual(saturday.weekday, 7)
        XCTAssertEqual(OfficialHolidays.duty(on: saturday, region: .mainland), .restDay)
        XCTAssertTrue(OfficialHolidays.duty(on: saturday, region: .mainland).isRest)
        XCTAssertNil(OfficialHolidays.duty(on: saturday, region: .mainland).badge)

        let monday = Almanac.day(year: 2024, month: 6, day: 3)
        XCTAssertEqual(monday.weekday, 2)
        XCTAssertEqual(OfficialHolidays.duty(on: monday, region: .mainland), .workday)
        XCTAssertFalse(OfficialHolidays.duty(on: monday, region: .mainland).isRest)
    }

    func testMakeupDaysAreWeekendsAndDoNotOverlapRestDays() {
        for year in OfficialHolidays.coveredYears {
            let plan = OfficialHolidays.yearPlan(year, region: .mainland)!
            XCTAssertTrue(Set(plan.restDays.keys).isDisjoint(with: plan.makeupWorkdays), "\(year)")
            for date in plan.makeupWorkdays {
                let day = Almanac.day(year: date.year, month: date.month, day: date.day)
                XCTAssertTrue(OfficialHolidays.isWeekend(day.weekday), "\(date) should be a weekend makeup day")
                XCTAssertEqual(OfficialHolidays.duty(on: day, region: .mainland), .makeupWorkday)
                XCTAssertFalse(OfficialHolidays.duty(on: day, region: .mainland).isRest)
                XCTAssertEqual(OfficialHolidays.duty(on: day, region: .mainland).badge, "班")
            }
            for (date, name) in plan.restDays {
                let day = Almanac.day(year: date.year, month: date.month, day: date.day)
                XCTAssertEqual(OfficialHolidays.duty(on: day, region: .mainland), .officialHoliday(name))
                XCTAssertTrue(OfficialHolidays.duty(on: day, region: .mainland).isRest)
                XCTAssertEqual(OfficialHolidays.duty(on: day, region: .mainland).badge, "休")
            }
        }
    }

    func testOrdinaryWeekendInACoveredYearStaysARestDayWithoutAHolidayBadge() {
        let sunday = Almanac.day(year: 2026, month: 6, day: 7)
        XCTAssertEqual(sunday.weekday, 1)
        XCTAssertEqual(OfficialHolidays.duty(on: sunday, region: .mainland), .restDay)
        XCTAssertNil(OfficialHolidays.duty(on: sunday, region: .mainland).badge)
    }

    private func assertRest(_ year: Int, _ month: Int, _ day: Int, named: String, file: StaticString = #filePath, line: UInt = #line) {
        let detail = Almanac.day(year: year, month: month, day: day)
        XCTAssertEqual(OfficialHolidays.duty(on: detail, region: .mainland), .officialHoliday(named), file: file, line: line)
        XCTAssertTrue(OfficialHolidays.duty(on: detail, region: .mainland).isRest, file: file, line: line)
    }

    private func assertMakeup(_ year: Int, _ month: Int, _ day: Int, file: StaticString = #filePath, line: UInt = #line) {
        let detail = Almanac.day(year: year, month: month, day: day)
        XCTAssertEqual(OfficialHolidays.duty(on: detail, region: .mainland), .makeupWorkday, file: file, line: line)
        XCTAssertFalse(OfficialHolidays.duty(on: detail, region: .mainland).isRest, file: file, line: line)
    }

    private func assertWork(_ year: Int, _ month: Int, _ day: Int, file: StaticString = #filePath, line: UInt = #line) {
        let detail = Almanac.day(year: year, month: month, day: day)
        XCTAssertEqual(OfficialHolidays.duty(on: detail, region: .mainland), .workday, file: file, line: line)
    }
}
