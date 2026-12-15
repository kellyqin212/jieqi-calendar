import SwiftUI
import JieqiCore

private struct AlmanacNowKey: EnvironmentKey {
    static let defaultValue = Date()
}

private struct OpenIntroKey: EnvironmentKey {
    static let defaultValue = false
}

private struct OpenQuoteKey: EnvironmentKey {
    static let defaultValue = false
}

private struct ScrollAboutToEndKey: EnvironmentKey {
    static let defaultValue = false
}

extension EnvironmentValues {
    var almanacNow: Date {
        get { self[AlmanacNowKey.self] }
        set { self[AlmanacNowKey.self] = newValue }
    }

    var openIntroOnLaunch: Bool {
        get { self[OpenIntroKey.self] }
        set { self[OpenIntroKey.self] = newValue }
    }

    var openQuoteOnLaunch: Bool {
        get { self[OpenQuoteKey.self] }
        set { self[OpenQuoteKey.self] = newValue }
    }

    var scrollAboutToEnd: Bool {
        get { self[ScrollAboutToEndKey.self] }
        set { self[ScrollAboutToEndKey.self] = newValue }
    }
}

struct LaunchConfiguration {
    enum Screen: String {
        case home
        case term
        case festival
        case month
        case about
        case widgets
        case dongzhi
        case between
    }

    enum MonthMenu: String {
        case year
        case month
    }

    var screenshot: Screen?
    var now: Date
    var monthMenu: MonthMenu?
    var monthJumpYear: Int?
    var monthJumpMonth: Int?
    var openIntro: Bool
    var openQuote: Bool
    var scrollAboutToEnd: Bool

    static func load() -> LaunchConfiguration {
        let arguments = ProcessInfo.processInfo.arguments
        let screen = value(after: "-screenshot", in: arguments).flatMap(Screen.init(rawValue:))
        let now = value(after: "-fixed-date", in: arguments).flatMap(Almanac.parse(dateString:)) ?? Date()
        let menu = value(after: "-month-menu", in: arguments).flatMap(MonthMenu.init(rawValue:))
        let jump = value(after: "-month-jump", in: arguments).flatMap(parseYearMonth)
        return LaunchConfiguration(
            screenshot: screen,
            now: now,
            monthMenu: menu,
            monthJumpYear: jump?.year,
            monthJumpMonth: jump?.month,
            openIntro: arguments.contains("-open-intro"),
            openQuote: arguments.contains("-open-quote"),
            scrollAboutToEnd: arguments.contains("-scroll-about-end")
        )
    }

    private static func parseYearMonth(_ value: String) -> (year: Int, month: Int)? {
        let parts = value.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 2, Almanac.supports(year: parts[0]), (1...12).contains(parts[1]) else { return nil }
        return (parts[0], parts[1])
    }

    private static func value(after flag: String, in arguments: [String]) -> String? {
        guard let index = arguments.firstIndex(of: flag), index + 1 < arguments.count else { return nil }
        return arguments[index + 1]
    }
}

@main
struct SuishiApp: App {
    private let launch = LaunchConfiguration.load()

    init() {
        FontRegistrar.register()
    }

    var body: some Scene {
        WindowGroup {
            RootView(launch: launch)
                .preferredColorScheme(.light)
        }
    }
}
