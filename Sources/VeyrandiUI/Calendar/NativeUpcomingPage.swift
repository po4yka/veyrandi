#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeUpcomingPage: View {
        let initialDay: FinancialDate?
        let weekStart: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var occurrence: NativeOccurrenceRoute?
        @State private var listScroll = LumenScroll()

        var body: some View {
            Group {
                if let book = ledger.book, let today = ledger.financialDay(referenceDate),
                    let agenda = NativePlannedCalendar.agendaIfAvailable(in: book, today: today)
                {
                    NativeUpcomingAgenda(
                        agenda: agenda, initialDay: initialDay, weekStart: weekStart, listScroll: listScroll,
                        text: NativePlannedText(
                            locale: locale, hidden: hidden, figures: figures, today: today,
                            numbers: NativePlanNumbers(hidden ? book.planning : nil)), open: open
                    )
                    .id(ledger.spaceID)
                } else {
                    Text.shell("The report could not be calculated. Check its source and period.").padding()
                }
            }
            .lumenPage(scroll: listScroll)
            .navigationTitle(Text.shell("Upcoming"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    SpaceAvatarButton(destination: .planning)
                }
            }
            .sheet(item: $occurrence) { NativeOccurrenceRouteSheet(route: $0) }
        }

        private func open(_ item: NativePlannedItem) {
            switch NativePlannedDestination(source: item.source, root: .planning, spaceID: ledger.spaceID.rawValue) {
            case .occurrence(let route): occurrence = route
            case .page(let route): shell.open(route)
            }
        }
    }

    private struct NativeUpcomingAgenda: View {
        let agenda: NativePlannedAgenda
        let initialDay: FinancialDate?
        let weekStart: FinancialDate?
        let listScroll: LumenScroll
        let text: NativePlannedText
        let open: (NativePlannedItem) -> Void
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dynamicTypeSize) private var typeSize
        @State private var chosen: FinancialDate?
        @State private var offset: CGFloat = 0
        @State private var returning: CGFloat = 0
        @State private var height: CGFloat = 112
        @State private var rowsHeight: CGFloat = 0
        @AccessibilityFocusState private var focused: FinancialDate?

        private var today: FinancialDate { agenda.window.start }
        private var selection: FinancialDate {
            if let day = chosen ?? initialDay ?? weekStart, agenda.window.contains(day) { return day }
            return today
        }

        private var fold: LumenAgendaFold {
            LumenAgendaFold(offset: offset, height: height, returning: returning)
        }

        var body: some View {
            ScrollViewReader { reader in
                GeometryReader { bounds in
                    if typeSize.isAccessibilitySize || bounds.size.width < NativeUpcomingWeek.minimumWidth
                        || bounds.size.height < 380
                        || reduceMotion || agenda.groups.isEmpty
                    {
                        ScrollView {
                            VStack(spacing: Lumen.cardGap) {
                                week(width: bounds.size.width, compact: 0, reader: reader)
                                    .padding(.vertical, 16)
                                    .lumenCard(padding: 0)
                                if let item = agenda.groups.first?.items.first {
                                    NativeUpcomingLead(item: item, text: text)
                                    rows.lumenCard(padding: 0)
                                } else {
                                    rows
                                }
                            }
                            .padding(.bottom, 20)
                        }
                        .lumenScrollSource(listScroll)
                    } else {
                        scrollingAgenda(reader: reader, viewport: bounds.size)
                    }
                }
                .padding(.horizontal, Lumen.pageMargin)
                .padding(.top, 12)
                .onChange(of: chosen) { _, date in
                    if let date { reveal(date, reader: reader) }
                }
            }
        }

        private func scrollingAgenda(reader: ScrollViewProxy, viewport: CGSize) -> some View {
            let travel = fold.travel
            let visible = viewport.height - LumenAgendaFold.compactHeight
            return ScrollView {
                rows
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        rowsHeight = $0
                    }
                    .padding(.top, travel)
                    .frame(minHeight: visible + travel, alignment: .top)
            }
            .lumenScrollSource(listScroll)
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top
            } action: { _, value in
                returning = min(1, max(0, returning + (offset - value) / 24))
                offset = value
            }
            .scrollIndicators(.hidden)
            .padding(.top, LumenAgendaFold.compactHeight)
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    week(width: viewport.width, compact: fold.compact, reader: reader)
                        .frame(height: LumenAgendaFold.weekHeight)
                        .offset(y: -8 * fold.compact)
                    if let item = agenda.groups.first?.items.first {
                        LumenAgendaBand(fold: fold) {
                            NativeUpcomingLead(item: item, text: text)
                        }
                        .frame(width: viewport.width)
                        .onGeometryChange(for: CGSize.self, of: \.size) { size in
                            if size.width >= NativeUpcomingWeek.minimumWidth, size.height > 0 {
                                height = size.height
                            }
                        }
                    }
                }
            }
            .background(alignment: .top) {
                LumenAgendaSurface(fold: fold)
                    .frame(height: LumenAgendaFold.compactHeight + max(0, travel + rowsHeight - offset))
            }
            .scrollEdgeEffectHidden(for: .top)
        }

        private func week(width: CGFloat, compact: CGFloat, reader: ScrollViewProxy) -> some View {
            NativeUpcomingWeek(agenda: agenda, selection: selection, width: width, compact: compact, text: text) {
                if chosen == $0 {
                    reveal($0, reader: reader)
                } else {
                    chosen = $0
                }
            }
        }

        private struct AgendaRow: Hashable {
            let date: FinancialDate
        }

        private func reveal(_ date: FinancialDate, reader: ScrollViewProxy) {
            withAnimation(reduceMotion ? nil : Motion.settle()) { reader.scrollTo(AgendaRow(date: date), anchor: .top) }
            focused = date
        }

        private var rows: some View {
            LazyVStack(spacing: 0) {
                if (chosen ?? initialDay) == selection, !agenda.groups.contains(where: { $0.date == selection }) {
                    Text.shell("Nothing planned on this day")
                        .padding(.vertical, 12)
                        .accessibilityFocused($focused, equals: selection)
                        .accessibilityIdentifier("native.upcoming.dayEmpty")
                        .id(AgendaRow(date: selection))
                } else if agenda.groups.isEmpty {
                    Text.shell("No upcoming payments").padding(.vertical, 12)
                }
                if !agenda.groups.isEmpty, !text.hidden {
                    pendingCaption
                }
                ForEach(agenda.groups) { group in
                    VStack(spacing: 0) {
                        if group.items.count > 1, let total = text.total(group) {
                            Text(verbatim: text.shortDate(group.date) + " · " + total)
                                .font(.footnote.weight(.medium)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                                .accessibilityAddTraits(.isHeader)
                                .accessibilityLabel(
                                    Text(verbatim: text.date(group.date) + ", " + (text.spokenTotal(group) ?? total))
                                )
                                .padding(.vertical, 8)
                        }
                        ForEach(group.items) { item in
                            NativeUpcomingRow(
                                item: item, today: today, text: text,
                                showsDivider: item.id != group.items.first?.id
                                    || (group.items.count == 1 && group.date != agenda.groups.first?.date)
                            ) { open(item) }
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityFocused($focused, equals: group.date)
                    .id(AgendaRow(date: group.date))
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
        }

        private var pendingCaption: some View {
            let onlyIncome = agenda.groups.allSatisfy { $0.items.allSatisfy(\.isIncome) }
            return Text.shell(NativePlannedText.pendingCaption(onlyIncome: onlyIncome))
                .font(.footnote).foregroundStyle(Lumen.secondaryInk)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 12)
        }
    }

#endif
