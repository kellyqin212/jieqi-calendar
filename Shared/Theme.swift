import SwiftUI

/// 素历只使用浅色素纸。系统深色模式也不换一套深色。
enum Theme {
    static let serif = "JieqiSong-Regular"
    static let ink = Color(red: 0.165, green: 0.125, blue: 0.078)
    static let inkSoft = Color(red: 0.42, green: 0.345, blue: 0.275)
    static let cinnabar = Color(red: 0.62, green: 0.23, blue: 0.16)
    static let paperLight = Color(red: 0.953, green: 0.910, blue: 0.835)
    static let paperDeep = Color(red: 0.91, green: 0.84, blue: 0.74)

    static func ink(_: ColorScheme) -> Color { ink }

    static func secondary(_: ColorScheme) -> Color { inkSoft }

    static func cinnabar(_: ColorScheme) -> Color { cinnabar }

    static func paper(_: ColorScheme) -> Color { paperLight }

    static func card(_: ColorScheme) -> Color { Color.white.opacity(0.45) }
}
