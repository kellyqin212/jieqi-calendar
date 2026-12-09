import SwiftUI
import JieqiCore

struct MonthCalendarView: View {
    @Environment(\.almanacNow) private var now
    @Environment(\.colorScheme) private var scheme
    @State private var page: YearMonth?
    @State private var openedDay: CivilDate?
    @State private var openMenu: LaunchConfiguration.MonthMenu?

    init(
        jumpedYear: Int? = nil,
        jumpedMonth: Int? = nil,
        openMenu: LaunchConfiguration.MonthMenu? = nil
    ) {
        let initial: YearMonth?
        if let jumpedYear, let jumpedMonth, Almanac.supports(year: jumpedYear), (1...12).contains(jumpedMonth) {
            initial = YearMonth(year: jumpedYear, month: jumpedMonth)
        } else {
            initial = nil
        }
        _page = State(initialValue: initial)
        _openMenu = State(initialValue: openMenu)
    }

    private var shown: YearMonth {
        page ?? YearMonth(date: Almanac.day(on: now).date)
    }

    private var monthPage: MonthPage {
        Almanac.month(year: shown.year, month: shown.month)
    }

    private var today: CivilDate {
        Almanac.day(on: now).date
    }

    var body: some View {
        ZStack {
            monthContent
                .accessibilityHidden(openedDay != nil)
                .allowsHitTesting(openedDay == nil)
            if let openedDay {
                DayPager(anchor: openedDay) {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        self.openedDay = nil
                    }
                }
                .id(openedDay)
                .transition(.move(edge: .trailing))
                .zIndex(1)
            }
        }
    }

    private var monthContent: some View {
        let page = monthPage
        return VStack(spacing: 12) {
            header
            weekdayHeader
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 7), spacing: 6) {
                ForEach(0..<page.leadingBlanks, id: \.self) { _ in
                    Color.clear.frame(height: 58)
                }
                ForEach(page.days, id: \.date) { day in
                    dayButton(day)
                }
            }
            legend
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .background(Theme.paper(scheme))
    }

    private var showingToday: Bool {
        shown.year == today.year && shown.month == today.month
    }

    private var header: some View {
        VStack(spacing: 2) {
            HStack(spacing: 4) {
                pagerButton(systemName: "chevron.left", label: "上个月", delta: -1)
                Spacer(minLength: 4)
                yearControl
                monthControl
                Spacer(minLength: 4)
                pagerButton(systemName: "chevron.right", label: "下个月", delta: 1)
            }
            if !showingToday {
                Button("回到今天") {
                    page = YearMonth(date: today)
                }
                .font(.system(size: 13))
                .foregroundStyle(Theme.cinnabar(scheme))
                .accessibilityIdentifier("month-back-to-today")
            }
        }
        .foregroundStyle(Theme.ink(scheme))
    }

    private var yearControl: some View {
        dropdown(title: "\(shown.year)年", identifier: "month-year-menu", menu: .year) {
            yearChoices
        }
    }

    private var monthControl: some View {
        dropdown(title: "\(shown.month)月", identifier: "month-month-menu", menu: .month) {
            monthChoices
        }
    }

    private func dropdown<Content: View>(
        title: String,
        identifier: String,
        menu: LaunchConfiguration.MonthMenu,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        Button {
            openMenu = menu
        } label: {
            HStack(spacing: 2) {
                Text(verbatim: title)
                    .font(.custom(Theme.serif, size: 26))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.secondary(scheme))
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
        .accessibilityIdentifier(identifier)
        .accessibilityHint("选择")
        .popover(
            isPresented: Binding(
                get: { openMenu == menu },
                set: { if !$0, openMenu == menu { openMenu = nil } }
            ),
            attachmentAnchor: .rect(.bounds),
            arrowEdge: .top
        ) {
            content()
                .presentationCompactAdaptation(.popover)
                .presentationBackground(Theme.paperLight)
        }
    }

    private var yearChoices: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(Almanac.supportedYears, id: \.self) { year in
                        choiceButton(title: "\(year)年", selected: year == shown.year, identifier: "year-option-\(year)") {
                            page = YearMonth(year: year, month: shown.month)
                            openMenu = nil
                        }
                        .id(year)
                    }
                }
            }
            .frame(width: 168, height: 320)
            .background(Theme.paperLight)
            .onAppear {
                DispatchQueue.main.async {
                    proxy.scrollTo(today.year, anchor: .center)
                }
            }
        }
    }

    private var monthChoices: some View {
        List {
            ForEach(1...12, id: \.self) { month in
                choiceButton(title: "\(month)月", selected: month == shown.month, identifier: "month-option-\(month)") {
                    page = YearMonth(year: shown.year, month: month)
                    openMenu = nil
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Theme.paperLight)
        .frame(width: 140, height: 320)
    }

    private func choiceButton(
        title: String,
        selected: Bool,
        identifier: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack {
                Text(verbatim: title)
                    .font(.system(size: 17))
                    .foregroundStyle(Theme.ink(scheme))
                Spacer(minLength: 8)
                if selected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Theme.cinnabar(scheme))
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Theme.paperLight)
        .accessibilityIdentifier(identifier)
        .accessibilityAddTraits(selected ? AccessibilityTraits.isSelected : [])
    }

    private func pagerButton(systemName: String, label: String, delta: Int) -> some View {
        Button {
            shift(by: delta)
        } label: {
            Image(systemName: systemName)
                .frame(width: 36, height: 36)
        }
        .buttonStyle(.plain)
        .disabled(!canShift(by: delta))
        .accessibilityLabel(label)
    }

    private var weekdayHeader: some View {
        HStack {
            ForEach(["一", "二", "三", "四", "五", "六", "日"], id: \.self) { name in
                Text(name)
                    .font(.system(size: 12))
                    .foregroundStyle(name == "日" ? Theme.cinnabar(scheme) : Theme.secondary(scheme))
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func dayButton(_ day: DayDetail) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) {
                openedDay = day.date
            }
        } label: {
            dayCell(day)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, minHeight: 58)
        .accessibilityLabel(accessibilityText(day))
        .accessibilityHint("查看这一天")
        .accessibilityIdentifier("month-day-\(day.date.year)-\(day.date.month)-\(day.date.day)")
    }

    private func dayCell(_ day: DayDetail) -> some View {
        let isToday = day.date == today
        return VStack(spacing: 1) {
            Text(verbatim: String(day.date.day))
                .font(.system(size: 15, weight: isToday ? .semibold : .regular))
                .foregroundStyle(isToday ? Theme.cinnabar(scheme) : Theme.ink(scheme))
            Text(day.markerText ?? " ")
                .font(.system(size: 9))
                .foregroundStyle(day.markerIsFestival ? Theme.cinnabar(scheme) : Theme.ink(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(day.lunarCellText)
                .font(.system(size: 9))
                .foregroundStyle(Theme.secondary(scheme))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, minHeight: 58)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isToday ? Theme.cinnabar.opacity(0.12) : Color.clear)
        )
    }

    private var legend: some View {
        HStack(spacing: 16) {
            Label("节气", systemImage: "circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.ink(scheme))
            Label("节日", systemImage: "circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.cinnabar(scheme))
            Spacer()
        }
        .padding(.top, 4)
        .labelStyle(LegendLabelStyle())
    }

    private func canShift(by months: Int) -> Bool {
        shifted(by: months) != nil
    }

    private func shift(by months: Int) {
        guard let next = shifted(by: months) else { return }
        page = next
    }

    private func shifted(by months: Int) -> YearMonth? {
        let current = shown
        var month = current.month + months
        var year = current.year
        while month < 1 {
            month += 12
            year -= 1
        }
        while month > 12 {
            month -= 12
            year += 1
        }
        guard Almanac.supports(year: year) else { return nil }
        return YearMonth(year: year, month: month)
    }

    private func accessibilityText(_ day: DayDetail) -> String {
        var text = "\(day.date.text)，\(day.lunarLine)"
        if let marker = day.markerText {
            text += "，\(marker)"
        }
        return text
    }
}

private struct YearMonth: Equatable {
    var year: Int
    var month: Int

    init(year: Int, month: Int) {
        self.year = year
        self.month = month
    }

    init(date: CivilDate) {
        year = date.year
        month = date.month
    }
}

private struct LegendLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 4) {
            configuration.icon.font(.system(size: 6))
            configuration.title
        }
    }
}
