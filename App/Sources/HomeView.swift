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
    @State private var showDetail = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            textBlock
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 8)
                .padding(.bottom, 16)
                .background(alignment: .bottom) {
                    // 整块文字都压在素纸上，渐变只从最后一行下面才透出插画。
                    Theme.paper(scheme)
                        .padding(.horizontal, -24)
                        .padding(.top, -80)
                        .padding(.bottom, -8)
                        .overlay(alignment: .bottom) {
                            LinearGradient(
                                colors: [Theme.paper(scheme), Theme.paper(scheme).opacity(0)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                            .frame(height: 72)
                            .padding(.horizontal, -24)
                            .offset(y: 72)
                        }
                        .ignoresSafeArea(edges: .top)
                        .allowsHitTesting(false)
                }
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.ink(scheme))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .background {
            GeometryReader { geo in
                let paper = Theme.paper(scheme)
                ZStack(alignment: .bottom) {
                    paper
                    if !day.illustrationPinyin.isEmpty {
                        IllustrationImage(pinyin: day.illustrationPinyin)
                            .frame(width: geo.size.width, height: geo.size.height * 0.58)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                            .clipped()
                            .overlay(alignment: .top) {
                                LinearGradient(
                                    colors: [paper, paper.opacity(0)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                                .frame(height: 88)
                            }
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
            }
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
        .sheet(isPresented: $showDetail) {
            TermDetailSheet(
                moment: day.presentsOwnPlate ? day.currentTerm : day.nextTerm,
                festivals: day.presentsOwnPlate ? day.festivals : [],
                featuredFestival: day.featuredFestival
            )
            .presentationDetents([.medium, .large])
        }
    }

    private var textBlock: some View {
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
            if !day.illustrationPinyin.isEmpty && IllustrationStore.hasDedicatedImage(day.illustrationPinyin) {
                Text(AppCopy.aiMark)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.secondary(scheme))
            }
            Text(verbatim: day.gregorianText)
                .font(.custom(Theme.serif, size: 30))
                .padding(.top, 8)
                .accessibilityIdentifier("day-gregorian")
            Text(day.weekdayLabel)
                .font(.system(size: 15))
                .foregroundStyle(Theme.secondary(scheme))
            Text(day.lunarDateLine)
                .font(.custom(Theme.serif, size: 22))
                .padding(.top, 2)
                .accessibilityIdentifier("day-lunar")
            Text(day.ganZhiLine)
                .font(.system(size: 14))
                .foregroundStyle(Theme.secondary(scheme))
                .accessibilityIdentifier("day-ganzhi")

            if day.presentsOwnPlate {
                plateBlock
            } else {
                intervalBlock
            }
        }
    }

    private var plateBlock: some View {
        VStack(alignment: .leading, spacing: 5) {
            if day.featuredFestival != nil {
                Text("节日")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.cinnabar(scheme))
                    .padding(.top, 12)
            }
            Button {
                showDetail = true
            } label: {
                Text(day.heroTitle)
                    .font(.custom(Theme.serif, size: 72))
                    .foregroundStyle(Theme.ink(scheme))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .padding(.top, day.featuredFestival == nil ? 12 : 0)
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
        }
    }

    private var intervalBlock: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(verbatim: day.sinceTermLine)
                .font(.custom(Theme.serif, size: 32))
                .foregroundStyle(Theme.ink(scheme))
                .padding(.top, 16)
                .accessibilityIdentifier("since-term")
            Button {
                showDetail = true
            } label: {
                Text(verbatim: day.untilNextTermLine)
                    .font(.custom(Theme.serif, size: 22))
                    .foregroundStyle(Theme.cinnabar(scheme))
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(day.intervalLine)
            .accessibilityIdentifier("until-next-term")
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

    var body: some View {
        let paper = Theme.paper(scheme)
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .bottomLeading) {
                    IllustrationImage(pinyin: platePinyin)
                        .frame(height: 360)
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
            }
        }
        .background(paper)
        .foregroundStyle(Theme.ink(scheme))
    }
}
