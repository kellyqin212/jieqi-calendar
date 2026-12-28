import XCTest
import JieqiCore

final class HolidayRegionTests: XCTestCase {
    func testSystemRegionIdentifiersMapToTheSupportedTables() {
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "CN"), .mainland)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "cn"), .mainland)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "HK"), .hongKong)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "TW"), .taiwan)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "US"), .unitedStates)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "SG"), .singapore)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "JP"), .none)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: "GB"), .none)
        XCTAssertEqual(HolidayRegionResolver.region(forSystemIdentifier: nil), .none)
    }

    func testAutomaticFollowsTheSystemAndManualChoiceOverridesIt() {
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .automatic, systemIdentifier: "HK"),
            .hongKong
        )
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .automatic, systemIdentifier: "FR"),
            .none
        )
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .mainland, systemIdentifier: "US"),
            .mainland
        )
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .taiwan, systemIdentifier: "CN"),
            .taiwan
        )
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .unitedStates, systemIdentifier: "SG"),
            .unitedStates
        )
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .singapore, systemIdentifier: "HK"),
            .singapore
        )
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .hidden, systemIdentifier: "CN"),
            .none
        )
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .hongKong, systemIdentifier: nil),
            .hongKong
        )
    }

    func testLocaleRegionIdentifierIsReadWithoutLocationPermission() {
        let china = Locale(identifier: "zh_CN")
        XCTAssertEqual(HolidayRegionResolver.systemRegionIdentifier(locale: china), "CN")
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .automatic, locale: china),
            .mainland
        )

        let japan = Locale(identifier: "ja_JP")
        XCTAssertEqual(HolidayRegionResolver.resolve(preference: .automatic, locale: japan), .none)
        XCTAssertEqual(
            HolidayRegionResolver.resolve(preference: .hidden, locale: china),
            .none
        )
    }

    func testMainlandMakeupDaysStayWorkdaysAndDoNotLeakIntoOtherRegions() {
        let makeup = Almanac.day(year: 2026, month: 1, day: 4)
        XCTAssertEqual(OfficialHolidays.duty(on: makeup, region: .mainland), .makeupWorkday)
        XCTAssertEqual(OfficialHolidays.duty(on: makeup, region: .hongKong), .restDay)
        XCTAssertEqual(OfficialHolidays.duty(on: makeup, region: .none), .restDay)

        let nationalDay = Almanac.day(year: 2026, month: 10, day: 1)
        XCTAssertEqual(OfficialHolidays.duty(on: nationalDay, region: .mainland).holidayName, "国庆节")
        XCTAssertEqual(OfficialHolidays.duty(on: nationalDay, region: .hongKong).holidayName, "国庆日")
        XCTAssertNil(OfficialHolidays.duty(on: nationalDay, region: .none).holidayName)
        XCTAssertEqual(OfficialHolidays.duty(on: nationalDay, region: .none), .workday)
    }

    func testHongKongTaiwanUnitedStatesAndSingaporeHolidays() {
        assertHoliday(2025, 7, 1, region: .hongKong, named: "香港特别行政区成立纪念日")
        assertHoliday(2026, 4, 6, region: .hongKong, named: "清明节翌日")
        assertHoliday(2027, 2, 9, region: .hongKong, named: "农历年初四")
        XCTAssertTrue(OfficialHolidays.yearPlan(2026, region: .hongKong)?.makeupWorkdays.isEmpty ?? false)

        assertHoliday(2025, 2, 28, region: .taiwan, named: "和平纪念日")
        XCTAssertEqual(
            OfficialHolidays.duty(on: Almanac.day(year: 2025, month: 2, day: 8), region: .taiwan),
            .makeupWorkday
        )
        assertHoliday(2026, 2, 20, region: .taiwan, named: "补假")
        assertHoliday(2026, 10, 26, region: .taiwan, named: "补假")
        assertHoliday(2027, 12, 31, region: .taiwan, named: "补假")
        XCTAssertTrue(OfficialHolidays.yearPlan(2026, region: .taiwan)?.makeupWorkdays.isEmpty ?? false)
        XCTAssertTrue(OfficialHolidays.yearPlan(2027, region: .taiwan)?.makeupWorkdays.isEmpty ?? false)

        assertHoliday(2025, 11, 27, region: .unitedStates, named: "感恩节")
        assertHoliday(2026, 7, 3, region: .unitedStates, named: "独立日观察日")
        assertHoliday(2026, 7, 4, region: .unitedStates, named: "独立日")
        assertHoliday(2027, 6, 18, region: .unitedStates, named: "六月节观察日")
        assertHoliday(2027, 7, 5, region: .unitedStates, named: "独立日观察日")
        assertHoliday(2027, 12, 24, region: .unitedStates, named: "圣诞节观察日")
        assertHoliday(2027, 12, 31, region: .unitedStates, named: "元旦观察日")
        XCTAssertTrue(OfficialHolidays.yearPlan(2025, region: .unitedStates)?.makeupWorkdays.isEmpty ?? false)

        assertHoliday(2025, 5, 3, region: .singapore, named: "投票日")
        assertHoliday(2026, 6, 1, region: .singapore, named: "卫塞节补假")
        assertHoliday(2026, 8, 10, region: .singapore, named: "国庆日补假")
        assertHoliday(2026, 11, 9, region: .singapore, named: "屠妖节补假")
        assertHoliday(2027, 2, 8, region: .singapore, named: "农历新年补假")
        XCTAssertTrue(OfficialHolidays.yearPlan(2027, region: .singapore)?.makeupWorkdays.isEmpty ?? false)
    }

    func testCompactRegionTitlesMatchTheMonthSwitcher() {
        XCTAssertEqual(HolidayRegion.mainland.compactTitle, "中国大陆")
        XCTAssertEqual(HolidayRegion.hongKong.compactTitle, "中国香港")
        XCTAssertEqual(HolidayRegion.taiwan.compactTitle, "中国台湾")
        XCTAssertEqual(HolidayRegion.unitedStates.compactTitle, "美国")
        XCTAssertEqual(HolidayRegion.singapore.compactTitle, "新加坡")
        XCTAssertEqual(HolidayRegion.none.compactTitle, "不显示假日")
        XCTAssertEqual(HolidayRegion.none.title, "不显示法定节假日")
        XCTAssertEqual(HolidayRegionPreference.automatic.title, "自动（跟随系统）")
    }

    func testMainland2027DoesNotPickUpChristmasFromOtherRegions() {
        let christmas = Almanac.day(year: 2027, month: 12, day: 25)
        XCTAssertEqual(christmas.weekday, 7)
        XCTAssertEqual(OfficialHolidays.duty(on: christmas, region: .mainland), .restDay)
        XCTAssertNil(OfficialHolidays.duty(on: christmas, region: .mainland).holidayName)
        XCTAssertNil(OfficialHolidays.duty(on: christmas, region: .mainland).badge)
        XCTAssertEqual(OfficialHolidays.duty(on: christmas, region: .unitedStates).holidayName, "圣诞节")
        XCTAssertEqual(OfficialHolidays.duty(on: christmas, region: .hongKong).holidayName, "圣诞节")
        XCTAssertEqual(OfficialHolidays.duty(on: christmas, region: .singapore).holidayName, "圣诞节")

        XCTAssertEqual(OfficialHolidays.yearPlan(2027, region: .mainland)?.document, "国办发明电〔2026〕10号")
        XCTAssertEqual(
            OfficialHolidays.duty(on: Almanac.day(year: 2027, month: 1, day: 1), region: .mainland).holidayName,
            "元旦"
        )
        XCTAssertEqual(
            OfficialHolidays.duty(on: Almanac.day(year: 2027, month: 2, day: 5), region: .mainland).holidayName,
            "春节"
        )
        XCTAssertEqual(
            OfficialHolidays.duty(on: Almanac.day(year: 2027, month: 1, day: 31), region: .mainland),
            .makeupWorkday
        )
        XCTAssertEqual(
            OfficialHolidays.duty(on: Almanac.day(year: 2027, month: 10, day: 9), region: .mainland),
            .makeupWorkday
        )
    }

    func testHiddenRegionNeverMarksOfficialBadges() {
        let spring = Almanac.day(year: 2026, month: 2, day: 17)
        XCTAssertEqual(OfficialHolidays.duty(on: spring, region: .mainland).badge, "休")
        XCTAssertNil(OfficialHolidays.duty(on: spring, region: .none).badge)
        XCTAssertEqual(OfficialHolidays.duty(on: spring, region: .none), .workday)
    }

    private func assertHoliday(
        _ year: Int,
        _ month: Int,
        _ day: Int,
        region: HolidayRegion,
        named: String,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let detail = Almanac.day(year: year, month: month, day: day)
        XCTAssertEqual(
            OfficialHolidays.duty(on: detail, region: region),
            .officialHoliday(named),
            file: file,
            line: line
        )
        XCTAssertEqual(OfficialHolidays.duty(on: detail, region: region).badge, "休", file: file, line: line)
        XCTAssertTrue(OfficialHolidays.duty(on: detail, region: region).isRest, file: file, line: line)
    }
}
