import SwiftUI

/// 素历只使用浅色素纸。系统深色模式也不换一套深色。
enum Theme {
    static let serif = "JieqiSong-Regular"
    static let ink = Color(red: 0.165, green: 0.125, blue: 0.078)
    static let inkSoft = Color(red: 0.42, green: 0.345, blue: 0.275)
    static let cinnabar = Color(red: 0.62, green: 0.23, blue: 0.16)
    /// 休息日数字。比朱砂更沉，避免月历上出现刺眼的红。
    static let restInk = Color(red: 0.50, green: 0.30, blue: 0.24)
    /// 补齐到首尾周的邻月日期。浅于当月，仍能在宣纸上认出来。
    static let adjacentInk = Color(red: 0.64, green: 0.59, blue: 0.52)
    /// 普通周末格子。浅暖灰，和宣纸原底拉开，但不抢法定假日。
    static let weekendWash = Color(red: 0.875, green: 0.812, blue: 0.706)
    /// 法定节假日格子。淡珊瑚暖调，比周末更深一层。
    static let holidayWash = Color(red: 0.925, green: 0.745, blue: 0.675)
    static let paperLight = Color(red: 0.953, green: 0.910, blue: 0.835)
    static let paperDeep = Color(red: 0.91, green: 0.84, blue: 0.74)

    static func ink(_: ColorScheme) -> Color { ink }

    static func secondary(_: ColorScheme) -> Color { inkSoft }

    static func cinnabar(_: ColorScheme) -> Color { cinnabar }

    static func restInk(_: ColorScheme) -> Color { restInk }

    static func adjacentInk(_: ColorScheme) -> Color { adjacentInk }

    static func weekendWash(_: ColorScheme) -> Color { weekendWash }

    static func holidayWash(_: ColorScheme) -> Color { holidayWash }

    static func paper(_: ColorScheme) -> Color { paperLight }

    static func card(_: ColorScheme) -> Color { Color.white.opacity(0.45) }
}
