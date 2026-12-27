import Foundation
import LunarSwift

/// 公历日期，按北京时间的年月日，不带时区换算。
public struct CivilDate: Equatable, Hashable, Codable, Comparable, CustomStringConvertible {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }

    public var description: String { "\(year)-\(month)-\(day)" }
    public var text: String { "\(year)年\(month)月\(day)日" }
    public var shortText: String { "\(month)月\(day)日" }

    public static func < (lhs: CivilDate, rhs: CivilDate) -> Bool {
        if lhs.year != rhs.year { return lhs.year < rhs.year }
        if lhs.month != rhs.month { return lhs.month < rhs.month }
        return lhs.day < rhs.day
    }
}

public struct SolarTermMoment: Equatable, CustomStringConvertible {
    public let term: SolarTerm
    public let date: CivilDate
    public let hour: Int
    public let minute: Int

    public var timeText: String { String(format: "%02d:%02d", hour, minute) }
    public var description: String { "\(term.name) \(date) \(timeText)" }
}

public struct DayDetail: Equatable {
    public let date: CivilDate
    /// `Calendar` 的 weekday：1 是星期日，7 是星期六。
    public let weekday: Int
    public let weekdayText: String
    public let lunarYear: Int
    /// 负数表示闰月，与 lunar-swift 一致。
    public let lunarMonth: Int
    public let lunarDay: Int
    public let lunarMonthText: String
    public let lunarDayText: String
    public let ganZhiYear: String
    /// 月柱。以十二节的公历日为界（立春、惊蛰、清明……），不按交节时辰拆开。
    public let ganZhiMonth: String
    /// 日柱。按正午的干支日序，不按晚子时提前换日。
    public let ganZhiDay: String
    public let shengXiao: String
    public let isLeapMonth: Bool
    /// 公历这一天正好是节气日时有值。按北京时间的日期，不按交节时辰拆成上下午。
    public let todayTerm: SolarTermMoment?
    /// 当前所处的节气：最近一个已经到来的节气日，包含今天。
    public let currentTerm: SolarTermMoment
    public let nextTerm: SolarTermMoment
    public let daysUntilNextTerm: Int
    /// 距上一个节气日的天数。节气当天是 0，第二天是 1。
    public let daysSinceTerm: Int
    public let festivals: [Festival]

    public var lunarLine: String { "\(lunarMonthText)月\(lunarDayText)" }
    /// 今日页和小组件上的整行农历。月历小格不用这行。
    public var lunarDateLine: String { "农历\(lunarLine)" }
    public var gregorianText: String { date.text }
    public var weekdayLabel: String { "星期\(weekdayText)" }
    public var ganZhiLine: String { "\(ganZhiYear)年 \(ganZhiMonth)月 \(ganZhiDay)日 · \(shengXiao)" }
    public var termTimeLine: String {
        "交节 \(currentTerm.date.shortText) \(currentTerm.timeText) 北京时间"
    }
    public var sinceTermLine: String { "\(currentTerm.term.name)后第 \(daysSinceTerm) 天" }
    public var untilNextTermLine: String { "距\(nextTerm.term.name)还有 \(daysUntilNextTerm) 天" }
    public var intervalLine: String { "\(sinceTermLine) · \(untilNextTermLine)" }
    public var nextTermLine: String { untilNextTermLine }

    /// 月历格子上的农历字：初一写月名（含闰月），其余写日名。
    public var lunarCellText: String {
        if lunarDay == 1 {
            return "\(lunarMonthText)月"
        }
        return lunarDayText
    }

    /// 格子上优先标节气，其次标节日。
    public var markerText: String? {
        if let todayTerm {
            return todayTerm.term.name
        }
        return festivals.first?.shortName
    }

    public var markerIsFestival: Bool {
        todayTerm == nil && festivals.first != nil
    }

    /// 节气日仍以节气为主。没有节气的节日用节日当这一天的主图和主标题。
    public var featuredFestival: Festival? {
        guard todayTerm == nil else { return nil }
        return festivals.first
    }

    /// 节气当天或自有插画的节日。中间日不把上一个节气当成今天。
    public var presentsOwnPlate: Bool {
        todayTerm != nil || featuredFestival != nil
    }

    public var heroTitle: String {
        if let festival = featuredFestival { return festival.name }
        if let term = todayTerm { return term.term.name }
        return intervalLine
    }

    /// 节气日用节气简介，没有节气的节日用节日简介。中间日没有。
    public var pageIntro: (title: String, summary: String, detail: String)? {
        if let festival = featuredFestival {
            return (festival.name, festival.summary, festival.detail)
        }
        if todayTerm != nil {
            let term = currentTerm.term
            return (term.name, term.summary, term.detail)
        }
        return nil
    }

    /// 这一天自己的节气或节日图。中间日为空，不借用上一节气的成稿。
    public var illustrationPinyin: String {
        if let festival = featuredFestival { return festival.pinyin }
        if todayTerm != nil { return currentTerm.term.pinyin }
        return ""
    }
}

/// 月历格子。`inMonth` 为假时是补齐到完整一周的上月或下月日期。
public struct MonthCell: Equatable, Identifiable {
    public var id: CivilDate { day.date }
    public let day: DayDetail
    public let inMonth: Bool

    public init(day: DayDetail, inMonth: Bool) {
        self.day = day
        self.inMonth = inMonth
    }
}

public struct MonthPage: Equatable {
    public let year: Int
    public let month: Int
    /// 周一列是 0。1 日之前留白的格数。界面改用 `cells` 把这些位置填成上月日期。
    public let leadingBlanks: Int
    /// 当月最后一日之后，补齐到周末所需的下月天数。
    public let trailingBlanks: Int
    public let days: [DayDetail]
    /// 含首尾补齐，长度总是 7 的倍数。
    public let cells: [MonthCell]
}

public struct WidgetSnapshot: Equatable {
    public let yearLine: String
    public let dateLine: String
    public let weekdayLine: String
    public let lunarLine: String
    public let ganZhiLine: String
    public let primaryLabel: String
    public let primaryName: String
    public let secondaryLine: String
    public let illustrationPinyin: String
}

/// 历法门面。只做公历、农历、节气和列出的传统节日。
/// 不读取、不展示宜忌、运势、八字、佛历、道历、吉神方位。
public enum Almanac {
    public static let timeZone = TimeZone(identifier: "Asia/Shanghai")!

    /// lunar-swift 1.1.9 在 1600-01-01 取不到上一个节气，月历会中断。
    /// 1900–2100 两端的正月和腊月都能取出节气，2035 也在这段里。
    public static let minimumYear = 1900
    public static let maximumYear = 2100
    public static let supportedYears = minimumYear...maximumYear

    public static func supports(year: Int) -> Bool {
        supportedYears.contains(year)
    }

    private static let weekdayNames = ["", "日", "一", "二", "三", "四", "五", "六"]

    public static func date(year: Int, month: Int, day: Int, hour: Int = 12, minute: Int = 0) -> Date {
        var calendar = gregorian
        let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return calendar.date(from: parts) ?? Date(timeIntervalSince1970: 0)
    }

    public static func parse(dateString: String) -> Date? {
        let parts = dateString.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3 else { return nil }
        return date(year: parts[0], month: parts[1], day: parts[2])
    }

    public static func day(on date: Date) -> DayDetail {
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        return day(year: parts.year ?? 1, month: parts.month ?? 1, day: parts.day ?? 1)
    }

    public static func day(year: Int, month: Int, day: Int) -> DayDetail {
        let solar = Solar.fromYmdHms(year: year, month: month, day: day, hour: 12)
        let lunar = solar.lunar
        let current = moment(lunar.getPrevJieQi(wholeDay: true))
        let next = moment(lunar.getNextJieQi(wholeDay: true))
        let today = CivilDate(year: year, month: month, day: day)
        let todayTerm = current.date == today ? current : nil
        let weekday = weekdayIndex(year: year, month: month, day: day)
        let days = max(0, next.solarDayCount(from: today))
        let since = max(0, current.solarDayCount(to: today))
        return DayDetail(
            date: today,
            weekday: weekday,
            weekdayText: weekdayNames[weekday],
            lunarYear: lunar.year,
            lunarMonth: lunar.month,
            lunarDay: lunar.day,
            lunarMonthText: lunar.monthInChinese,
            lunarDayText: lunar.dayInChinese,
            ganZhiYear: lunar.yearInGanZhi,
            ganZhiMonth: lunar.monthInGanZhi,
            ganZhiDay: lunar.dayInGanZhi,
            shengXiao: lunar.yearShengXiao,
            isLeapMonth: lunar.month < 0,
            todayTerm: todayTerm,
            currentTerm: current,
            nextTerm: next,
            daysUntilNextTerm: days,
            daysSinceTerm: since,
            festivals: festivals(on: lunar)
        )
    }

    /// 按北京时间的公历日加减。给左右滑动换日用。
    public static func adding(days: Int, to date: CivilDate) -> CivilDate {
        guard let shifted = gregorian.date(
            byAdding: .day,
            value: days,
            to: self.date(year: date.year, month: date.month, day: date.day)
        ) else {
            return date
        }
        let parts = gregorian.dateComponents([.year, .month, .day], from: shifted)
        return CivilDate(
            year: parts.year ?? date.year,
            month: parts.month ?? date.month,
            day: parts.day ?? date.day
        )
    }

    public static func month(year: Int, month: Int) -> MonthPage {
        let first = day(year: year, month: month, day: 1)
        let count = gregorian.range(
            of: .day,
            in: .month,
            for: date(year: year, month: month, day: 1)
        )?.count ?? 30
        let days = (1...count).map { day(year: year, month: month, day: $0) }
        let leading = (first.weekday + 5) % 7
        let occupied = leading + count
        let trailing = (7 - occupied % 7) % 7
        var cells: [MonthCell] = []
        cells.reserveCapacity(occupied + trailing)
        if leading > 0 {
            var cursor = adding(days: -leading, to: first.date)
            for _ in 0..<leading {
                cells.append(
                    MonthCell(
                        day: day(year: cursor.year, month: cursor.month, day: cursor.day),
                        inMonth: false
                    )
                )
                cursor = adding(days: 1, to: cursor)
            }
        }
        for detail in days {
            cells.append(MonthCell(day: detail, inMonth: true))
        }
        if trailing > 0, let last = days.last {
            var cursor = adding(days: 1, to: last.date)
            for _ in 0..<trailing {
                cells.append(
                    MonthCell(
                        day: day(year: cursor.year, month: cursor.month, day: cursor.day),
                        inMonth: false
                    )
                )
                cursor = adding(days: 1, to: cursor)
            }
        }
        return MonthPage(
            year: year,
            month: month,
            leadingBlanks: leading,
            trailingBlanks: trailing,
            days: days,
            cells: cells
        )
    }

    public static func widgetSnapshot(on date: Date) -> WidgetSnapshot {
        widgetSnapshot(for: day(on: date))
    }

    public static func widgetSnapshot(for day: DayDetail) -> WidgetSnapshot {
        let primaryLabel: String
        let primaryName: String
        let secondary: String
        if let term = day.todayTerm {
            primaryLabel = "今日"
            primaryName = term.term.name
            secondary = day.nextTermLine
        } else if let festival = day.featuredFestival {
            primaryLabel = "今日"
            primaryName = festival.shortName
            secondary = day.untilNextTermLine
        } else {
            primaryLabel = "\(day.currentTerm.term.name)后"
            primaryName = "第 \(day.daysSinceTerm) 天"
            secondary = day.untilNextTermLine
        }
        return WidgetSnapshot(
            yearLine: "\(day.date.year)",
            dateLine: day.date.shortText,
            weekdayLine: day.weekdayLabel,
            lunarLine: day.lunarDateLine,
            ganZhiLine: day.ganZhiLine,
            primaryLabel: primaryLabel,
            primaryName: primaryName,
            secondaryLine: secondary,
            illustrationPinyin: day.illustrationPinyin
        )
    }

    /// 下一次应当刷新小组件的时刻：下一个北京时间零点。
    public static func nextRefresh(after date: Date) -> Date {
        let start = gregorian.startOfDay(for: date)
        return gregorian.date(byAdding: .day, value: 1, to: start) ?? date.addingTimeInterval(86_400)
    }

    private static var gregorian: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.locale = Locale(identifier: "zh_CN")
        return calendar
    }

    private static func weekdayIndex(year: Int, month: Int, day: Int) -> Int {
        let date = self.date(year: year, month: month, day: day)
        return gregorian.component(.weekday, from: date)
    }

    private static func moment(_ jieQi: JieQi?) -> SolarTermMoment {
        guard let jieQi, let term = SolarTerm(rawValue: jieQi.name) else {
            preconditionFailure("节气表没有返回可用的节气")
        }
        let solar = jieQi.solar
        return SolarTermMoment(
            term: term,
            date: CivilDate(year: solar.year, month: solar.month, day: solar.day),
            hour: solar.hour,
            minute: solar.minute
        )
    }

    private static func festivals(on lunar: Lunar) -> [Festival] {
        var found: [FestivalID] = []
        if lunar.month > 0 {
            switch (lunar.month, lunar.day) {
            case (1, 1): found.append(.chunjie)
            case (1, 15): found.append(.yuanxiao)
            case (5, 5): found.append(.duanwu)
            case (7, 7): found.append(.qixi)
            case (7, 15): found.append(.zhongyuan)
            case (8, 15): found.append(.zhongqiu)
            case (9, 9): found.append(.chongyang)
            case (12, 8): found.append(.laba)
            case (12, 23): found.append(.beifangxiaonian)
            case (12, 24): found.append(.nanfangxiaonian)
            default: break
            }
        }
        let tomorrow = lunar.solar.nextDay(days: 1).lunar
        if tomorrow.month == 1 && tomorrow.day == 1 && !(lunar.month == 1 && lunar.day == 1) {
            found.append(.chuxi)
        }
        if lunar.jieQi == SolarTerm.qingming.name {
            found.append(.qingming)
        }
        let order = FestivalID.allCases
        return found
            .sorted { lhs, rhs in
                (order.firstIndex(of: lhs) ?? 0) < (order.firstIndex(of: rhs) ?? 0)
            }
            .map(Festival.init)
    }
}

private extension SolarTermMoment {
    func solarDayCount(from today: CivilDate) -> Int {
        dayCount(from: today, to: date)
    }

    func solarDayCount(to today: CivilDate) -> Int {
        dayCount(from: date, to: today)
    }

    func dayCount(from start: CivilDate, to end: CivilDate) -> Int {
        let earlier = Solar.fromYmdHms(year: start.year, month: start.month, day: start.day)
        let later = Solar.fromYmdHms(year: end.year, month: end.month, day: end.day)
        return later.subtract(solar: earlier)
    }
}
