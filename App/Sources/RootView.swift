import SwiftUI

struct RootView: View {
    let launch: LaunchConfiguration
    @StateObject private var purchases = PurchaseManager()
    @StateObject private var notes = NoteLibrary()
    @StateObject private var holidays = HolidaySettings()

    var body: some View {
        Group {
            switch launch.screenshot {
            case .home, .festival, .dongzhi, .between:
                HomeView()
            case .term:
                TermDetailScreen()
            case .month:
                MonthCalendarView(
                    jumpedYear: launch.monthJumpYear,
                    jumpedMonth: launch.monthJumpMonth,
                    openMenu: launch.monthMenu
                )
            case .about:
                AboutView()
            case .widgets:
                WidgetPreviewView()
            case nil:
                TabView {
                    HomeView()
                        .tabItem { Label("今日", systemImage: "sun.max") }
                    MonthCalendarView()
                        .tabItem { Label("月历", systemImage: "calendar") }
                    AboutView()
                        .tabItem { Label("关于", systemImage: "info.circle") }
                }
                .tint(Theme.cinnabar)
            }
        }
        .environment(\.almanacNow, launch.now)
        .environment(\.openIntroOnLaunch, launch.openIntro)
        .environment(\.openQuoteOnLaunch, launch.openQuote)
        .environment(\.scrollAboutToEnd, launch.scrollAboutToEnd)
        .environmentObject(purchases)
        .environmentObject(notes)
        .environmentObject(holidays)
    }
}
