import SwiftUI
import JieqiCore

struct HomeView: View {
    @Environment(\.almanacNow) private var now

    var body: some View {
        DayPager(anchor: Almanac.day(on: now).date)
    }
}

/// 今日页和月历点开的某一天都从这里左右换日。左滑下一天，右滑前一天。
struct DayPager: View {
    let anchor: CivilDate
    var onBackToMonth: (() -> Void)? = nil

    @Environment(\.almanacNow) private var now
    @State private var visible: CivilDate
    @State private var step = 1

    init(anchor: CivilDate, onBackToMonth: (() -> Void)? = nil) {
        self.anchor = anchor
        self.onBackToMonth = onBackToMonth
        _visible = State(initialValue: anchor)
    }

    private var today: CivilDate {
        Almanac.day(on: now).date
    }

    var body: some View {
        DayPageView(
            day: Almanac.day(year: visible.year, month: visible.month, day: visible.day),
            onBack: onBackToMonth,
            onReturnToToday: visible == today ? nil : { move(to: today) }
        )
        .id(visible)
        .transition(.asymmetric(
            insertion: .move(edge: step > 0 ? .trailing : .leading),
            removal: .move(edge: step > 0 ? .leading : .trailing)
        ))
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .simultaneousGesture(dayDrag)
        .accessibilityAction(named: "下一天") { shift(by: 1) }
        .accessibilityAction(named: "前一天") { shift(by: -1) }
    }

    private var dayDrag: some Gesture {
        DragGesture(minimumDistance: 20, coordinateSpace: .local)
            .onEnded { value in
                let across = value.translation.width
                let down = abs(value.translation.height)
                guard abs(across) > down, abs(across) > 48 else { return }
                shift(by: across < 0 ? 1 : -1)
            }
    }

    private func shift(by days: Int) {
        step = days
        withAnimation(.easeInOut(duration: 0.22)) {
            visible = Almanac.adding(days: days, to: visible)
        }
    }

    private func move(to date: CivilDate) {
        let origin = Almanac.date(year: visible.year, month: visible.month, day: visible.day)
        let target = Almanac.date(year: date.year, month: date.month, day: date.day)
        step = target < origin ? -1 : 1
        withAnimation(.easeInOut(duration: 0.22)) {
            visible = date
        }
    }
}

/// 一天的版式。月历进来时有返回；离开今天时可以回到今天。
struct DayPageView: View {
    let day: DayDetail
    var onBack: (() -> Void)? = nil
    var onReturnToToday: (() -> Void)? = nil

    @Environment(\.colorScheme) private var scheme
    @Environment(\.openIntroOnLaunch) private var openIntroOnLaunch
    @Environment(\.openQuoteOnLaunch) private var openQuoteOnLaunch
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @EnvironmentObject private var holidays: HolidaySettings
    @State private var activeSheet: DaySheet?

    var body: some View {
        Group {
            if horizontalSizeClass == .regular && verticalSizeClass == .compact {
                wideDayLayout
            } else {
                stackedDayLayout
            }
        }
        .foregroundStyle(Theme.ink(scheme))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(Theme.paper(scheme))
        .contentShape(Rectangle())
        .sheet(item: $activeSheet) { sheet in
            switch sheet {
            case .term:
                TermDetailSheet(
                    moment: day.presentsOwnPlate ? day.currentTerm : day.nextTerm,
                    festivals: day.presentsOwnPlate ? day.festivals : [],
                    featuredFestival: day.featuredFestival
                )
                .presentationDetents([.medium, .large])
            case .intro:
                if let intro = day.pageIntro {
                    IntroSheet(title: intro.title, detail: intro.detail)
                }
            case .quote:
                QuoteSheet(quote: DailyQuotes.quote(on: day.date))
            }
        }
        .onAppear {
            if openIntroOnLaunch, day.pageIntro != nil {
                activeSheet = .intro
            } else if openQuoteOnLaunch, !day.presentsOwnPlate {
                activeSheet = .quote
            }
        }
    }

    private var textBlock: some View {
        VStack(alignment: .leading, spacing: 3) {
            if onBack != nil || onReturnToToday != nil {
                HStack(spacing: 8) {
                    if let onBack {
                        Button(action: onBack) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("月历")
                            }
                            .font(.system(size: 17))
                            .foregroundStyle(Theme.cinnabar(scheme))
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("返回月历")
                        .accessibilityIdentifier("back-to-month")
                    }
                    Spacer(minLength: 0)
                    if let onReturnToToday {
                        Button(action: onReturnToToday) {
                            Text("回到今天")
                                .font(.system(size: 15))
                                .foregroundStyle(Theme.cinnabar(scheme))
                                .frame(minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("back-to-today")
                    }
                }
            }
            Text("素历")
                .font(.custom(Theme.serif, size: 18))
            Text(verbatim: day.gregorianText)
                .font(.custom(Theme.serif, size: 26))
                .padding(.top, 2)
                .accessibilityIdentifier("day-gregorian")
            Text(day.weekdayLabel)
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondary(scheme))
            Text(day.lunarDateLine)
                .font(.custom(Theme.serif, size: 20))
                .padding(.top, 1)
                .accessibilityIdentifier("day-lunar")
            Text(day.ganZhiLine)
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondary(scheme))
                .accessibilityIdentifier("day-ganzhi")
            dutyLine
            DayNotesPanel(date: day.date, compact: true)
                .padding(.top, 8)

            if day.presentsOwnPlate {
                plateBlock
            } else {
                intervalBlock
            }
        }
    }

    private var plateBlock: some View {
        VStack(alignment: .leading, spacing: 2) {
            if day.featuredFestival != nil {
                Text("节日")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.cinnabar(scheme))
                    .padding(.top, 6)
            }
            Button {
                activeSheet = .term
            } label: {
                Text(day.heroTitle)
                    .font(.custom(Theme.serif, size: 56))
                    .foregroundStyle(Theme.ink(scheme))
                    .lineLimit(1)
                    .minimumScaleFactor(0.45)
                    .padding(.top, day.featuredFestival == nil ? 4 : 0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(day.heroTitle)

            Text(verbatim: day.termTimeLine)
                .font(.system(size: 14))
            Text(verbatim: day.untilNextTermLine)
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondary(scheme))
            if day.featuredFestival != nil {
                Text("节气 \(day.currentTerm.term.name)")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.secondary(scheme))
            }
            if let intro = day.pageIntro {
                Button {
                    activeSheet = .intro
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(intro.summary)
                            .font(.system(size: 14))
                            .foregroundStyle(Theme.secondary(scheme))
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                        HStack(spacing: 2) {
                            Text("展开")
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.cinnabar(scheme))
                    }
                    .padding(.top, 6)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("day-intro")
            }
        }
    }

    private var intervalBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: day.sinceTermLine)
                .font(.custom(Theme.serif, size: 32))
                .foregroundStyle(Theme.ink(scheme))
                .padding(.top, 8)
                .accessibilityIdentifier("since-term")
            Button {
                activeSheet = .term
            } label: {
                Text(verbatim: day.untilNextTermLine)
                    .font(.custom(Theme.serif, size: 22))
                    .foregroundStyle(Theme.cinnabar(scheme))
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(day.intervalLine)
            .accessibilityIdentifier("until-next-term")
            intervalExtras
        }
    }

    private var intervalExtras: some View {
        let phase = MoonPhase.of(lunarDay: day.lunarDay)
        let quote = DailyQuotes.quote(on: day.date)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .center, spacing: 12) {
                MoonDisc(lunarDay: day.lunarDay)
                    .frame(width: 54, height: 54)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("月相")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary(scheme))
                    Text(phase.rawValue)
                        .font(.custom(Theme.serif, size: 20))
                        .foregroundStyle(Theme.ink(scheme))
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 18)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("moon-phase")
            .accessibilityLabel("月相 \(phase.rawValue)")

            Button {
                activeSheet = .quote
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text("每日一句")
                        .font(.system(size: 12))
                        .foregroundStyle(Theme.secondary(scheme))
                    Text("「\(quote.text)」")
                        .font(.custom(Theme.serif, size: 18))
                        .foregroundStyle(Theme.ink(scheme))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                    Text("—\(quote.source)")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.secondary(scheme))
                        .lineLimit(2)
                }
                .padding(.top, 16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("daily-quote")
        }
    }

    private var stackedDayLayout: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .vertical) {
                paddedTextBlock
                ScrollView(showsIndicators: false) {
                    paddedTextBlock
                }
            }
            .layoutPriority(1)
            if day.illustrationPinyin.isEmpty {
                Spacer(minLength: 0)
            } else {
                // 只占用文字块和标签栏之间的安全区。整张按比例放进这块，主体不被菜单挡住。
                GeometryReader { geo in
                    IllustrationImage(pinyin: day.illustrationPinyin, fits: true)
                        .frame(width: max(geo.size.width - 16, 0), height: max(geo.size.height - 8, 0))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(maxWidth: .infinity, minHeight: 132, maxHeight: .infinity)
                .padding(.bottom, 4)
                .accessibilityHidden(true)
            }
        }
    }

    private var paddedTextBlock: some View {
        textBlock
            .frame(maxWidth: horizontalSizeClass == .regular ? 720 : .infinity, alignment: .leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, horizontalSizeClass == .regular ? 36 : 20)
            .padding(.top, 4)
            .padding(.bottom, 6)
            .background(Theme.paper(scheme))
    }

    /// iPad 横屏：文字在左，插画在右，避免扁长屏幕把图压成一条。
    private var wideDayLayout: some View {
        HStack(alignment: .top, spacing: 12) {
            ScrollView {
                textBlock
                    .padding(.horizontal, 28)
                    .padding(.top, 8)
                    .padding(.bottom, 16)
            }
            .frame(maxWidth: 460)
            if day.illustrationPinyin.isEmpty {
                Spacer(minLength: 0)
            } else {
                GeometryReader { geo in
                    IllustrationImage(pinyin: day.illustrationPinyin, fits: true)
                        .frame(width: max(geo.size.width - 12, 0), height: max(geo.size.height - 12, 0))
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .accessibilityHidden(true)
            }
        }
        .padding(.bottom, 4)
    }

    private var dutyLine: some View {
        let duty = OfficialHolidays.duty(on: day, region: holidays.resolvedRegion)
        return Group {
            if let name = duty.holidayName {
                Text("法定节假日 · \(name)")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.restInk(scheme))
                    .padding(.top, 4)
                    .accessibilityIdentifier("day-holiday-name")
            } else if case .makeupWorkday = duty {
                Text("调休补班")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.ink(scheme))
                    .padding(.top, 4)
                    .accessibilityIdentifier("day-makeup-work")
            } else if duty.isRest {
                Text("休息日")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.restInk(scheme))
                    .padding(.top, 4)
            }
        }
    }
}

struct TermDetailScreen: View {
    @Environment(\.almanacNow) private var now

    private var day: DayDetail { Almanac.day(on: now) }

    var body: some View {
        TermDetailContent(
            moment: day.currentTerm,
            festivals: day.festivals,
            featuredFestival: day.featuredFestival
        )
    }
}

struct TermDetailSheet: View {
    let moment: SolarTermMoment
    let festivals: [Festival]
    var featuredFestival: Festival?

    var body: some View {
        TermDetailContent(
            moment: moment,
            festivals: festivals,
            featuredFestival: featuredFestival
        )
    }
}

struct TermDetailContent: View {
    let moment: SolarTermMoment
    let festivals: [Festival]
    var featuredFestival: Festival?

    private var platePinyin: String {
        featuredFestival?.pinyin ?? moment.term.pinyin
    }

    private var plateTitle: String {
        featuredFestival?.name ?? moment.term.name
    }

    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var plateHeight: CGFloat {
        if horizontalSizeClass == .regular && verticalSizeClass == .compact {
            return 280
        }
        if horizontalSizeClass == .regular {
            return 440
        }
        return 360
    }

    var body: some View {
        let paper = Theme.paper(scheme)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    IllustrationImage(pinyin: platePinyin, fits: horizontalSizeClass == .regular)
                        .frame(height: plateHeight)
                        .frame(maxWidth: .infinity)
                        .clipped()
                    LinearGradient(
                        stops: [
                            .init(color: paper.opacity(0), location: 0),
                            .init(color: paper.opacity(0.55), location: 0.35),
                            .init(color: paper, location: 0.62),
                            .init(color: paper, location: 1),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 200)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .allowsHitTesting(false)
                    VStack(alignment: .leading, spacing: 4) {
                        if featuredFestival != nil {
                            Text("节日")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.cinnabar(scheme))
                        }
                        Text(plateTitle)
                            .font(.custom(Theme.serif, size: 52))
                            .foregroundStyle(Theme.ink(scheme))
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 8)
                }

                VStack(alignment: .leading, spacing: 14) {
                    if let festival = featuredFestival {
                        Text(festival.note)
                            .font(.system(size: 17))
                            .fixedSize(horizontal: false, vertical: true)
                        Text("当日节气 \(moment.term.name)")
                            .font(.custom(Theme.serif, size: 22))
                            .padding(.top, 6)
                    }
                    Text("交节 \(moment.date.text) \(moment.timeText)")
                        .font(.system(size: 17))
                    Text(AppCopy.timeNote)
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.secondary(scheme))
                    Text(moment.term.summary)
                        .font(.system(size: 17))
                        .fixedSize(horizontal: false, vertical: true)
                    if featuredFestival == nil {
                        ForEach(festivals) { festival in
                            Text(festival.name)
                                .font(.custom(Theme.serif, size: 22))
                                .padding(.top, 8)
                            Text(festival.note)
                                .font(.system(size: 15))
                                .foregroundStyle(Theme.secondary(scheme))
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(24)
                .frame(maxWidth: 720, alignment: .leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .background(paper)
        .foregroundStyle(Theme.ink(scheme))
    }
}

private enum DaySheet: Identifiable {
    case term
    case intro
    case quote

    var id: Self { self }
}

struct IntroSheet: View {
    let title: String
    let detail: String

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(title)
                    .font(.custom(Theme.serif, size: 36))
                Text(detail)
                    .font(.system(size: 17))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("intro-detail")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .background(Theme.paperLight)
        .foregroundStyle(Theme.ink)
        .preferredColorScheme(.light)
        .presentationDetents([.medium, .large])
        .presentationBackground(Theme.paperLight)
        .presentationDragIndicator(.visible)
    }
}

struct QuoteSheet: View {
    let quote: DailyQuote

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("每日一句")
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.inkSoft)
                Text(quote.text)
                    .font(.custom(Theme.serif, size: 28))
                    .fixedSize(horizontal: false, vertical: true)
                Text(quote.source)
                    .font(.system(size: 15))
                    .foregroundStyle(Theme.inkSoft)
                Text(quote.explanation)
                    .font(.system(size: 17))
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("quote-detail")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
        }
        .background(Theme.paperLight)
        .foregroundStyle(Theme.ink)
        .preferredColorScheme(.light)
        .presentationDetents([.medium, .large])
        .presentationBackground(Theme.paperLight)
        .presentationDragIndicator(.visible)
    }
}
