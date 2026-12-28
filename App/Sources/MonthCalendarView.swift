import SwiftUI
import JieqiCore

struct MonthCalendarView: View {
    @Environment(\.almanacNow) private var now
    @Environment(\.colorScheme) private var scheme
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @EnvironmentObject private var notes: NoteLibrary
    @EnvironmentObject private var holidays: HolidaySettings
    @State private var page: YearMonth?
    @State private var openedDay: CivilDate?
    @State private var selectedDay: CivilDate?
    @State private var openMenu: LaunchConfiguration.MonthMenu?
    @State private var monthStep = 1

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

    private var focusedDay: CivilDate {
        if let selectedDay, selectedDay.year == shown.year, selectedDay.month == shown.month {
            return selectedDay
        }
        if today.year == shown.year, today.month == shown.month {
            return today
        }
        return CivilDate(year: shown.year, month: shown.month, day: 1)
    }

    private var cellHeight: CGFloat {
        horizontalSizeClass == .regular ? 76 : 58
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
        return ScrollView {
            VStack(spacing: 12) {
                header
                weekdayHeader
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: horizontalSizeClass == .regular ? 8 : 5), count: 7),
                    spacing: horizontalSizeClass == .regular ? 8 : 6
                ) {
                    ForEach(page.cells) { cell in
                        dayButton(cell)
                    }
                }
                .id("\(shown.year)-\(shown.month)")
                legend
                selectedSummary
                DayNotesPanel(date: focusedDay, compact: true)
            }
            .padding(.horizontal, horizontalSizeClass == .regular ? 28 : 16)
            .padding(.top, 12)
            .padding(.bottom, 20)
            .frame(maxWidth: 820)
            .frame(maxWidth: .infinity)
        }
        .background(Theme.paper(scheme))
        .simultaneousGesture(monthDrag)
        .accessibilityAction(named: "下个月") { shift(by: 1) }
        .accessibilityAction(named: "上个月") { shift(by: -1) }
    }

    private var monthDrag: some Gesture {
        DragGesture(minimumDistance: 24, coordinateSpace: .local)
            .onEnded { value in
                let across = value.translation.width
                let down = abs(value.translation.height)
                guard abs(across) > down, abs(across) > 56 else { return }
                shift(by: across < 0 ? 1 : -1)
            }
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
                    selectedDay = today
                }
                .font(.system(size: 13))
                .foregroundStyle(Theme.cinnabar(scheme))
                .accessibilityIdentifier("month-back-to-today")
            }
            holidayRegionMenu
        }
        .foregroundStyle(Theme.ink(scheme))
    }

    private var holidayRegionMenu: some View {
        Menu {
            ForEach(HolidayRegionPreference.allCases) { option in
                Button {
                    holidays.preference = option
                } label: {
                    if holidays.preference == option {
                        Label(holidayMenuTitle(for: option), systemImage: "checkmark")
                    } else {
                        Text(holidayMenuTitle(for: option))
                    }
                }
                .accessibilityIdentifier("month-holiday-region-\(option.rawValue)")
            }
        } label: {
            HStack(spacing: 4) {
                Text("法定节假日")
                    .foregroundStyle(Theme.secondary(scheme))
                Text(holidays.resolvedRegion.compactTitle)
                    .foregroundStyle(Theme.ink(scheme))
                Image(systemName: "chevron.down")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.secondary(scheme))
                    .accessibilityHidden(true)
            }
            .font(.system(size: horizontalSizeClass == .regular ? 15 : 13))
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(Theme.card(scheme))
            .clipShape(Capsule())
            .frame(minHeight: 36)
            .contentShape(Rectangle())
        }
        .accessibilityIdentifier("month-holiday-region-menu")
        .accessibilityLabel("法定节假日地区，当前\(holidays.resolvedRegion.compactTitle)")
        .accessibilityHint("选择法定节假日地区")
        .padding(.top, 4)
    }

    private func holidayMenuTitle(for option: HolidayRegionPreference) -> String {
        if option == .automatic {
            return "自动（跟随系统 · 当前：\(holidays.systemRegionTitle)）"
        }
        return option.title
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
                    .font(.custom(Theme.serif, size: horizontalSizeClass == .regular ? 30 : 26))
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
                    .foregroundStyle(name == "六" || name == "日" ? Theme.restInk(scheme) : Theme.secondary(scheme))
                    .frame(maxWidth: .infinity)
            }
        }
    }

    private func dayButton(_ cell: MonthCell) -> some View {
        let day = cell.day
        return Button {
            if cell.inMonth {
                selectedDay = day.date
                withAnimation(.easeInOut(duration: 0.25)) {
                    openedDay = day.date
                }
            } else if Almanac.supports(year: day.date.year) {
                monthStep = day.date < CivilDate(year: shown.year, month: shown.month, day: 1) ? -1 : 1
                withAnimation(.easeInOut(duration: 0.22)) {
                    page = YearMonth(date: day.date)
                    selectedDay = day.date
                }
            }
        } label: {
            dayCell(cell)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .frame(maxWidth: .infinity, minHeight: cellHeight)
        .accessibilityLabel(accessibilityText(cell))
        .accessibilityHint(cell.inMonth ? "查看这一天" : "转到这一天所属的月份")
        .accessibilityIdentifier("month-day-\(day.date.year)-\(day.date.month)-\(day.date.day)")
    }

    private func dayCell(_ cell: MonthCell) -> some View {
        let day = cell.day
        let isToday = day.date == today
        let isSelected = day.date == focusedDay && cell.inMonth
        let duty = OfficialHolidays.duty(on: day, region: holidays.resolvedRegion)
        let numberColor = dayNumberColor(cell: cell, duty: duty, isToday: isToday)
        _ = notes.revision
        return ZStack(alignment: .topTrailing) {
            VStack(spacing: 1) {
                Text(verbatim: String(day.date.day))
                    .font(.system(size: horizontalSizeClass == .regular ? 18 : 15, weight: isToday ? .semibold : .regular))
                    .foregroundStyle(numberColor)
                Text(day.markerText ?? " ")
                    .font(.system(size: 9))
                    .foregroundStyle(markerColor(day: day, inMonth: cell.inMonth))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(day.lunarCellText)
                    .font(.system(size: 9))
                    .foregroundStyle(cell.inMonth ? Theme.secondary(scheme) : Theme.adjacentInk(scheme))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                HStack(spacing: 3) {
                    if notes.hasNotes(on: day.date) {
                        Circle()
                            .fill(notes.hasReminder(on: day.date) ? Theme.cinnabar(scheme) : Theme.secondary(scheme))
                            .frame(width: 5, height: 5)
                            .accessibilityHidden(true)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: cellHeight)
            if let badge = duty.badge {
                Text(badge)
                    .font(.system(size: 8, weight: .medium))
                    .foregroundStyle(cell.inMonth ? Theme.paperLight : Theme.adjacentInk(scheme))
                    .padding(.horizontal, 3)
                    .padding(.vertical, 1)
                    .background(
                        Capsule().fill(badgeFill(duty: duty, inMonth: cell.inMonth))
                    )
                    .padding(.top, 2)
                    .padding(.trailing, 2)
                    .accessibilityHidden(true)
            }
        }
        .background(
            RoundedRectangle(cornerRadius: cellCorner, style: .continuous)
                .fill(cellFill(cell: cell, duty: duty))
        )
        .overlay(
            RoundedRectangle(cornerRadius: cellCorner, style: .continuous)
                .stroke(cellStroke(isToday: isToday, isSelected: isSelected), lineWidth: isToday ? 1.6 : 1)
        )
        .opacity(cell.inMonth ? 1 : 0.88)
    }

    private var cellCorner: CGFloat {
        horizontalSizeClass == .regular ? 10 : 8
    }

    /// 当月格子按工作安排铺底。邻月日期保持宣纸原底，避免和当月抢视线。
    private func cellFill(cell: MonthCell, duty: DayDuty) -> Color {
        guard cell.inMonth else { return Color.clear }
        switch duty {
        case .workday, .makeupWorkday:
            return Color.clear
        case .restDay:
            return Theme.weekendWash(scheme)
        case .officialHoliday:
            return Theme.holidayWash(scheme)
        }
    }

    private func cellStroke(isToday: Bool, isSelected: Bool) -> Color {
        if isToday { return Theme.cinnabar(scheme) }
        if isSelected { return Theme.ink(scheme).opacity(0.42) }
        return Color.clear
    }

    private func dayNumberColor(cell: MonthCell, duty: DayDuty, isToday: Bool) -> Color {
        if !cell.inMonth {
            return Theme.adjacentInk(scheme)
        }
        if isToday {
            return Theme.cinnabar(scheme)
        }
        return duty.isRest ? Theme.restInk(scheme) : Theme.ink(scheme)
    }

    private func markerColor(day: DayDetail, inMonth: Bool) -> Color {
        if !inMonth { return Theme.adjacentInk(scheme) }
        return day.markerIsFestival ? Theme.cinnabar(scheme) : Theme.ink(scheme)
    }

    private func badgeFill(duty: DayDuty, inMonth: Bool) -> Color {
        if !inMonth { return Theme.adjacentInk(scheme).opacity(0.18) }
        switch duty {
        case .officialHoliday: return Theme.restInk(scheme)
        case .makeupWorkday: return Theme.ink(scheme)
        case .workday, .restDay: return Color.clear
        }
    }

    private var selectedSummary: some View {
        let detail = Almanac.day(year: focusedDay.year, month: focusedDay.month, day: focusedDay.day)
        let duty = OfficialHolidays.duty(on: detail, region: holidays.resolvedRegion)
        return VStack(alignment: .leading, spacing: 4) {
            Text(verbatim: "\(focusedDay.text)  \(detail.weekdayLabel)")
                .font(.custom(Theme.serif, size: 16))
            Text(detail.lunarDateLine)
                .font(.system(size: 13))
                .foregroundStyle(Theme.secondary(scheme))
            if let name = duty.holidayName {
                Text(name)
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.restInk(scheme))
                    .accessibilityIdentifier("month-holiday-name")
            } else if case .makeupWorkday = duty {
                Text("调休补班")
                    .font(.system(size: 14))
                    .foregroundStyle(Theme.ink(scheme))
                    .accessibilityIdentifier("month-makeup-work")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityIdentifier("month-selected-day")
    }

    private var legend: some View {
        HStack(spacing: 14) {
            Label("节气", systemImage: "circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.ink(scheme))
            Label("节日", systemImage: "circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Theme.cinnabar(scheme))
            legendSwatch(Theme.weekendWash(scheme), title: "周末")
            if holidays.resolvedRegion != .none {
                legendSwatch(Theme.holidayWash(scheme), title: "休")
            }
            if holidays.resolvedRegion == .mainland || holidays.resolvedRegion == .taiwan {
                Text("班")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.ink(scheme))
            }
            Spacer()
        }
        .padding(.top, 4)
        .labelStyle(LegendLabelStyle())
    }

    private func legendSwatch(_ color: Color, title: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 3, style: .continuous)
                .fill(color)
                .frame(width: 12, height: 12)
                .overlay(
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .stroke(Theme.ink.opacity(0.12), lineWidth: 0.5)
                )
            Text(title)
                .font(.system(size: 12))
                .foregroundStyle(Theme.secondary(scheme))
        }
    }

    private func canShift(by months: Int) -> Bool {
        shifted(by: months) != nil
    }

    private func shift(by months: Int) {
        guard let next = shifted(by: months) else { return }
        monthStep = months
        withAnimation(.easeInOut(duration: 0.22)) {
            page = next
        }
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

    private func accessibilityText(_ cell: MonthCell) -> String {
        let day = cell.day
        var text = "\(day.date.text)，\(day.lunarLine)"
        if !cell.inMonth {
            text += day.date.month == shown.month ? "" : "，非本月"
        }
        if let marker = day.markerText {
            text += "，\(marker)"
        }
        let duty = OfficialHolidays.duty(on: day, region: holidays.resolvedRegion)
        if let name = duty.holidayName {
            text += "，法定节假日\(name)"
        } else if case .makeupWorkday = duty {
            text += "，调休补班"
        } else if duty.isRest {
            text += "，休息日"
        } else {
            text += "，工作日"
        }
        if notes.hasNotes(on: day.date) {
            text += notes.hasReminder(on: day.date) ? "，有备注和提醒" : "，有备注"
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
