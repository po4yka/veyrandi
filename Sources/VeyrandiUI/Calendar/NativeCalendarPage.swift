#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The week start of the person. The stored interface choice sets it in the locale of the environment; with no
    /// choice the region of the locale sets it.
    enum NativeCalendarWeekStart {
        static func firstWeekday(_ locale: Locale) -> Int { locale.calendar.firstWeekday }
    }

    enum NativeCalendarMode: Hashable { case planned, recorded }

    /// The month calendar of the current space, with one grid and two views. Recorded shows the spending of a day and
    /// lists its records; Planned shows what the schedules plan. `leave` closes the sheet that holds the page before a
    /// route or the shell sheet opens; a pushed page runs the step at once.
    struct NativeCalendarPage: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currencySession
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @State private var mode: NativeCalendarMode
        @State private var month: NativeStoryMonth?
        @State private var selected: FinancialDate?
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

        private var today: FinancialDate? { NativeFinancialDay.current(referenceDate) }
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
                firstWeekday: firstWeekday)
        }

        var body: some View {
            ScrollViewReader { proxy in
                List {
                    switch mode {
                    case .recorded: recorded
                    case .planned: plannedSections
                    }
                }
                .onChange(of: selected) { _, day in
                    guard mode == .planned, let day, planned?.groups.contains(where: { $0.date == day }) == true
                    else { return }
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

        private var modeControl: some View {
            Picker(selection: $mode) {
                Text.shell("Planned").tag(NativeCalendarMode.planned)
                Text.shell("Recorded").tag(NativeCalendarMode.recorded)
            } label: {
                Text.shell("View")
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("native.calendar.mode")
        }

        @ViewBuilder private var recorded: some View {
            if let model {
                Section {
                    NativeCalendarHeader(month: model.month, move: move)
                    modeControl
                    NativeCalendarGrid(model: model, selected: $selected, firstWeekday: firstWeekday)
                }
                if let day = model.days.first(where: { $0.date == selected }) {
                    NativeCalendarDaySection(day: day, book: ledger.book, leave: leave)
                }
            } else if failed {
                Text.shell("The report could not be calculated. Check its source and period.")
            } else if input == nil {
                Text.shell("Choose a reporting currency and a valid report period.")
            } else {
                ProgressView()
            }
        }

    }

    extension NativeCalendarPage {
        @ViewBuilder fileprivate var plannedSections: some View {
            if let planned, planned.month.month == shownMonth {
                let text = NativePlannedText(locale: locale, hidden: hidden)
                Section {
                    NativeCalendarHeader(month: planned.month.month, move: move)
                    modeControl
                    plannedLead(planned, text: text)
                    NativePlannedGrid(
                        month: planned.month, today: planned.today, selected: $selected, firstWeekday: firstWeekday)
                    if let selected, planned.month.days.first(where: { $0.date == selected })?.items.isEmpty == true {
                        Text.shell("Nothing planned on this day")
                            .accessibilityIdentifier("native.calendar.planned.dayEmpty")
                    }
                }
                NativeCalendarCostCard(cost: planned.cost, plan: planned.plan) { owner in
                    open(.subscription(owner))
                }
                if planned.groups.isEmpty {
                    Text.shell("Nothing planned this month")
                        .accessibilityIdentifier("native.calendar.planned.empty")
                } else {
                    Section {
                        Text.shell("Planned payments are not paid yet")
                            .font(.footnote).foregroundStyle(.secondary)
                            .listRowBackground(Color.clear)
                    }
                    NativePlannedDaySections(
                        groups: planned.groups, today: planned.today, focus: $focusedDay
                    ) { open($0.source) }
                }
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
                Text.shell("The report could not be calculated. Check its source and period.")
            } else {
                ProgressView()
            }
        }

        /// The hero is the month total of the view; currencies stay apart. A missing price keeps its word.
        private func plannedLead(_ data: NativePlannedCalendarData, text: NativePlannedText) -> some View {
            VStack(alignment: .leading, spacing: 10) {
                if let total = monthTotal(data, text: text) {
                    Text(verbatim: total).font(.title.bold()).monospacedDigit()
                        .accessibilityIdentifier("native.calendar.planned.total")
                }
                let figures =
                    textSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: 10))
                    : AnyLayout(HStackLayout(alignment: .top, spacing: 28))
                figures {
                    plannedFigure("Handled", data.handled, data: data, text: text)
                    plannedFigure("Still to come", data.stillToCome, data: data, text: text)
                }
            }
            .accessibilityElement(children: .combine)
        }

        private func monthTotal(_ data: NativePlannedCalendarData, text: NativePlannedText) -> String? {
            guard let first = try? data.month.month.first,
                let all = try? NativePlannedDay(date: first, items: data.items)
            else { return nil }
            return text.total(all)
        }

        private func plannedFigure(
            _ title: LocalizedStringKey, _ items: [NativePlannedItem], data: NativePlannedCalendarData,
            text: NativePlannedText
        ) -> some View {
            VStack(alignment: .leading, spacing: 1) {
                Text.shell(title).font(.footnote).foregroundStyle(.secondary)
                Text(verbatim: text.figure(items, on: data.today)).font(.subheadline.weight(.semibold))
            }
        }

        private func open(_ source: NativePlannedItem.Source) {
            switch NativePlannedDestination(source: source, root: shell.selection, spaceID: ledger.spaceID.rawValue) {
            case .occurrence(let route): occurrence = route
            case .page(let route): leave { shell.open(route) }
            }
        }

        /// The picker closes first; the form opens after it, with the chosen start. A later selected day is its date.
        private func openChosenSubscription() {
            guard let start = subscriptionStart, let today else { return }
            subscriptionStart = nil
            subscriptionEditor = .init(
                original: nil, spaceID: ledger.spaceID, day: max(today, selected ?? today), start: start)
        }

        private func move(_ step: Int) {
            guard let shownMonth else { return }
            month = try? step < 0 ? shownMonth.previous() : shownMonth.next()
            selected = nil
        }

        private func load() async {
            failed = false
            guard let input, let shownMonth else { model = nil; return }
            let report = await input.report()
            guard !Task.isCancelled else { return }
            guard let report,
                let built = try? NativeCalendarCalculation.make(
                    report: report, month: shownMonth, today: input.today, firstWeekday: firstWeekday)
            else { model = nil; failed = true; return }
            model = built
            if selected == nil, shownMonth == NativeStoryMonth(containing: input.today) { selected = input.today }
        }

        private func loadPlanned() async {
            plannedFailed = false
            guard let plannedRequest else { planned = nil; return }
            let task = Task.detached(priority: .userInitiated) { try plannedRequest.calculate() }
            do {
                let data = try await withTaskCancellationHandler {
                    try await task.value
                } onCancel: {
                    task.cancel()
                }
                guard !Task.isCancelled else { return }
                planned = data
            } catch {
                guard !Task.isCancelled else { return }
                planned = nil
                plannedFailed = true
            }
        }
    }

    /// The Planned grid: the same seven columns with one tile for each day.
    private struct NativePlannedGrid: View {
        let month: NativePlannedMonth
        let today: FinancialDate
        @Binding var selected: FinancialDate?
        let firstWeekday: Int

        var body: some View {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                NativeWeekdayHeader(firstWeekday: firstWeekday)
                ForEach(0..<month.leadingBlanks, id: \.self) { _ in Color.clear.frame(height: 1) }
                ForEach(month.days) { day in
                    NativeCalendarDayTile(day: day, today: today, isSelected: day.date == selected) {
                        selected = day.date
                    }
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("native.calendar.planned.grid")
        }
    }

    /// The month name with the previous and next controls.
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
                    Text(date, format: .dateTime.month(.wide).year()).font(.headline)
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
