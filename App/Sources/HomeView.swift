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
        .accessibilityIdentifier("day-page")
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

    @State private var showDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if onBack != nil || onReturnToToday != nil {
                HStack(spacing: 8) {
                    if let onBack {
                        Button(action: onBack) {
                            HStack(spacing: 4) {
                                Image(systemName: "chevron.left")
                                Text("月历")
                            }
                            .font(.system(size: 17))
                            .foregroundStyle(Theme.cinnabar)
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
                                .foregroundStyle(Theme.cinnabar)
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
            if IllustrationStore.hasDedicatedImage(day.illustrationPinyin) {
                Text(AppCopy.aiMark)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.inkSoft)
            }
            Text(verbatim: day.gregorianText)
                .font(.custom(Theme.serif, size: 30))
                .padding(.top, 8)
                .accessibilityIdentifier("day-gregorian")
            Text(day.weekdayLabel)
                .font(.system(size: 15))
                .foregroundStyle(Theme.inkSoft)
            Text(day.lunarDateLine)
                .font(.custom(Theme.serif, size: 22))
                .padding(.top, 2)
                .accessibilityIdentifier("day-lunar")
            Text(day.ganZhiLine)
                .font(.system(size: 14))
                .foregroundStyle(Theme.inkSoft)
                .accessibilityIdentifier("day-ganzhi")

            if day.featuredFestival != nil {
                Text("节日")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.cinnabar)
                    .padding(.top, 12)
            }
            Button {
                showDetail = true
            } label: {
                Text(day.heroTitle)
                    .font(.custom(Theme.serif, size: 72))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, day.featuredFestival == nil ? 12 : 0)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(day.heroTitle)

            Text(day.termTimeLine)
                .font(.system(size: 14))
            Text(day.nextTermLine)
                .font(.system(size: 14))
                .foregroundStyle(Theme.inkSoft)
            if day.featuredFestival != nil {
                Text("节气 \(day.currentTerm.term.name)")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.inkSoft)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.ink)
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .background {
            GeometryReader { geo in
                let width = geo.size.width
                let height = geo.size.height
                ZStack(alignment: .top) {
                    Theme.paperLight
                    IllustrationImage(pinyin: day.illustrationPinyin)
                        .frame(width: width, height: height * 0.78)
                        .frame(width: width, height: height, alignment: .bottom)
                        .clipped()
                    LinearGradient(
                        stops: [
                            .init(color: Theme.paperLight, location: 0),
                            .init(color: Theme.paperLight.opacity(0.94), location: 0.62),
                            .init(color: Theme.paperLight.opacity(0), location: 1),
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(width: width, height: height * 0.46)
                }
                .frame(width: width, height: height)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .sheet(isPresented: $showDetail) {
            TermDetailSheet(
                moment: day.currentTerm,
                festivals: day.festivals,
                featuredFestival: day.featuredFestival
            )
            .presentationDetents([.medium, .large])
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

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    IllustrationImage(pinyin: platePinyin)
                        .frame(height: 400)
                        .frame(maxWidth: .infinity)
                        .clipped()
                    LinearGradient(
                        colors: [
                            Theme.paperLight.opacity(0),
                            Theme.paperLight.opacity(0.15),
                            Theme.paperLight,
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 150)
                    .frame(maxHeight: .infinity, alignment: .bottom)
                    .allowsHitTesting(false)
                    VStack(alignment: .leading, spacing: 4) {
                        if featuredFestival != nil {
                            Text("节日")
                                .font(.system(size: 14))
                                .foregroundStyle(Theme.cinnabar)
                        }
                        Text(plateTitle)
                            .font(.custom(Theme.serif, size: 52))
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
                        .foregroundStyle(Theme.inkSoft)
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
                                .foregroundStyle(Theme.inkSoft)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .padding(24)
            }
        }
        .background(Theme.paperLight)
        .foregroundStyle(Theme.ink)
    }
}
