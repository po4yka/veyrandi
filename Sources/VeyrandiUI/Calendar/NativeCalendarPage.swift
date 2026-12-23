#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation
    enum NativeCalendarMode: Hashable { case planned, recorded }

    struct NativeCalendarPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Figures private var figures
        @State private var mode: NativeCalendarMode
        @State private var month: NativeStoryMonth?
        @State private var selected: FinancialDate?
        @State private var reveal: FinancialDate?
        @State private var model: NativeCalendarMonth?
        @State private var failed = false
        @State private var planned: NativePlannedCalendarData?
        @State private var plannedFailed = false
        @State private var occurrence: NativeOccurrenceRoute?
        @State private var subscriptionPicker = false
        @State private var subscriptionStart: NativeSubscriptionStart?
        @State private var subscriptionEditor: SubscriptionEditorRoute?
        @AccessibilityFocusState private var focusedDay: FinancialDate?
        private let leave: (@escaping () -> Void) -> Void

        init(mode: NativeCalendarMode = .recorded, leave: @escaping (@escaping () -> Void) -> Void = { $0() }) {
            _mode = State(initialValue: mode)
            self.leave = leave
        }

        private var today: FinancialDate? { ledger.financialDay(referenceDate) }
        private var shownMonth: NativeStoryMonth? { month ?? today.map(NativeStoryMonth.init(containing:)) }
        private var firstWeekday: Int { NativeCalendarWeekStart.firstWeekday(locale) }

        private struct RecordedRequest: Hashable {
            let input: NativeMonthReportInput?
            let firstWeekday: Int
        }

        private var input: NativeMonthReportInput? {
            guard let shownMonth else { return nil }
            return .make(
                ledger: ledger, currency: currencySession?.value, reference: referenceDate, month: shownMonth,
                wholeMonth: true)
        }

        private var plannedRequest: NativePlannedCalendarRequest? {
            guard let read = ledger.financialRead, let today, let shownMonth else { return nil }
            return .init(
                read: read, today: today, month: shownMonth, currency: currencySession?.value?.reportingCurrency,
                firstWeekday: firstWeekday, lifeTime: figures.modelBasis)
        }

        var body: some View {
            ScrollViewReader { proxy in
                LumenList {
                    switch mode {
                    case .recorded: recorded
                    case .planned: plannedSections
                    }
                }
                .onChange(of: reveal) { _, day in
                    guard let day else { return }
                    reveal = nil
                    withAnimation(reduceMotion ? nil : Motion.settle()) { proxy.scrollTo(day, anchor: .top) }
                    focusedDay = day
                }
            }
            .accessibilityIdentifier("native.calendar.page")
            .navigationTitle(Text.shell("Calendar"))
            .toolbarTitleDisplayMode(.inline)
            .task(id: RecordedRequest(input: input, firstWeekday: firstWeekday)) { await load() }
            .task(id: plannedRequest?.key) { await loadPlanned() }
            .sheet(item: $occurrence) { NativeOccurrenceRouteSheet(route: $0) }
            .sheet(isPresented: $subscriptionPicker, onDismiss: openChosenSubscription) {
                NativeSubscriptionPicker { subscriptionStart = $0 }
            }
            .sheet(item: $subscriptionEditor) { route in
                NativeSubscriptionForm(
                    original: route.original, spaceID: route.spaceID, day: route.day, locale: locale,
                    start: route.start)
            }
        }

        private func select(_ date: FinancialDate, stacked: Bool) {
            selected = date
            if stacked || (mode == .planned && planned?.groups.contains(where: { $0.date == date }) == true) {
                reveal = date
            }
        }

        @ViewBuilder private var modeControl: some View {
            if textSize.isAccessibilitySize {
                modePicker.pickerStyle(.menu).frame(minHeight: 44)
            } else {
                modePicker.pickerStyle(.segmented)
            }
        }

        private var modePicker: some View {
            LumenPicker(selection: $mode) {
                Text.shell("Planned").tag(NativeCalendarMode.planned)
                Text.shell("Recorded").tag(NativeCalendarMode.recorded)
            } label: {
                Text.shell("View")
            }
            .accessibilityIdentifier("native.calendar.mode")
        }

        @ViewBuilder private var recorded: some View {
            if let model, model.month == shownMonth {
                Section {
                    NativeCalendarHeader(month: model.month, move: move)
                    modeControl
                    VStack(alignment: .leading, spacing: 8) {
                        Text.shell("Expense").font(Font.allo(.subheadline))
                        LumenMoneyText(
                            money: OverviewPresentation.money(model.spending), currency: input?.currency,
                            estimated: model.estimated,
                            time: figures.spending(model.life, money: model.spending, estimated: model.estimated)
                        )
                        .accessibilityIdentifier("native.calendar.recorded.total")
                    }
                    VStack {
                        NativeCalendarGrid(
                            model: model, selected: selected, firstWeekday: firstWeekday, today: today,
                            now: ledger.now(), select: select)
                    }.padding(.vertical, 8)
                }
                if let day = model.days.first(where: { $0.date == selected }) {
                    NativeCalendarDaySection(day: day, book: ledger.book, focus: $focusedDay, leave: leave)
                }
            } else if failed {
                Text.shell("The report could not be calculated. Check its source and period.").lumenOpenRows()
            } else if input == nil {
                Text.shell("Choose a reporting currency and a valid report period.").lumenOpenRows()
            } else {
                ProgressView()
            }
        }

    }

    extension NativeCalendarPage {
        @ViewBuilder fileprivate var plannedSections: some View {
            if let planned, planned.month.month == shownMonth {
                let text = NativePlannedText(
                    locale: locale, hidden: hidden, figures: figures, today: planned.today)
                Section {
                    NativeCalendarHeader(month: planned.month.month, move: move)
                    modeControl
                    plannedLead(planned, text: text)
                    VStack {
                        NativePlannedGrid(
                            month: planned.month, today: planned.today, selected: selected, firstWeekday: firstWeekday,
                            select: select)
                    }.padding(.vertical, 8)
                    if let selected, planned.month.days.first(where: { $0.date == selected })?.items.isEmpty == true {
                        Text.shell("Nothing planned on this day")
                            .accessibilityIdentifier("native.calendar.planned.dayEmpty")
                            .accessibilityFocused($focusedDay, equals: selected)
                            .id(selected)
                    }
                }
                if !textSize.isAccessibilitySize { subscriptionCosts(planned) }
                if planned.groups.isEmpty {
                    Text.shell("Nothing planned this month")
                        .accessibilityIdentifier("native.calendar.planned.empty")
                } else {
                    Section {
                        Text.shell(
                            NativePlannedText.pendingCaption(
                                onlyIncome: planned.groups.allSatisfy { $0.items.allSatisfy(\.isIncome) })
                        )
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .listRowBackground(Color.clear)
                    }
                    NativePlannedDaysCard(
                        groups: planned.groups, today: planned.today, showsMonths: false, focus: $focusedDay
                    ) { open($0.source) }
                }
                if textSize.isAccessibilitySize { subscriptionCosts(planned) }
                Section {
                    Button {
                        subscriptionStart = nil
                        subscriptionPicker = true
                    } label: {
                        Text.shell("Add subscription")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(ledger.financialRead == nil)
                    .accessibilityIdentifier("native.calendar.subscription.add").nativeWriteControl()
                }
            } else if plannedFailed {
                Text.shell("The report could not be calculated. Check its source and period.").lumenOpenRows()
            } else {
                ProgressView()
            }
        }

        private func plannedLead(_ data: NativePlannedCalendarData, text: NativePlannedText) -> some View {
            VStack(alignment: .leading, spacing: 10) {
                if let total = text.total(data.wholeMonth, sum: .hours(data.hours.month, income: data.hours.income)) {
                    Text(verbatim: total).font(Font.allo(.body, weight: .medium)).monospacedDigit()
                        .accessibilityLabel(
                            Text(
                                verbatim: text.spokenTotal(
                                    data.wholeMonth, sum: .hours(data.hours.month, income: data.hours.income)) ?? total)
                        )
                        .accessibilityIdentifier("native.calendar.planned.total")
                }
                let figures =
                    textSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 28))
                figures {
                    plannedFigure("Handled", data.handledDay, sum: .hours(data.hours.handled), text: text)
                    plannedFigure(
                        "Still to come", data.stillToComeDay,
                        sum: .hours(data.hours.stillToCome, income: data.hours.income), text: text)
                }
            }
            .accessibilityElement(children: .combine)
        }

        private func plannedFigure(
            _ title: LocalizedStringKey, _ day: NativePlannedDay, sum: NativePlannedSum, text: NativePlannedText
        ) -> some View {
            VStack(alignment: .leading, spacing: 1) {
                Text.shell(title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: text.figure(day, sum: sum)).font(Font.allo(.subheadline, weight: .medium))
            }
        }

        private func open(_ source: NativePlannedItem.Source) {
            switch NativePlannedDestination(source: source, root: shell.selection, spaceID: ledger.spaceID.rawValue) {
            case .occurrence(let route): occurrence = route
            case .page(let route): leave { shell.open(route) }
            }
        }

        private func openChosenSubscription() {
            guard let start = subscriptionStart, let today else { return }
            subscriptionStart = nil
            subscriptionEditor = .init(
                original: nil, spaceID: ledger.spaceID, day: max(today, selected ?? today), start: start)
        }

        private func subscriptionCosts(_ planned: NativePlannedCalendarData) -> some View {
            NativeCalendarCostCard(data: planned) { owner in
                open(.subscription(owner))
            }
        }

        private func move(_ step: Int) {
            guard let shownMonth else { return }
            do {
                month = try step < 0 ? shownMonth.previous() : shownMonth.next()
            } catch {
                month = nil
            }
            selected = nil
        }

        private func load() async {
            failed = false
            guard let input, let shownMonth else { model = nil; return }
            let report = await input.report()
            guard !Task.isCancelled else { return }
            guard let report else { model = nil; failed = true; return }
            do {
                model = try NativeCalendarCalculation.make(
                    report: report, month: shownMonth, today: input.today, firstWeekday: firstWeekday)
            } catch {
                model = nil; failed = true; return
            }
            if selected == nil, shownMonth == NativeStoryMonth(containing: input.today) { selected = input.today }
        }

        private func loadPlanned() async {
            plannedFailed = false
            guard let plannedRequest else { planned = nil; return }
            do {
                let data = try await offMainActor { try plannedRequest.calculate() }
                guard !Task.isCancelled else { return }
                planned = data
            } catch {
                guard !Task.isCancelled else { return }
                planned = nil
                plannedFailed = true
            }
        }
    }

    private struct NativePlannedGrid: View {
        let month: NativePlannedMonth
        let today: FinancialDate
        let selected: FinancialDate?
        let firstWeekday: Int
        let select: (FinancialDate, Bool) -> Void

        var body: some View {
            NativeCalendarColumns(
                days: month.days, firstWeekday: firstWeekday, selected: selected, blanks: month.leadingBlanks
            ) { day, stacked, indicator in
                NativeCalendarDayTile(
                    day: day, today: today, isSelected: day.date == selected, indicator: indicator, stacked: stacked
                ) {
                    select(day.date, stacked)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.calendar.planned.grid")
        }
    }

    private struct NativeCalendarHeader: View {
        let month: NativeStoryMonth
        let move: (Int) -> Void

        var body: some View {
            HStack {
                Button {
                    move(-1)
                } label: {
                    Label {
                        Text.shell("Previous month")
                    } icon: {
                        Image(systemName: "chevron.backward")
                    }
                    .labelStyle(.iconOnly)
                }
                .accessibilityIdentifier("native.calendar.previous")
                Spacer()
                if let date = month.displayDate(in: .current) {
                    Text(date, format: .dateTime.month(.wide).year()).font(Font.allo(.body, weight: .medium))
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer()
                Button {
                    move(1)
                } label: {
                    Label {
                        Text.shell("Next month")
                    } icon: {
                        Image(systemName: "chevron.forward")
                    }
                    .labelStyle(.iconOnly)
                }
                .accessibilityIdentifier("native.calendar.next")
            }
            .buttonStyle(.borderless)
        }
    }
#endif
