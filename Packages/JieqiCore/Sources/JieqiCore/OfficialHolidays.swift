import Foundation

/// 国务院办公厅公布的放假调休。按年维护，补下一年时只加一张年表。
public struct OfficialHolidayYear: Equatable {
    public let year: Int
    /// 发文字号，便于日后核对原文。
    public let document: String
    public let restDays: [CivilDate: String]
    public let makeupWorkdays: Set<CivilDate>

    public init(year: Int, document: String, restDays: [CivilDate: String], makeupWorkdays: Set<CivilDate>) {
        self.year = year
        self.document = document
        self.restDays = restDays
        self.makeupWorkdays = makeupWorkdays
    }
}

/// 一天按工作安排来看的身份。没有官方年表的年份，只按周末和星期中区分。
public enum DayDuty: Equatable {
    case workday
    case restDay
    case officialHoliday(String)
    case makeupWorkday

    public var isRest: Bool {
        switch self {
        case .restDay, .officialHoliday: return true
        case .workday, .makeupWorkday: return false
        }
    }

    public var badge: String? {
        switch self {
        case .officialHoliday: return "休"
        case .makeupWorkday: return "班"
        case .workday, .restDay: return nil
        }
    }

    public var holidayName: String? {
        if case .officialHoliday(let name) = self { return name }
        return nil
    }
}

/// 内置 2025–2027 年放假与调休。不访问网络。
public enum OfficialHolidays {
    public static let coveredYears = 2025...2027

    public static let years: [Int: OfficialHolidayYear] = [
        2025: year2025,
        2026: year2026,
        2027: year2027,
    ]

    public static func yearPlan(_ year: Int) -> OfficialHolidayYear? {
        years[year]
    }

    public static func duty(on date: CivilDate, weekday: Int) -> DayDuty {
        if let plan = years[date.year] {
            if plan.makeupWorkdays.contains(date) {
                return .makeupWorkday
            }
            if let name = plan.restDays[date] {
                return .officialHoliday(name)
            }
        }
        return isWeekend(weekday) ? .restDay : .workday
    }

    public static func duty(on day: DayDetail) -> DayDuty {
        duty(on: day.date, weekday: day.weekday)
    }

    public static func isWeekend(_ weekday: Int) -> Bool {
        weekday == 1 || weekday == 7
    }

    /// 把一段连续放假展开成「日期 → 节日名」。
    public static func restDays(
        named name: String,
        from start: CivilDate,
        through end: CivilDate
    ) -> [CivilDate: String] {
        var map: [CivilDate: String] = [:]
        var cursor = start
        while cursor <= end {
            map[cursor] = name
            cursor = Almanac.adding(days: 1, to: cursor)
        }
        return map
    }

    // MARK: - 国办发明电〔2024〕12号

    private static let year2025: OfficialHolidayYear = {
        var rest: [CivilDate: String] = [:]
        rest.merge(restDays(named: "元旦", from: d(2025, 1, 1), through: d(2025, 1, 1))) { _, new in new }
        rest.merge(restDays(named: "春节", from: d(2025, 1, 28), through: d(2025, 2, 4))) { _, new in new }
        rest.merge(restDays(named: "清明节", from: d(2025, 4, 4), through: d(2025, 4, 6))) { _, new in new }
        rest.merge(restDays(named: "劳动节", from: d(2025, 5, 1), through: d(2025, 5, 5))) { _, new in new }
        rest.merge(restDays(named: "端午节", from: d(2025, 5, 31), through: d(2025, 6, 2))) { _, new in new }
        rest.merge(restDays(named: "国庆节、中秋节", from: d(2025, 10, 1), through: d(2025, 10, 8))) { _, new in new }
        return OfficialHolidayYear(
            year: 2025,
            document: "国办发明电〔2024〕12号",
            restDays: rest,
            makeupWorkdays: [
                d(2025, 1, 26), d(2025, 2, 8), d(2025, 4, 27), d(2025, 9, 28), d(2025, 10, 11),
            ]
        )
    }()

    // MARK: - 国办发明电〔2025〕7号

    private static let year2026: OfficialHolidayYear = {
        var rest: [CivilDate: String] = [:]
        rest.merge(restDays(named: "元旦", from: d(2026, 1, 1), through: d(2026, 1, 3))) { _, new in new }
        rest.merge(restDays(named: "春节", from: d(2026, 2, 15), through: d(2026, 2, 23))) { _, new in new }
        rest.merge(restDays(named: "清明节", from: d(2026, 4, 4), through: d(2026, 4, 6))) { _, new in new }
        rest.merge(restDays(named: "劳动节", from: d(2026, 5, 1), through: d(2026, 5, 5))) { _, new in new }
        rest.merge(restDays(named: "端午节", from: d(2026, 6, 19), through: d(2026, 6, 21))) { _, new in new }
        rest.merge(restDays(named: "中秋节", from: d(2026, 9, 25), through: d(2026, 9, 27))) { _, new in new }
        rest.merge(restDays(named: "国庆节", from: d(2026, 10, 1), through: d(2026, 10, 7))) { _, new in new }
        return OfficialHolidayYear(
            year: 2026,
            document: "国办发明电〔2025〕7号",
            restDays: rest,
            makeupWorkdays: [
                d(2026, 1, 4), d(2026, 2, 14), d(2026, 2, 28),
                d(2026, 5, 9), d(2026, 9, 20), d(2026, 10, 10),
            ]
        )
    }()

    // MARK: - 国办发明电〔2026〕10号

    private static let year2027: OfficialHolidayYear = {
        var rest: [CivilDate: String] = [:]
        rest.merge(restDays(named: "元旦", from: d(2027, 1, 1), through: d(2027, 1, 3))) { _, new in new }
        rest.merge(restDays(named: "春节", from: d(2027, 2, 5), through: d(2027, 2, 13))) { _, new in new }
        rest.merge(restDays(named: "清明节", from: d(2027, 4, 3), through: d(2027, 4, 5))) { _, new in new }
        rest.merge(restDays(named: "劳动节", from: d(2027, 5, 1), through: d(2027, 5, 5))) { _, new in new }
        rest.merge(restDays(named: "端午节", from: d(2027, 6, 9), through: d(2027, 6, 9))) { _, new in new }
        rest.merge(restDays(named: "中秋节", from: d(2027, 9, 15), through: d(2027, 9, 15))) { _, new in new }
        rest.merge(restDays(named: "国庆节", from: d(2027, 10, 1), through: d(2027, 10, 7))) { _, new in new }
        return OfficialHolidayYear(
            year: 2027,
            document: "国办发明电〔2026〕10号",
            restDays: rest,
            makeupWorkdays: [
                d(2027, 1, 31), d(2027, 2, 14), d(2027, 5, 8), d(2027, 9, 26), d(2027, 10, 9),
            ]
        )
    }()

    private static func d(_ year: Int, _ month: Int, _ day: Int) -> CivilDate {
        CivilDate(year: year, month: month, day: day)
    }
}
