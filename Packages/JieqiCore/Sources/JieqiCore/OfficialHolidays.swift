import Foundation

/// 某一地区某一年的放假与补班。按年维护，补下一年时只加一张年表。
public struct OfficialHolidayYear: Equatable {
    public let year: Int
    public let document: String
    public let restDays: [CivilDate: String]
    public let makeupWorkdays: Set<CivilDate>

    public init(year: Int, document: String, restDays: [CivilDate: String], makeupWorkdays: Set<CivilDate> = []) {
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

/// 内置 2025–2027 年各地区放假表。不访问网络。
public enum OfficialHolidays {
    public static let coveredYears = 2025...2027

    public static func yearPlan(_ year: Int, region: HolidayRegion = .mainland) -> OfficialHolidayYear? {
        tables[region]?[year]
    }

    public static func duty(on date: CivilDate, weekday: Int, region: HolidayRegion) -> DayDuty {
        if region != .none, let plan = yearPlan(date.year, region: region) {
            if plan.makeupWorkdays.contains(date) {
                return .makeupWorkday
            }
            if let name = plan.restDays[date] {
                return .officialHoliday(name)
            }
        }
        return isWeekend(weekday) ? .restDay : .workday
    }

    public static func duty(on day: DayDetail, region: HolidayRegion) -> DayDuty {
        duty(on: day.date, weekday: day.weekday, region: region)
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

    private static let tables: [HolidayRegion: [Int: OfficialHolidayYear]] = [
        .mainland: [2025: mainland2025, 2026: mainland2026, 2027: mainland2027],
        .hongKong: [2025: hongKong2025, 2026: hongKong2026, 2027: hongKong2027],
        .taiwan: [2025: taiwan2025, 2026: taiwan2026, 2027: taiwan2027],
        .unitedStates: [2025: unitedStates2025, 2026: unitedStates2026, 2027: unitedStates2027],
        .singapore: [2025: singapore2025, 2026: singapore2026, 2027: singapore2027],
    ]

    // MARK: - 中国大陆 国办发明电

    private static let mainland2025 = year(
        2025,
        document: "国办发明电〔2024〕12号",
        rest: merge(
            restDays(named: "元旦", from: d(2025, 1, 1), through: d(2025, 1, 1)),
            restDays(named: "春节", from: d(2025, 1, 28), through: d(2025, 2, 4)),
            restDays(named: "清明节", from: d(2025, 4, 4), through: d(2025, 4, 6)),
            restDays(named: "劳动节", from: d(2025, 5, 1), through: d(2025, 5, 5)),
            restDays(named: "端午节", from: d(2025, 5, 31), through: d(2025, 6, 2)),
            restDays(named: "国庆节、中秋节", from: d(2025, 10, 1), through: d(2025, 10, 8))
        ),
        makeup: [d(2025, 1, 26), d(2025, 2, 8), d(2025, 4, 27), d(2025, 9, 28), d(2025, 10, 11)]
    )

    private static let mainland2026 = year(
        2026,
        document: "国办发明电〔2025〕7号",
        rest: merge(
            restDays(named: "元旦", from: d(2026, 1, 1), through: d(2026, 1, 3)),
            restDays(named: "春节", from: d(2026, 2, 15), through: d(2026, 2, 23)),
            restDays(named: "清明节", from: d(2026, 4, 4), through: d(2026, 4, 6)),
            restDays(named: "劳动节", from: d(2026, 5, 1), through: d(2026, 5, 5)),
            restDays(named: "端午节", from: d(2026, 6, 19), through: d(2026, 6, 21)),
            restDays(named: "中秋节", from: d(2026, 9, 25), through: d(2026, 9, 27)),
            restDays(named: "国庆节", from: d(2026, 10, 1), through: d(2026, 10, 7))
        ),
        makeup: [d(2026, 1, 4), d(2026, 2, 14), d(2026, 2, 28), d(2026, 5, 9), d(2026, 9, 20), d(2026, 10, 10)]
    )

    private static let mainland2027 = year(
        2027,
        document: "国办发明电〔2026〕10号",
        rest: merge(
            restDays(named: "元旦", from: d(2027, 1, 1), through: d(2027, 1, 3)),
            restDays(named: "春节", from: d(2027, 2, 5), through: d(2027, 2, 13)),
            restDays(named: "清明节", from: d(2027, 4, 3), through: d(2027, 4, 5)),
            restDays(named: "劳动节", from: d(2027, 5, 1), through: d(2027, 5, 5)),
            restDays(named: "端午节", from: d(2027, 6, 9), through: d(2027, 6, 9)),
            restDays(named: "中秋节", from: d(2027, 9, 15), through: d(2027, 9, 15)),
            restDays(named: "国庆节", from: d(2027, 10, 1), through: d(2027, 10, 7))
        ),
        makeup: [d(2027, 1, 31), d(2027, 2, 14), d(2027, 5, 8), d(2027, 9, 26), d(2027, 10, 9)]
    )

    // MARK: - 香港公众假期 GovHK

    private static let hongKong2025 = year(
        2025,
        document: "GovHK General holidays for 2025",
        rest: named([
            (d(2025, 1, 1), "元旦"),
            (d(2025, 1, 29), "农历年初一"),
            (d(2025, 1, 30), "农历年初二"),
            (d(2025, 1, 31), "农历年初三"),
            (d(2025, 4, 4), "清明节"),
            (d(2025, 4, 18), "耶稣受难节"),
            (d(2025, 4, 19), "耶稣受难节翌日"),
            (d(2025, 4, 21), "复活节星期一"),
            (d(2025, 5, 1), "劳动节"),
            (d(2025, 5, 5), "佛诞"),
            (d(2025, 5, 31), "端午节"),
            (d(2025, 7, 1), "香港特别行政区成立纪念日"),
            (d(2025, 10, 1), "国庆日"),
            (d(2025, 10, 7), "中秋节翌日"),
            (d(2025, 10, 29), "重阳节"),
            (d(2025, 12, 25), "圣诞节"),
            (d(2025, 12, 26), "圣诞节后第一个工作日"),
        ])
    )

    private static let hongKong2026 = year(
        2026,
        document: "GovHK General holidays for 2026",
        rest: named([
            (d(2026, 1, 1), "元旦"),
            (d(2026, 2, 17), "农历年初一"),
            (d(2026, 2, 18), "农历年初二"),
            (d(2026, 2, 19), "农历年初三"),
            (d(2026, 4, 3), "耶稣受难节"),
            (d(2026, 4, 4), "耶稣受难节翌日"),
            (d(2026, 4, 6), "清明节翌日"),
            (d(2026, 4, 7), "复活节星期一翌日"),
            (d(2026, 5, 1), "劳动节"),
            (d(2026, 5, 25), "佛诞翌日"),
            (d(2026, 6, 19), "端午节"),
            (d(2026, 7, 1), "香港特别行政区成立纪念日"),
            (d(2026, 9, 26), "中秋节翌日"),
            (d(2026, 10, 1), "国庆日"),
            (d(2026, 10, 19), "重阳节翌日"),
            (d(2026, 12, 25), "圣诞节"),
            (d(2026, 12, 26), "圣诞节后第一个工作日"),
        ])
    )

    private static let hongKong2027 = year(
        2027,
        document: "GovHK General holidays for 2027",
        rest: named([
            (d(2027, 1, 1), "元旦"),
            (d(2027, 2, 6), "农历年初一"),
            (d(2027, 2, 8), "农历年初三"),
            (d(2027, 2, 9), "农历年初四"),
            (d(2027, 3, 26), "耶稣受难节"),
            (d(2027, 3, 27), "耶稣受难节翌日"),
            (d(2027, 3, 29), "复活节星期一"),
            (d(2027, 4, 5), "清明节"),
            (d(2027, 5, 1), "劳动节"),
            (d(2027, 5, 13), "佛诞"),
            (d(2027, 6, 9), "端午节"),
            (d(2027, 7, 1), "香港特别行政区成立纪念日"),
            (d(2027, 9, 16), "中秋节翌日"),
            (d(2027, 10, 1), "国庆日"),
            (d(2027, 10, 8), "重阳节"),
            (d(2027, 12, 25), "圣诞节"),
            (d(2027, 12, 27), "圣诞节后第一个工作日"),
        ])
    )

    // MARK: - 台湾行政院人事行政总处办公日历表

    private static let taiwan2025 = year(
        2025,
        document: "行政院人事行政总处 114 年办公日历表（修正版）",
        rest: named([
            (d(2025, 1, 1), "开国纪念日"),
            (d(2025, 1, 27), "小年夜"),
            (d(2025, 1, 28), "除夕"),
            (d(2025, 1, 29), "春节"),
            (d(2025, 1, 30), "春节"),
            (d(2025, 1, 31), "春节"),
            (d(2025, 2, 28), "和平纪念日"),
            (d(2025, 4, 3), "补假"),
            (d(2025, 4, 4), "儿童节及民族扫墓节"),
            (d(2025, 5, 30), "补假"),
            (d(2025, 5, 31), "端午节"),
            (d(2025, 9, 28), "孔子诞辰纪念日"),
            (d(2025, 9, 29), "补假"),
            (d(2025, 10, 6), "中秋节"),
            (d(2025, 10, 10), "国庆日"),
            (d(2025, 10, 24), "补假"),
            (d(2025, 10, 25), "台湾光复暨金门古宁头大捷纪念日"),
            (d(2025, 12, 25), "行宪纪念日"),
        ]),
        makeup: [d(2025, 2, 8)]
    )

    private static let taiwan2026 = year(
        2026,
        document: "行政院人事行政总处 115 年办公日历表",
        rest: named([
            (d(2026, 1, 1), "开国纪念日"),
            (d(2026, 2, 15), "小年夜"),
            (d(2026, 2, 16), "除夕"),
            (d(2026, 2, 17), "春节"),
            (d(2026, 2, 18), "春节"),
            (d(2026, 2, 19), "春节"),
            (d(2026, 2, 20), "补假"),
            (d(2026, 2, 27), "补假"),
            (d(2026, 2, 28), "和平纪念日"),
            (d(2026, 4, 3), "补假"),
            (d(2026, 4, 4), "儿童节"),
            (d(2026, 4, 5), "清明节"),
            (d(2026, 4, 6), "补假"),
            (d(2026, 5, 1), "劳动节"),
            (d(2026, 6, 19), "端午节"),
            (d(2026, 9, 25), "中秋节"),
            (d(2026, 9, 28), "孔子诞辰纪念日/教师节"),
            (d(2026, 10, 9), "补假"),
            (d(2026, 10, 10), "国庆日"),
            (d(2026, 10, 25), "台湾光复暨金门古宁头大捷纪念日"),
            (d(2026, 10, 26), "补假"),
            (d(2026, 12, 25), "行宪纪念日"),
        ])
    )

    private static let taiwan2027 = year(
        2027,
        document: "行政院人事行政总处 116 年办公日历表",
        rest: named([
            (d(2027, 1, 1), "开国纪念日"),
            (d(2027, 2, 4), "小年夜"),
            (d(2027, 2, 5), "除夕"),
            (d(2027, 2, 6), "春节"),
            (d(2027, 2, 7), "春节"),
            (d(2027, 2, 8), "春节"),
            (d(2027, 2, 9), "补假"),
            (d(2027, 2, 10), "补假"),
            (d(2027, 2, 28), "和平纪念日"),
            (d(2027, 3, 1), "补假"),
            (d(2027, 4, 4), "儿童节"),
            (d(2027, 4, 5), "清明节"),
            (d(2027, 4, 6), "补假"),
            (d(2027, 4, 30), "补假"),
            (d(2027, 5, 1), "劳动节"),
            (d(2027, 6, 9), "端午节"),
            (d(2027, 9, 15), "中秋节"),
            (d(2027, 9, 28), "孔子诞辰纪念日/教师节"),
            (d(2027, 10, 10), "国庆日"),
            (d(2027, 10, 11), "补假"),
            (d(2027, 10, 25), "台湾光复暨金门古宁头大捷纪念日"),
            (d(2027, 12, 24), "补假"),
            (d(2027, 12, 25), "行宪纪念日"),
            (d(2027, 12, 31), "补假"),
        ])
    )

    // MARK: - 美国联邦法定节假日 OPM，含观察日

    private static let unitedStates2025 = year(
        2025,
        document: "OPM Federal Holidays 2025",
        rest: named([
            (d(2025, 1, 1), "元旦"),
            (d(2025, 1, 20), "马丁路德金日"),
            (d(2025, 2, 17), "总统日"),
            (d(2025, 5, 26), "阵亡将士纪念日"),
            (d(2025, 6, 19), "六月节"),
            (d(2025, 7, 4), "独立日"),
            (d(2025, 9, 1), "劳动节"),
            (d(2025, 10, 13), "哥伦布日"),
            (d(2025, 11, 11), "退伍军人节"),
            (d(2025, 11, 27), "感恩节"),
            (d(2025, 12, 25), "圣诞节"),
        ])
    )

    private static let unitedStates2026 = year(
        2026,
        document: "OPM Federal Holidays 2026",
        rest: named([
            (d(2026, 1, 1), "元旦"),
            (d(2026, 1, 19), "马丁路德金日"),
            (d(2026, 2, 16), "总统日"),
            (d(2026, 5, 25), "阵亡将士纪念日"),
            (d(2026, 6, 19), "六月节"),
            (d(2026, 7, 3), "独立日观察日"),
            (d(2026, 7, 4), "独立日"),
            (d(2026, 9, 7), "劳动节"),
            (d(2026, 10, 12), "哥伦布日"),
            (d(2026, 11, 11), "退伍军人节"),
            (d(2026, 11, 26), "感恩节"),
            (d(2026, 12, 25), "圣诞节"),
        ])
    )

    private static let unitedStates2027 = year(
        2027,
        document: "OPM Federal Holidays 2027",
        rest: named([
            (d(2027, 1, 1), "元旦"),
            (d(2027, 1, 18), "马丁路德金日"),
            (d(2027, 2, 15), "总统日"),
            (d(2027, 5, 31), "阵亡将士纪念日"),
            (d(2027, 6, 18), "六月节观察日"),
            (d(2027, 6, 19), "六月节"),
            (d(2027, 7, 4), "独立日"),
            (d(2027, 7, 5), "独立日观察日"),
            (d(2027, 9, 6), "劳动节"),
            (d(2027, 10, 11), "哥伦布日"),
            (d(2027, 11, 11), "退伍军人节"),
            (d(2027, 11, 25), "感恩节"),
            (d(2027, 12, 24), "圣诞节观察日"),
            (d(2027, 12, 25), "圣诞节"),
            (d(2027, 12, 31), "元旦观察日"),
        ])
    )

    // MARK: - 新加坡人力部公共假期，含补假

    private static let singapore2025 = year(
        2025,
        document: "MOM Public Holidays for 2025",
        rest: named([
            (d(2025, 1, 1), "元旦"),
            (d(2025, 1, 29), "农历新年"),
            (d(2025, 1, 30), "农历新年"),
            (d(2025, 3, 31), "开斋节"),
            (d(2025, 4, 18), "耶稣受难日"),
            (d(2025, 5, 1), "劳动节"),
            (d(2025, 5, 3), "投票日"),
            (d(2025, 5, 12), "卫塞节"),
            (d(2025, 6, 7), "哈芝节"),
            (d(2025, 8, 9), "国庆日"),
            (d(2025, 10, 20), "屠妖节"),
            (d(2025, 12, 25), "圣诞节"),
        ])
    )

    private static let singapore2026 = year(
        2026,
        document: "MOM Public Holidays for 2026",
        rest: named([
            (d(2026, 1, 1), "元旦"),
            (d(2026, 2, 17), "农历新年"),
            (d(2026, 2, 18), "农历新年"),
            (d(2026, 3, 21), "开斋节"),
            (d(2026, 4, 3), "耶稣受难日"),
            (d(2026, 5, 1), "劳动节"),
            (d(2026, 5, 27), "哈芝节"),
            (d(2026, 5, 31), "卫塞节"),
            (d(2026, 6, 1), "卫塞节补假"),
            (d(2026, 8, 9), "国庆日"),
            (d(2026, 8, 10), "国庆日补假"),
            (d(2026, 11, 8), "屠妖节"),
            (d(2026, 11, 9), "屠妖节补假"),
            (d(2026, 12, 25), "圣诞节"),
        ])
    )

    private static let singapore2027 = year(
        2027,
        document: "MOM Public Holidays for 2027",
        rest: named([
            (d(2027, 1, 1), "元旦"),
            (d(2027, 2, 6), "农历新年"),
            (d(2027, 2, 7), "农历新年"),
            (d(2027, 2, 8), "农历新年补假"),
            (d(2027, 3, 10), "开斋节"),
            (d(2027, 3, 26), "耶稣受难日"),
            (d(2027, 5, 1), "劳动节"),
            (d(2027, 5, 17), "哈芝节"),
            (d(2027, 5, 20), "卫塞节"),
            (d(2027, 8, 9), "国庆日"),
            (d(2027, 10, 28), "屠妖节"),
            (d(2027, 12, 25), "圣诞节"),
        ])
    )

    private static func year(
        _ year: Int,
        document: String,
        rest: [CivilDate: String],
        makeup: [CivilDate] = []
    ) -> OfficialHolidayYear {
        OfficialHolidayYear(
            year: year,
            document: document,
            restDays: rest,
            makeupWorkdays: Set(makeup)
        )
    }

    private static func merge(_ parts: [CivilDate: String]...) -> [CivilDate: String] {
        var rest: [CivilDate: String] = [:]
        for part in parts {
            rest.merge(part) { _, new in new }
        }
        return rest
    }

    private static func named(_ pairs: [(CivilDate, String)]) -> [CivilDate: String] {
        Dictionary(uniqueKeysWithValues: pairs)
    }

    private static func d(_ year: Int, _ month: Int, _ day: Int) -> CivilDate {
        CivilDate(year: year, month: month, day: day)
    }
}
