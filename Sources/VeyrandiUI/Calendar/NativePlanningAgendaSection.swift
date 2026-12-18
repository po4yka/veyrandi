#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanningAgendaRoutes {
        var scrollTarget: FinancialDate?
        var occurrence: NativeOccurrenceRoute?
        var showsCalendar = false
        var afterCalendar: (() -> Void)?
        var calendarSource: Namespace.ID?
    }

    enum NativePlanningCalendarTransition {
        static let sourceID = "native.planning.agenda.strip"

        static func zooms(hasSource: Bool, reduceMotion: Bool) -> Bool { hasSource && !reduceMotion }
    }

    struct NativePlanningAgendaSection: View {
        let agenda: NativePlannedAgenda?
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

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }
        private var firstWeekday: Int { NativeCalendarWeekStart.firstWeekday(locale) }
        private var text: NativePlannedText { .init(locale: locale, hidden: hidden) }

        private var week: NativeCalendarWeek? {
            guard let today else { return nil }
            return NativeCalendarWeek.ifAvailable(containing: today, firstWeekday: firstWeekday, movedBy: weekOffset)
        }

        private var weekDays: [NativePlannedDay] {
            guard let week, let book = ledger.book, let today else { return [] }
            return NativePlannedCalendar.days(of: week, in: book, today: today)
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
                    Button {
                        let start = week.days.first { $0 >= today }
                        shell.open(.upcoming(spaceID: ledger.spaceID.rawValue, day: selected, weekStart: start))
                    } label: {
                        HStack(spacing: 4) {
                            Text.shell("Upcoming")
                            Image(systemName: "chevron.forward").font(.footnote.weight(.medium))
                                .accessibilityHidden(true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.planning.agenda.open")
                }
                let groups = Self.groups(agenda.groups, adding: chosen)
                if !groups.isEmpty {
                    Section {
                        Text.shell(
                            NativePlannedText.pendingCaption(
                                onlyIncome: groups.allSatisfy { $0.items.allSatisfy(\.isIncome) })
                        )
                        .font(.footnote).foregroundStyle(Lumen.secondaryInk).listRowBackground(Color.clear)
                    }
                    NativePlannedDaySections(
                        groups: groups, showsSingleTotal: false, today: today, focus: $focusedDay
                    ) { item in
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
            return ViewThatFits(in: .horizontal) {
                if !textSize.isAccessibilitySize {
                    HStack(spacing: 12) {
                        range
                        Spacer(minLength: 0)
                        steppers
                        expandButton
                    }
                }
                VStack(alignment: .leading, spacing: 8) {
                    range.fixedSize(horizontal: false, vertical: true)
                    steppers
                    expandButton
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }

        private var expandButton: some View {
            Button {
                routes.calendarSource = calendarSource
                routes.showsCalendar = true
            } label: {
                HStack(spacing: 4) {
                    Text.shell("Expand").fixedSize(horizontal: false, vertical: true)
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
                selected = nil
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
            let stacked = textSize.isAccessibilitySize
            let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: stacked ? 1 : 7)
            return LazyVGrid(columns: columns, spacing: 4) {
                if !stacked { NativeWeekdayHeader(firstWeekday: firstWeekday) }
                ForEach(tiles) { day in
                    NativeCalendarDayTile(day: day, today: today, isSelected: day.date == selected, stacked: stacked) {
                        selected = day.date
                        routes.scrollTarget = day.date
                        focusedDay = day.items.isEmpty ? nil : day.date
                    }
                }
            }
            .matchedTransitionSource(id: NativePlanningCalendarTransition.sourceID, in: calendarSource)
        }
    }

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
