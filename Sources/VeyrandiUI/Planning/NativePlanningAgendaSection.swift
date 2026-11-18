#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// What the agenda asks of its screen: a scroll, the occurrence sheet, and the month sheet.
    struct NativePlanningAgendaRoutes {
        var scrollTarget: FinancialDate?
        var occurrence: NativeOccurrenceRoute?
        var showsCalendar = false
        /// A route opens from the root stack after the month sheet has closed.
        var afterCalendar: (() -> Void)?
        /// The week strip that the month sheet zooms from and back into.
        var calendarSource: Namespace.ID?
    }

    /// The month sheet grows from the week strip and closes back into it (DESIGN.md section 10, card to detail). A
    /// sheet cannot share tile geometry with the screen under it, so the native zoom links the two. Reduce Motion
    /// keeps the default sheet transition.
    enum NativePlanningCalendarTransition {
        static let sourceID = "native.planning.agenda.strip"

        static func zooms(hasSource: Bool, reduceMotion: Bool) -> Bool { hasSource && !reduceMotion }
    }

    /// Upcoming on Planning: a week strip above the day-grouped list of the next 14 days (DESIGN.md section 5).
    /// Selecting a day scrolls the list to its group; scrolling the list does not change the selected day.
    struct NativePlanningAgendaSection: View {
        @Binding var routes: NativePlanningAgendaRoutes
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @State private var selected: FinancialDate?
        @State private var weekOffset = 0
        @AccessibilityFocusState private var focusedDay: FinancialDate?
        @Namespace private var calendarSource

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }
        private var firstWeekday: Int { NativeCalendarWeekStart.firstWeekday(locale) }
        private var text: NativePlannedText { .init(locale: locale, hidden: hidden) }

        private var agenda: NativePlannedAgenda? {
            guard let book = ledger.book, let today else { return nil }
            return try? NativePlannedCalendar.agenda(in: book, today: today)
        }

        private var week: NativeCalendarWeek? {
            guard let today else { return nil }
            return try? NativeCalendarWeek(containing: today, firstWeekday: firstWeekday).moved(by: weekOffset)
        }

        /// The tiles of the week, which can hold a day outside the 14 days of the list.
        private var weekDays: [NativePlannedDay] {
            guard let week, let book = ledger.book, let today, let first = week.days.first, let last = week.days.last,
                let window = try? FinancialDateRange(start: first, end: last),
                let items = try? NativePlannedCalendar.items(in: book, window: window, asOf: today)
            else { return [] }
            return week.days.compactMap { date in
                try? NativePlannedDay(date: date, items: items.filter { $0.date == date })
            }
        }

        var body: some View {
            if let agenda, let today, let week {
                let tiles = weekDays
                let chosen = tiles.first { $0.date == selected }
                Section {
                    VStack(spacing: 10) {
                        controls(agenda: agenda, week: week)
                        strip(tiles, today: today)
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityLabel(Text.shell("Upcoming calendar"))
                    if let chosen, chosen.items.isEmpty {
                        Text.shell("Nothing planned on this day")
                            .accessibilityIdentifier("native.planning.agenda.dayEmpty")
                    }
                    if agenda.groups.isEmpty, chosen == nil {
                        Text.shell("No upcoming payments").accessibilityIdentifier("native.planning.agenda.empty")
                    }
                } header: {
                    Text.shell("Upcoming").foregroundStyle(Lumen.secondaryInk)
                }
                let groups = Self.groups(agenda.groups, adding: chosen)
                if !groups.isEmpty {
                    Section {
                        Text.shell("Planned payments are not paid yet")
                            .font(.footnote).foregroundStyle(Lumen.secondaryInk).listRowBackground(Color.clear)
                    }
                    NativePlannedDaySections(groups: groups, today: today, focus: $focusedDay) { item in
                        let destination = NativePlannedDestination(
                            source: item.source, root: .planning, spaceID: ledger.spaceID.rawValue)
                        switch destination {
                        case .occurrence(let route): routes.occurrence = route
                        case .page(let route): shell.open(route)
                        }
                    }
                }
            }
        }

        /// A selected day outside the 14 days still lists its items; the agenda totals do not change.
        private static func groups(
            _ groups: [NativePlannedDay], adding chosen: NativePlannedDay?
        ) -> [NativePlannedDay] {
            guard let chosen, !chosen.items.isEmpty, !groups.contains(where: { $0.date == chosen.date }) else {
                return groups
            }
            return (groups + [chosen]).sorted { $0.date < $1.date }
        }

        private func controls(agenda: NativePlannedAgenda, week: NativeCalendarWeek) -> some View {
            let range = Text(verbatim: text.weekRange(week)).font(.subheadline.weight(.semibold))
                .accessibilityIdentifier("native.planning.agenda.range")
            let steppers = HStack(spacing: 12) {
                stepper("chevron.backward", "Previous week", id: "previous", step: -1)
                    .disabled(weekOffset <= 0)
                stepper("chevron.forward", "Next week", id: "next", step: 1)
                    .disabled(week.days.last.map { $0 >= agenda.window.end } ?? true)
            }
            // At an accessibility text size one line has no room: Expand would break between its letters.
            return Group {
                if textSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 8) {
                        range
                        HStack(spacing: 12) {
                            steppers
                            Spacer(minLength: 0)
                            expandButton
                        }
                    }
                } else {
                    HStack(spacing: 12) {
                        range
                        Spacer(minLength: 0)
                        steppers
                        expandButton
                    }
                }
            }
        }

        private var expandButton: some View {
            Button {
                routes.calendarSource = calendarSource
                routes.showsCalendar = true
            } label: {
                HStack(spacing: 4) {
                    Text.shell("Expand").lineLimit(1).fixedSize()
                    Image(systemName: "chevron.down").font(.caption).accessibilityHidden(true)
                }
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("native.planning.agenda.expand")
        }

        private func stepper(_ symbol: String, _ title: LocalizedStringKey, id: String, step: Int) -> some View {
            Button {
                weekOffset += step
            } label: {
                Label {
                    Text.shell(title)
                } icon: {
                    Image(systemName: symbol)
                }
                .labelStyle(.iconOnly)
                .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityIdentifier("native.planning.agenda.\(id)")
        }

        private func strip(_ tiles: [NativePlannedDay], today: FinancialDate) -> some View {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 4) {
                NativeWeekdayHeader(firstWeekday: firstWeekday)
                ForEach(tiles) { day in
                    NativeCalendarDayTile(day: day, today: today, isSelected: day.date == selected) {
                        selected = day.date
                        routes.scrollTarget = day.date
                        focusedDay = day.items.isEmpty ? nil : day.date
                    }
                }
            }
            .matchedTransitionSource(id: NativePlanningCalendarTransition.sourceID, in: calendarSource)
        }
    }

    /// The month sheet with its own stack, and a row's route after the sheet has closed.
    private struct NativePlanningCalendarSheet: View {
        let source: Namespace.ID?
        let leave: (@escaping () -> Void) -> Void
        @Environment(\.dismiss) private var dismiss
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            if let source, NativePlanningCalendarTransition.zooms(hasSource: true, reduceMotion: reduceMotion) {
                stack.navigationTransition(.zoom(sourceID: NativePlanningCalendarTransition.sourceID, in: source))
            } else {
                stack
            }
        }

        private var stack: some View {
            NavigationStack {
                NativeCalendarPage(mode: .planned, leave: leave)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button {
                                dismiss()
                            } label: {
                                Text.shell("Close")
                            }
                            .accessibilityIdentifier("native.calendar.close")
                        }
                    }
            }
        }
    }

    extension View {
        func planningAgendaSheets(_ routes: Binding<NativePlanningAgendaRoutes>) -> some View {
            sheet(item: routes.occurrence) { NativeOccurrenceRouteSheet(route: $0) }
                .sheet(
                    isPresented: routes.showsCalendar,
                    onDismiss: {
                        routes.wrappedValue.afterCalendar?()
                        routes.wrappedValue.afterCalendar = nil
                    },
                    content: {
                        NativePlanningCalendarSheet(source: routes.wrappedValue.calendarSource) { step in
                            routes.wrappedValue.afterCalendar = step
                            routes.wrappedValue.showsCalendar = false
                        }
                        .nativeLargeFormSheet()
                    })
        }
    }
#endif
