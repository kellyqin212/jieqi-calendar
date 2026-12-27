import XCTest
import JieqiCore

final class AlmanacTests: XCTestCase {
    func testXiaZhi2026IsLunarFifthMonthSeventhDay() {
        let day = Almanac.day(year: 2026, month: 6, day: 21)
        XCTAssertEqual(day.todayTerm?.term, .xiazhi)
        XCTAssertEqual(day.currentTerm.term, .xiazhi)
        XCTAssertEqual(day.lunarMonth, 5)
        XCTAssertEqual(day.lunarDay, 7)
        XCTAssertEqual(day.lunarLine, "五月初七")
        XCTAssertEqual(day.ganZhiYear, "丙午")
        XCTAssertEqual(day.shengXiao, "马")
        XCTAssertEqual(day.weekdayText, "日")
        XCTAssertEqual(day.nextTerm.term, .xiaoshu)
        XCTAssertEqual(day.nextTerm.date, CivilDate(year: 2026, month: 7, day: 7))
        XCTAssertEqual(day.daysUntilNextTerm, 16)
        assertTime(day.currentTerm, hour: 16, minute: 25)
    }

    func testDayBeforeXiaZhiPointsAtTheComingTerm() {
        let day = Almanac.day(year: 2026, month: 6, day: 20)
        XCTAssertNil(day.todayTerm)
        XCTAssertEqual(day.currentTerm.term, .mangzhong)
        XCTAssertEqual(day.currentTerm.date, CivilDate(year: 2026, month: 6, day: 5))
        XCTAssertEqual(day.nextTerm.term, .xiazhi)
        XCTAssertEqual(day.nextTerm.date, CivilDate(year: 2026, month: 6, day: 21))
        XCTAssertEqual(day.daysUntilNextTerm, 1)
        XCTAssertEqual(day.daysSinceTerm, 15)
        XCTAssertNil(day.featuredFestival)
        XCTAssertFalse(day.presentsOwnPlate)
        XCTAssertEqual(day.heroTitle, "芒种后第 15 天 · 距夏至还有 1 天")
        XCTAssertEqual(day.illustrationPinyin, "")
    }

    func testLiChun2026IsStillThePreviousLunarYear() {
        let day = Almanac.day(year: 2026, month: 2, day: 4)
        XCTAssertEqual(day.todayTerm?.term, .lichun)
        XCTAssertEqual(day.lunarYear, 2025)
        XCTAssertEqual(day.lunarMonth, 12)
        XCTAssertEqual(day.lunarDay, 17)
        XCTAssertEqual(day.lunarLine, "腊月十七")
        XCTAssertEqual(day.ganZhiYear, "乙巳")
        XCTAssertEqual(day.shengXiao, "蛇")
        assertTime(day.currentTerm, hour: 4, minute: 2)
    }

    func testChunFenAndQingMing2026() {
        let chunfen = Almanac.day(year: 2026, month: 3, day: 20)
        XCTAssertEqual(chunfen.todayTerm?.term, .chunfen)
        XCTAssertEqual(chunfen.lunarLine, "二月初二")
        assertTime(chunfen.currentTerm, hour: 22, minute: 46)

        let qingming = Almanac.day(year: 2026, month: 4, day: 5)
        XCTAssertEqual(qingming.todayTerm?.term, .qingming)
        XCTAssertTrue(qingming.festivals.contains { $0.id == .qingming })
        XCTAssertEqual(qingming.lunarLine, "二月十八")
        XCTAssertNil(qingming.featuredFestival)
        XCTAssertEqual(qingming.heroTitle, "清明")
        XCTAssertEqual(qingming.illustrationPinyin, "qingming")
    }

    func testDongZhi2026AndTheFollowingXiaoHan() {
        let day = Almanac.day(year: 2026, month: 12, day: 22)
        XCTAssertEqual(day.todayTerm?.term, .dongzhi)
        XCTAssertEqual(day.lunarMonth, 11)
        XCTAssertEqual(day.lunarDay, 14)
        XCTAssertEqual(day.lunarLine, "冬月十四")
        XCTAssertEqual(day.nextTerm.term, .xiaohan)
        XCTAssertEqual(day.nextTerm.date, CivilDate(year: 2027, month: 1, day: 5))
        assertTime(day.currentTerm, hour: 4, minute: 50)
    }

    func testXiaoHan2026FallsBeforeSpringFestival() {
        let day = Almanac.day(year: 2026, month: 1, day: 5)
        XCTAssertEqual(day.todayTerm?.term, .xiaohan)
        XCTAssertEqual(day.lunarYear, 2025)
        XCTAssertEqual(day.lunarMonth, 11)
        XCTAssertEqual(day.lunarDay, 17)
        XCTAssertEqual(day.ganZhiYear, "乙巳")
    }

    func testSpringFestivalsAndNewYearEve() {
        let newYear2024 = Almanac.day(year: 2024, month: 2, day: 10)
        XCTAssertEqual(newYear2024.lunarLine, "正月初一")
        XCTAssertEqual(newYear2024.festivals.map(\.id), [.chunjie])
        XCTAssertEqual(newYear2024.ganZhiYear, "甲辰")
        XCTAssertEqual(newYear2024.shengXiao, "龙")

        let newYear2025 = Almanac.day(year: 2025, month: 1, day: 29)
        XCTAssertEqual(newYear2025.lunarLine, "正月初一")
        XCTAssertEqual(newYear2025.festivals.map(\.id), [.chunjie])
        XCTAssertEqual(newYear2025.ganZhiYear, "乙巳")
        XCTAssertEqual(newYear2025.shengXiao, "蛇")

        let newYear2026 = Almanac.day(year: 2026, month: 2, day: 17)
        XCTAssertEqual(newYear2026.lunarLine, "正月初一")
        XCTAssertEqual(newYear2026.festivals.map(\.id), [.chunjie])

        let eve = Almanac.day(year: 2026, month: 2, day: 16)
        XCTAssertEqual(eve.festivals.map(\.id), [.chuxi])
        XCTAssertEqual(eve.lunarMonth, 12)
        XCTAssertFalse(eve.festivals.contains { $0.id == .chunjie })
        XCTAssertEqual(eve.featuredFestival?.id, .chuxi as FestivalID?)
        XCTAssertEqual(eve.heroTitle, "除夕")
        XCTAssertEqual(eve.illustrationPinyin, "chuxi")

        let chunjie = Almanac.day(year: 2026, month: 2, day: 17)
        XCTAssertEqual(chunjie.featuredFestival?.id, .chunjie as FestivalID?)
        XCTAssertEqual(chunjie.heroTitle, "春节")
        XCTAssertEqual(chunjie.illustrationPinyin, "chunjie")
        let chunjieWidget = Almanac.widgetSnapshot(for: chunjie)
        XCTAssertEqual(chunjieWidget.primaryName, "春节")
        XCTAssertEqual(chunjieWidget.illustrationPinyin, "chunjie")
    }

    func testDuanWuAndYuanXiao2026() {
        let duanwu = Almanac.day(year: 2026, month: 6, day: 19)
        XCTAssertEqual(duanwu.lunarLine, "五月初五")
        XCTAssertEqual(duanwu.festivals.map(\.id), [.duanwu])
        XCTAssertEqual(duanwu.heroTitle, "端午")
        XCTAssertEqual(duanwu.illustrationPinyin, "duanwu")
        XCTAssertEqual(Almanac.widgetSnapshot(for: duanwu).illustrationPinyin, "duanwu")

        let yuanxiao = Almanac.day(year: 2026, month: 3, day: 3)
        XCTAssertEqual(yuanxiao.lunarLine, "正月十五")
        XCTAssertEqual(yuanxiao.festivals.map(\.id), [.yuanxiao])
    }

    func testLeapSixthMonth2025DoesNotRepeatFestivals() {
        let leap = Almanac.day(year: 2025, month: 7, day: 25)
        XCTAssertTrue(leap.isLeapMonth)
        XCTAssertEqual(leap.lunarMonth, -6)
        XCTAssertEqual(leap.lunarDay, 1)
        XCTAssertEqual(leap.lunarLine, "闰六月初一")
        XCTAssertEqual(leap.lunarCellText, "闰六月")
        XCTAssertTrue(leap.festivals.isEmpty)

        let regular = Almanac.day(year: 2025, month: 6, day: 25)
        XCTAssertFalse(regular.isLeapMonth)
        XCTAssertEqual(regular.lunarMonth, 6)
        XCTAssertEqual(regular.lunarLine, "六月初一")
    }

    func testZhongQiu2026LandsOnLunarEighthMonthFifteenth() {
        let days = Almanac.month(year: 2026, month: 9).days + Almanac.month(year: 2026, month: 10).days
        let match = days.filter { $0.festivals.contains { $0.id == .zhongqiu } }
        XCTAssertEqual(match.count, 1)
        XCTAssertEqual(match.first?.lunarMonth, 8)
        XCTAssertEqual(match.first?.lunarDay, 15)
    }

    func testNovember2026IsBetweenLiDongAndXiaoXue() {
        let day = Almanac.day(year: 2026, month: 11, day: 15)
        XCTAssertNil(day.todayTerm)
        XCTAssertEqual(day.currentTerm.term, .lidong)
        XCTAssertEqual(day.currentTerm.date, CivilDate(year: 2026, month: 11, day: 7))
        XCTAssertEqual(day.nextTerm.term, .xiaoxue)
        XCTAssertEqual(day.nextTerm.date, CivilDate(year: 2026, month: 11, day: 22))
        XCTAssertEqual(day.daysUntilNextTerm, 7)
    }

    func testAnyMonthDayReopensAsTheSameDetail() {
        for (year, month) in [(2026, 2), (2026, 6), (2025, 7)] {
            let page = Almanac.month(year: year, month: month)
            XCTAssertFalse(page.days.isEmpty)
            for shown in page.days {
                let reopened = Almanac.day(
                    year: shown.date.year,
                    month: shown.date.month,
                    day: shown.date.day
                )
                XCTAssertEqual(reopened, shown)
            }
        }
    }

    func testGanZhiMonthFollowsTheJieAndDayIsTheSexagenaryCount() {
        let newYearDay = Almanac.day(year: 2000, month: 1, day: 1)
        XCTAssertEqual(newYearDay.ganZhiDay, "戊午")

        let yearStart = Almanac.day(year: 2026, month: 1, day: 1)
        XCTAssertEqual(yearStart.ganZhiDay, "乙亥")
        XCTAssertEqual(yearStart.ganZhiMonth, "戊子")
        XCTAssertEqual(yearStart.ganZhiYear, "乙巳")

        let beforeXiaoHan = Almanac.day(year: 2026, month: 1, day: 4)
        let xiaoHan = Almanac.day(year: 2026, month: 1, day: 5)
        XCTAssertEqual(beforeXiaoHan.ganZhiMonth, "戊子")
        XCTAssertEqual(xiaoHan.todayTerm?.term, .xiaohan)
        XCTAssertEqual(xiaoHan.ganZhiMonth, "己丑")

        let beforeLiChun = Almanac.day(year: 2026, month: 2, day: 3)
        let liChun = Almanac.day(year: 2026, month: 2, day: 4)
        XCTAssertEqual(beforeLiChun.ganZhiMonth, "己丑")
        XCTAssertEqual(beforeLiChun.ganZhiDay, "戊申")
        XCTAssertEqual(liChun.todayTerm?.term, .lichun)
        XCTAssertEqual(liChun.ganZhiYear, "乙巳")
        XCTAssertEqual(liChun.ganZhiMonth, "庚寅")
        XCTAssertEqual(liChun.ganZhiDay, "己酉")
        XCTAssertEqual(liChun.ganZhiLine, "乙巳年 庚寅月 己酉日 · 蛇")
        XCTAssertNotEqual(beforeLiChun.ganZhiMonth, liChun.ganZhiMonth)

        let beforeXiaZhi = Almanac.day(year: 2026, month: 6, day: 20)
        let xiaZhi = Almanac.day(year: 2026, month: 6, day: 21)
        XCTAssertEqual(beforeXiaZhi.ganZhiMonth, xiaZhi.ganZhiMonth)
        XCTAssertEqual(xiaZhi.ganZhiMonth, "甲午")
        XCTAssertEqual(xiaZhi.ganZhiDay, "丙寅")
        XCTAssertEqual(xiaZhi.ganZhiLine, "丙午年 甲午月 丙寅日 · 马")
    }

    func testLunarDateLinePrefixesTheFullDateAndNotTheMonthCell() {
        let day = Almanac.day(year: 2026, month: 6, day: 21)
        XCTAssertEqual(day.lunarLine, "五月初七")
        XCTAssertEqual(day.lunarDateLine, "农历五月初七")
        XCTAssertEqual(day.lunarCellText, "初七")
        XCTAssertFalse(day.lunarCellText.contains("农历"))
        XCTAssertFalse(day.gregorianText.contains(","))
        XCTAssertEqual(day.gregorianText, "2026年6月21日")

        let leap = Almanac.day(year: 2025, month: 7, day: 25)
        XCTAssertEqual(leap.lunarDateLine, "农历闰六月初一")
        XCTAssertEqual(leap.lunarCellText, "闰六月")
    }

    func testAddingDaysUsesTheBeijingCivilCalendar() {
        XCTAssertEqual(
            Almanac.adding(days: 1, to: CivilDate(year: 2026, month: 6, day: 30)),
            CivilDate(year: 2026, month: 7, day: 1)
        )
        XCTAssertEqual(
            Almanac.adding(days: -1, to: CivilDate(year: 2026, month: 3, day: 1)),
            CivilDate(year: 2026, month: 2, day: 28)
        )
        XCTAssertEqual(
            Almanac.adding(days: 1, to: CivilDate(year: 2026, month: 12, day: 31)),
            CivilDate(year: 2027, month: 1, day: 1)
        )
    }

    func testJune2026MonthStartsOnMondayAndMarksTerms() {
        let page = Almanac.month(year: 2026, month: 6)
        XCTAssertEqual(page.leadingBlanks, 0)
        XCTAssertEqual(page.days.count, 30)
        XCTAssertEqual(page.days[20].date.day, 21)
        XCTAssertEqual(page.days[20].markerText, "夏至")
        XCTAssertEqual(page.days[18].markerText, "端午")
        XCTAssertEqual(page.days[18].markerIsFestival, true)
    }

    func testWidgetSnapshotShowsTodayTermAndTheFollowingOne() {
        let onTerm = Almanac.widgetSnapshot(on: Almanac.date(year: 2026, month: 6, day: 21))
        XCTAssertEqual(onTerm.primaryLabel, "今日")
        XCTAssertEqual(onTerm.primaryName, "夏至")
        XCTAssertEqual(onTerm.lunarLine, "农历五月初七")
        XCTAssertTrue(onTerm.secondaryLine.contains("小暑"))
        XCTAssertEqual(onTerm.illustrationPinyin, "xiazhi")

        let before = Almanac.widgetSnapshot(on: Almanac.date(year: 2026, month: 6, day: 20))
        XCTAssertEqual(before.primaryLabel, "芒种后")
        XCTAssertEqual(before.primaryName, "第 15 天")
        XCTAssertEqual(before.secondaryLine, "距夏至还有 1 天")
        XCTAssertEqual(before.illustrationPinyin, "")
    }

    func testIntervalCountsTreatTheTermDayAsZeroAndCrossTheYear() {
        let dongzhi = Almanac.day(year: 2026, month: 12, day: 22)
        XCTAssertEqual(dongzhi.todayTerm?.term, .dongzhi)
        XCTAssertEqual(dongzhi.daysSinceTerm, 0)
        XCTAssertTrue(dongzhi.presentsOwnPlate)
        XCTAssertEqual(dongzhi.heroTitle, "冬至")
        XCTAssertEqual(dongzhi.illustrationPinyin, "dongzhi")
        XCTAssertEqual(dongzhi.nextTerm.term, .xiaohan)
        let spanToXiaoHan = dongzhi.daysUntilNextTerm
        XCTAssertGreaterThan(spanToXiaoHan, 1)

        let dayAfter = Almanac.day(year: 2026, month: 12, day: 23)
        XCTAssertNil(dayAfter.todayTerm)
        XCTAssertEqual(dayAfter.currentTerm.term, .dongzhi)
        XCTAssertEqual(dayAfter.daysSinceTerm, 1)
        XCTAssertEqual(dayAfter.daysUntilNextTerm, spanToXiaoHan - 1)
        XCTAssertEqual(dayAfter.intervalLine, "冬至后第 1 天 · 距小寒还有 \(spanToXiaoHan - 1) 天")
        XCTAssertEqual(dayAfter.illustrationPinyin, "")

        let xiaohanDate = dongzhi.nextTerm.date
        let xiaohan = Almanac.day(year: xiaohanDate.year, month: xiaohanDate.month, day: xiaohanDate.day)
        XCTAssertEqual(xiaohan.todayTerm?.term, .xiaohan)
        XCTAssertEqual(xiaohan.daysSinceTerm, 0)
        XCTAssertEqual(xiaohan.nextTerm.term, .dahan)
        let spanToDaHan = xiaohan.daysUntilNextTerm

        let beforeXiaoHanDate = Almanac.adding(days: -1, to: xiaohanDate)
        let beforeXiaoHan = Almanac.day(
            year: beforeXiaoHanDate.year,
            month: beforeXiaoHanDate.month,
            day: beforeXiaoHanDate.day
        )
        XCTAssertEqual(beforeXiaoHan.daysUntilNextTerm, 1)
        XCTAssertEqual(beforeXiaoHan.currentTerm.term, .dongzhi)
        XCTAssertEqual(beforeXiaoHan.daysSinceTerm, spanToXiaoHan - 1)
        XCTAssertEqual(beforeXiaoHan.daysSinceTerm + beforeXiaoHan.daysUntilNextTerm, spanToXiaoHan)

        let thirdDate = Almanac.adding(days: 3, to: xiaohanDate)
        let third = Almanac.day(year: thirdDate.year, month: thirdDate.month, day: thirdDate.day)
        XCTAssertEqual(third.daysSinceTerm, 3)
        XCTAssertEqual(third.daysUntilNextTerm, spanToDaHan - 3)
        XCTAssertEqual(third.intervalLine, "小寒后第 3 天 · 距大寒还有 \(spanToDaHan - 3) 天")
        XCTAssertEqual(third.daysSinceTerm + third.daysUntilNextTerm, spanToDaHan)

        let beforeDongZhi = Almanac.day(year: 2026, month: 12, day: 21)
        XCTAssertEqual(beforeDongZhi.currentTerm.term, .daxue)
        XCTAssertEqual(beforeDongZhi.daysUntilNextTerm, 1)
        let daxue = beforeDongZhi.currentTerm.date
        let thirdAfterDaXue = Almanac.adding(days: 3, to: daxue)
        let between = Almanac.day(
            year: thirdAfterDaXue.year,
            month: thirdAfterDaXue.month,
            day: thirdAfterDaXue.day
        )
        XCTAssertEqual(between.daysSinceTerm, 3)
        XCTAssertEqual(between.nextTerm.term, .dongzhi)
        XCTAssertEqual(
            between.intervalLine,
            "大雪后第 3 天 · 距冬至还有 \(between.daysUntilNextTerm) 天"
        )
        XCTAssertEqual(between.daysSinceTerm + between.daysUntilNextTerm, beforeDongZhi.daysSinceTerm + 1)
    }

    func testSupportedYearRangeIsTheGregorianSpanWeCanRender() {
        XCTAssertEqual(Almanac.minimumYear, 1900)
        XCTAssertEqual(Almanac.maximumYear, 2100)
        XCTAssertTrue(Almanac.supports(year: 1900))
        XCTAssertTrue(Almanac.supports(year: 2026))
        XCTAssertTrue(Almanac.supports(year: 2035))
        XCTAssertTrue(Almanac.supports(year: 2100))
        XCTAssertFalse(Almanac.supports(year: 1899))
        XCTAssertFalse(Almanac.supports(year: 1600))
        XCTAssertFalse(Almanac.supports(year: 2101))
    }

    func testEdgeMonthsRenderLunarDatesAndSolarTerms() {
        let january1900 = Almanac.month(year: 1900, month: 1)
        XCTAssertEqual(january1900.days.count, 31)
        let december1900 = Almanac.month(year: 1900, month: 12)
        XCTAssertEqual(december1900.days.count, 31)
        let february1900 = Almanac.month(year: 1900, month: 2)
        XCTAssertEqual(february1900.days.count, 28)
        let august2035 = Almanac.month(year: 2035, month: 8)
        XCTAssertEqual(august2035.days.count, 31)
        let december2100 = Almanac.month(year: 2100, month: 12)
        XCTAssertEqual(december2100.days.count, 31)

        for page in [january1900, december1900, august2035, december2100] {
            let first = page.days[0]
            let last = page.days[page.days.count - 1]
            for day in [first, last] {
                XCTAssertFalse(day.lunarLine.isEmpty, "\(day.date)")
                XCTAssertFalse(day.ganZhiLine.isEmpty, "\(day.date)")
                XCTAssertFalse(day.currentTerm.term.name.isEmpty, "\(day.date)")
                XCTAssertGreaterThan(day.daysUntilNextTerm, 0, "\(day.date)")
            }
        }
        XCTAssertEqual(august2035.year, 2035)
        XCTAssertEqual(august2035.month, 8)
    }

    func testDaXue2026AndTheIntervalDayBeforeIt() {
        let daxue = Almanac.day(year: 2026, month: 12, day: 7)
        XCTAssertEqual(daxue.todayTerm?.term, .daxue)
        XCTAssertTrue(daxue.presentsOwnPlate)
        XCTAssertEqual(daxue.illustrationPinyin, "daxue")
        XCTAssertEqual(daxue.heroTitle, "大雪")

        let interval = Almanac.day(year: 2026, month: 12, day: 5)
        XCTAssertNil(interval.todayTerm)
        XCTAssertNil(interval.featuredFestival)
        XCTAssertFalse(interval.presentsOwnPlate)
        XCTAssertEqual(interval.illustrationPinyin, "")
        XCTAssertEqual(interval.nextTerm.term, .daxue)
        XCTAssertEqual(interval.daysUntilNextTerm, 2)
        XCTAssertTrue(interval.untilNextTermLine.contains("大雪"))
        XCTAssertTrue(interval.sinceTermLine.contains("后第"))
    }

    func testTheAppAndWidgetStayOnTheLightInterface() throws {
        let app = Bundle(identifier: "app.suishi.calendar") ?? Bundle.main
        XCTAssertEqual(app.object(forInfoDictionaryKey: "UIUserInterfaceStyle") as? String, "Light")
        XCTAssertEqual(app.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String, "0.2.0")
        let appex = try XCTUnwrap(app.builtInPlugInsURL?.appendingPathComponent("SuishiWidget.appex"))
        let widget = try XCTUnwrap(Bundle(url: appex))
        XCTAssertEqual(widget.object(forInfoDictionaryKey: "UIUserInterfaceStyle") as? String, "Light")
        XCTAssertEqual(widget.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String, "0.2.0")
    }

    func testIllustrationNamesCoverThirtyFiveDropInFiles() {
        let names = IllustrationCatalog.orderedPinyin
        XCTAssertEqual(names.count, 35)
        XCTAssertEqual(names.first, "lichun")
        XCTAssertTrue(names.contains("xiazhi"))
        XCTAssertTrue(names.contains("dongzhi"))
        XCTAssertTrue(names.contains("qingming"))
        XCTAssertEqual(names.filter { $0 == "qingming" }.count, 1)
        XCTAssertTrue(names.contains("beifangxiaonian"))
        XCTAssertTrue(names.contains("nanfangxiaonian"))
        XCTAssertEqual(Set(names).count, names.count)
        XCTAssertEqual(IllustrationCatalog.fileName(for: "beifangxiaonian"), "xiaonian_north.jpg")
        XCTAssertEqual(IllustrationCatalog.fileName(for: "nanfangxiaonian"), "xiaonian_south.jpg")
        XCTAssertEqual(IllustrationCatalog.fileName(for: "qingming"), "qingming.jpg")
        var stems = Set<String>()
        for name in names {
            XCTAssertNotNil(name.range(of: "^[a-z]+$", options: .regularExpression))
            let stem = IllustrationCatalog.resourceStem(for: name)
            XCTAssertTrue(stems.insert(stem).inserted, stem)
            XCTAssertEqual(IllustrationCatalog.fileName(for: name), "\(stem).jpg")
        }
        XCTAssertEqual(stems.count, 35)
        XCTAssertTrue(stems.contains("xiaonian_north"))
        XCTAssertTrue(stems.contains("xiaonian_south"))
        XCTAssertEqual(SolarTerm.allCases.map(\.pinyin).count, 24)
        XCTAssertEqual(FestivalID.allCases.count, 12)
    }

    func testAppAndWidgetShipEveryIllustration() throws {
        let app = Bundle(identifier: "app.suishi.calendar") ?? Bundle.main
        XCTAssertEqual(app.bundleIdentifier ?? "", "app.suishi.calendar", "bundle \(app.bundlePath)")
        for pinyin in IllustrationCatalog.orderedPinyin {
            let stem = IllustrationCatalog.resourceStem(for: pinyin)
            let url = app.url(
                forResource: stem,
                withExtension: IllustrationCatalog.imageExtension,
                subdirectory: IllustrationCatalog.directoryName
            ) ?? app.url(forResource: stem, withExtension: IllustrationCatalog.imageExtension)
            XCTAssertNotNil(url, "missing \(stem).jpg in \(app.bundlePath)")
        }

        let appex = try XCTUnwrap(
            app.builtInPlugInsURL?.appendingPathComponent("SuishiWidget.appex"),
            "widget appex"
        )
        let widget = try XCTUnwrap(Bundle(url: appex))
        var appBytes = 0
        var widgetBytes = 0
        for pinyin in IllustrationCatalog.orderedPinyin {
            let stem = IllustrationCatalog.resourceStem(for: pinyin)
            let appURL = try XCTUnwrap(
                app.url(forResource: stem, withExtension: "jpg", subdirectory: IllustrationCatalog.directoryName),
                stem
            )
            let widgetURL = try XCTUnwrap(
                widget.url(forResource: stem, withExtension: "jpg", subdirectory: IllustrationCatalog.directoryName),
                "widget \(stem)"
            )
            let appSize = try fileSize(appURL)
            let widgetSize = try fileSize(widgetURL)
            appBytes += appSize
            widgetBytes += widgetSize
            XCTAssertGreaterThan(widgetSize, 8_000, stem)
            XCTAssertLessThan(widgetSize, appSize, "\(stem) should be the downsampled widget plate")
        }
        XCTAssertLessThan(widgetBytes, appBytes)
    }

    private func fileSize(_ url: URL) throws -> Int {
        let values = try url.resourceValues(forKeys: [.fileSizeKey])
        return try XCTUnwrap(values.fileSize)
    }

    func testIntroductionsStayInRangeAndNameThePhenology() {
        let banned = ["宜忌", "运势", "吉凶", "八字", "财神", "喜神", "黄历", "择吉", "冲煞", "彭祖", "佛历", "道历"]
        for term in SolarTerm.allCases {
            XCTAssertTrue((40...70).contains(term.summary.count), "\(term.name) summary \(term.summary.count)")
            XCTAssertTrue((150...300).contains(term.detail.count), "\(term.name) detail \(term.detail.count)")
            XCTAssertTrue(term.detail.contains("《月令七十二候集解》"), term.name)
            for word in banned {
                XCTAssertFalse(term.summary.contains(word), word)
                XCTAssertFalse(term.detail.contains(word), word)
            }
        }
        XCTAssertTrue(SolarTerm.qingming.detail.contains("桐始华"))
        XCTAssertTrue(SolarTerm.qingming.detail.contains("杜牧"))
        XCTAssertTrue(SolarTerm.lichun.detail.contains("东风解冻，蛰虫始振，鱼陟负冰"))
        XCTAssertTrue(SolarTerm.dongzhi.detail.contains("杜甫"))
        for festival in FestivalID.allCases {
            XCTAssertTrue((40...70).contains(festival.summary.count), "\(festival.name) summary \(festival.summary.count)")
            XCTAssertTrue((150...300).contains(festival.detail.count), "\(festival.name) detail \(festival.detail.count)")
            for word in banned {
                XCTAssertFalse(festival.summary.contains(word), word)
                XCTAssertFalse(festival.detail.contains(word), word)
            }
        }
        XCTAssertTrue(FestivalID.zhongqiu.detail.contains("月饼"))
        XCTAssertTrue(FestivalID.chongyang.detail.contains("王维"))
        let qingming = Almanac.day(year: 2026, month: 4, day: 5)
        XCTAssertEqual(qingming.pageIntro?.title, "清明")
        XCTAssertEqual(qingming.pageIntro?.summary, SolarTerm.qingming.summary)
        let zhongqiu = Almanac.day(year: 2026, month: 9, day: 25)
        XCTAssertEqual(zhongqiu.pageIntro?.title, "中秋")
        let between = Almanac.day(year: 2026, month: 12, day: 5)
        XCTAssertNil(between.pageIntro)
    }

    func testDailyQuotesAreUniqueStableAndPlentiful() {
        XCTAssertGreaterThanOrEqual(DailyQuotes.all.count, 366)
        XCTAssertEqual(Set(DailyQuotes.all.map(\.text)).count, DailyQuotes.all.count)
        let sample = CivilDate(year: 2026, month: 3, day: 19)
        XCTAssertEqual(DailyQuotes.quote(on: sample).text, DailyQuotes.quote(on: sample).text)
        let banned = ["宜忌", "运势", "吉凶", "八字", "财神", "喜神", "黄历", "择吉", "冲煞", "彭祖", "佛历", "道历"]
        var seen = Set<String>()
        var cursor = CivilDate(year: 2024, month: 1, day: 1)
        for _ in 0..<366 {
            let quote = DailyQuotes.quote(on: cursor)
            XCTAssertTrue(seen.insert(quote.text).inserted, quote.text)
            XCTAssertFalse(quote.text.isEmpty)
            XCTAssertFalse(quote.source.isEmpty)
            XCTAssertTrue((30...70).contains(quote.explanation.count), "\(quote.explanation.count) \(quote.text)")
            for word in banned {
                XCTAssertFalse(quote.text.contains(word), word)
                XCTAssertFalse(quote.explanation.contains(word), word)
            }
            cursor = Almanac.adding(days: 1, to: cursor)
        }
    }

    func testDailyQuoteExplanationsArePlainAndUseCommonCharacters() {
        let templates = ["上句「", "两句连着读", "按原文的字面"]
        XCTAssertGreaterThanOrEqual(DailyQuotes.all.count, 366)
        for quote in DailyQuotes.all {
            for phrase in templates {
                XCTAssertFalse(quote.explanation.contains(phrase), quote.explanation)
                XCTAssertFalse(quote.text.contains(phrase), quote.text)
            }
            for value in [quote.text, quote.source, quote.explanation] {
                for scalar in value.unicodeScalars {
                    let code = scalar.value
                    let fullwidthPunctuation = (0xFF00...0xFFEF).contains(code)
                    let rareIdeograph = (0x3400...0x4DBF).contains(code) || code >= 0x20000
                    let aboveBasicBlock = code > 0x9FFF && !fullwidthPunctuation
                    XCTAssertFalse(rareIdeograph || aboveBasicBlock, "U+\(String(code, radix: 16)) in \(quote.text)")
                }
            }
        }
    }

    func testMoonPhaseNamesFollowTheLunarDay() {
        XCTAssertEqual(MoonPhase.of(lunarDay: 1), .shuo)
        XCTAssertEqual(MoonPhase.of(lunarDay: 4), .eMei)
        XCTAssertEqual(MoonPhase.of(lunarDay: 8), .shangXian)
        XCTAssertEqual(MoonPhase.of(lunarDay: 12), .yingTu)
        XCTAssertEqual(MoonPhase.of(lunarDay: 15), .wang)
        XCTAssertEqual(MoonPhase.of(lunarDay: 16), .wang)
        XCTAssertEqual(MoonPhase.of(lunarDay: 19), .kuiTu)
        XCTAssertEqual(MoonPhase.of(lunarDay: 23), .xiaXian)
        XCTAssertEqual(MoonPhase.of(lunarDay: 27), .can)

        let newMoon = Almanac.day(year: 2026, month: 3, day: 19)
        XCTAssertEqual(newMoon.lunarDay, 1)
        XCTAssertFalse(newMoon.presentsOwnPlate)
        XCTAssertEqual(MoonPhase.of(lunarDay: newMoon.lunarDay), .shuo)

        let fullMoon = Almanac.day(year: 2026, month: 4, day: 2)
        XCTAssertEqual(fullMoon.lunarDay, 15)
        XCTAssertFalse(fullMoon.presentsOwnPlate)
        XCTAssertEqual(MoonPhase.of(lunarDay: fullMoon.lunarDay), .wang)
    }

    func testPhenologyAndFestivalNotesStayOffFortuneContent() {
        let banned = ["宜忌", "运势", "吉凶", "八字", "财神", "喜神", "黄历", "择吉", "冲煞", "彭祖", "佛历", "道历"]
        let corpus = SolarTerm.allCases.flatMap { [$0.summary, $0.detail] }
            + FestivalID.allCases.flatMap { [$0.summary, $0.detail, $0.note] }
        XCTAssertEqual(corpus.count, 24 * 2 + 12 * 3)
        for text in corpus {
            XCTAssertGreaterThan(text.count, 12)
            for word in banned {
                XCTAssertFalse(text.contains(word), "\(word) in \(text)")
            }
        }
    }

    func testNoticesNameTheRefusalsAndTheLicenses() {
        XCTAssertTrue(AppCopy.stance.contains("不做宜忌、运势和吉凶判断"))
        XCTAssertEqual(AppCopy.aiNotice, "本应用插画由人工智能生成。")
        XCTAssertTrue(AppCopy.aiNotice.contains("人工智能生成"))
        XCTAssertTrue(AppCopy.fontAttribution.contains("Open Font License"))
        XCTAssertTrue(AppCopy.fontAttribution.contains("Jieqi Song"))
        XCTAssertTrue(AppCopy.libraryAttribution.contains("MIT"))
        XCTAssertTrue(AppCopy.libraryAttribution.contains("6tail"))
        XCTAssertEqual(PremiumTheme.productID, "app.suishi.theme.premium")
        XCTAssertEqual(PremiumTheme.priceCNY, 25)
    }

    private func assertTime(
        _ moment: SolarTermMoment,
        hour: Int,
        minute: Int,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertEqual(moment.hour, hour, "hour of \(moment)", file: file, line: line)
        XCTAssertLessThanOrEqual(abs(moment.minute - minute), 2, "minute of \(moment)", file: file, line: line)
    }
}
