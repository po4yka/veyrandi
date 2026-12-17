#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeUpcomingPage: View {
        let initialDay: FinancialDate?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var occurrence: NativeOccurrenceRoute?

        var body: some View {
            Group {
                if let book = ledger.book, let today = ledger.financialDay(referenceDate),
                    let agenda = NativePlannedCalendar.agendaIfAvailable(in: book, today: today)
                {
                    NativeUpcomingAgenda(
                        agenda: agenda, initialDay: initialDay,
                        text: NativePlannedText(
                            locale: locale, hidden: hidden, figures: figures, today: today,
                            numbers: NativePlanNumbers(hidden ? book.planning : nil)), open: open
                    )
                    .id(ledger.spaceID)
                } else {
                    Text.shell("The report could not be calculated. Check its source and period.").padding()
                }
            }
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
        let text: NativePlannedText
        let open: (NativePlannedItem) -> Void
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.dismiss) private var dismiss
        @Environment(\.layoutDirection) private var direction
        @Environment(\.dynamicTypeSize) private var typeSize
        @State private var chosen: FinancialDate?
        @State private var offset: CGFloat = 0
        @State private var returning: CGFloat = 0
        @State private var height: CGFloat = 112
        @AccessibilityFocusState private var focused: FinancialDate?

        private var today: FinancialDate { agenda.window.start }
        private var selection: FinancialDate {
            if let day = chosen ?? initialDay, agenda.window.contains(day) { return day }
            return today
        }

        private var fold: LumenAgendaFold {
            LumenAgendaFold(offset: offset, height: height, returning: returning)
        }

        var body: some View {
            ScrollViewReader { reader in
                GeometryReader { bounds in
                    if typeSize.isAccessibilitySize || bounds.size.height < 380
                        || reduceMotion || agenda.groups.isEmpty
                    {
                        ScrollView {
                            VStack(spacing: 0) {
                                week(compact: 0, reader: reader).padding(.vertical, 16)
                                lead(fold: .init(offset: 0, height: height, returning: 0), width: bounds.size.width)
                                rows
                            }
                        }
                    } else {
                        scrollingAgenda(reader: reader, viewport: bounds.size)
                    }
                }
                .onChange(of: chosen) { _, date in
                    if let date { reveal(date, reader: reader) }
                }
            }
        }

        private func scrollingAgenda(reader: ScrollViewProxy, viewport: CGSize) -> some View {
            ScrollView {
                rows
                    .padding(.top, height + 58)
                    .frame(minHeight: viewport.height - 98 + height + LumenAgendaFold.weekTravel, alignment: .top)
            }
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                min(height + LumenAgendaFold.weekTravel, geometry.contentOffset.y + geometry.contentInsets.top)
            } action: { _, value in
                returning = min(1, max(0, returning + (offset - value) / 24))
                offset = value
            }
            .scrollIndicators(.hidden)
            .padding(.top, 98)
            .overlay(alignment: .top) {
                VStack(spacing: 0) {
                    NativeUpcomingBar(compact: fold.compact)
                        .frame(height: 54, alignment: .top)
                        .zIndex(1)
                    week(compact: fold.compact, reader: reader)
                        .padding(.top, 27)
                        .frame(height: 102 - 20 * fold.compact, alignment: .top)
                        .background(LumenAgendaDay.paper)
                        .offset(y: -40 * fold.compact)
                        .frame(height: 102, alignment: .top)
                    lead(fold: fold, width: viewport.width)
                }
            }
            .scrollEdgeEffectHidden(for: .top)
            .toolbarVisibility(.hidden, for: .navigationBar)
            .simultaneousGesture(
                DragGesture(minimumDistance: 16).onEnded { drag in
                    let rtl = direction == .rightToLeft
                    let start = rtl ? viewport.width - drag.startLocation.x : drag.startLocation.x
                    let distance = rtl ? -drag.translation.width : drag.translation.width
                    if start < 20, distance > max(72, abs(drag.translation.height) * 2) { dismiss() }
                })
        }

        @ViewBuilder private func lead(fold: LumenAgendaFold, width: CGFloat) -> some View {
            if let item = agenda.groups.first?.items.first {
                LumenAgendaBand(fold: fold) {
                    NativeUpcomingLead(item: item, text: text)
                }
                .frame(width: width)
                .background {
                    GeometryReader { bounds in
                        Color.clear.preference(key: UpcomingLeadHeight.self, value: bounds.size)
                    }
                }
                .onPreferenceChange(UpcomingLeadHeight.self) { size in
                    if size.width == width, size.width > 0 { height = size.height }
                }
                .allowsHitTesting(false)
                .accessibilityHidden(fold.closed > 0.4)
            }
        }

        private func week(compact: CGFloat, reader: ScrollViewProxy) -> some View {
            NativeUpcomingWeek(agenda: agenda, selection: selection, compact: compact, text: text) { date in
                if chosen == date {
                    reveal(date, reader: reader)
                } else {
                    chosen = date
                }
            }
        }

        private func reveal(_ date: FinancialDate, reader: ScrollViewProxy) {
            withAnimation(reduceMotion ? nil : Motion.settle()) { reader.scrollTo(date, anchor: .top) }
            focused = date
        }

        private var rows: some View {
            LazyVStack(spacing: 0) {
                if chosen == selection, !agenda.groups.contains(where: { $0.date == selection }) {
                    Text.shell("Nothing planned on this day")
                        .padding(.vertical, 12)
                        .accessibilityFocused($focused, equals: selection)
                        .accessibilityIdentifier("native.upcoming.dayEmpty")
                        .id(selection)
                } else if agenda.groups.isEmpty {
                    Text.shell("No upcoming payments").padding(.vertical, 12)
                }
                ForEach(agenda.groups) { group in
                    VStack(spacing: 0) {
                        if group.items.count == 1, group.date != agenda.groups.first?.date {
                            Divider()
                        }
                        if group.items.count > 1, let total = text.total(group) {
                            Text(verbatim: text.shortDate(group.date) + " · " + total)
                                .font(.footnote.weight(.medium)).foregroundStyle(Lumen.secondaryInk)
                                .accessibilityLabel(
                                    Text(verbatim: text.date(group.date) + ", " + (text.spokenTotal(group) ?? total))
                                )
                                .padding(.vertical, 8)
                        }
                        ForEach(group.items) { item in
                            if item.id != group.items.first?.id { Divider() }
                            NativeUpcomingRow(item: item, today: today, text: text) { open(item) }
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityFocused($focused, equals: group.date)
                    .id(group.date)
                }
                if !agenda.groups.isEmpty, !text.hidden {
                    Text.shell(
                        NativePlannedText.pendingCaption(
                            onlyIncome: agenda.groups.allSatisfy {
                                $0.items.allSatisfy(\.isIncome)
                            })
                    )
                    .font(.footnote).foregroundStyle(Lumen.secondaryInk).padding(.top, 16)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 24)
        }
    }

    private struct UpcomingLeadHeight: PreferenceKey {
        static let defaultValue: CGSize = .zero

        static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
            value = nextValue()
        }
    }
#endif
