#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Cumulative spending section of the budget detail: a period stepper, the pace chart, and the days as a
    /// list (the list equivalent of the chart). It shows the period that contains today, and a person can step to
    /// another period; a past period covers the whole period and has no today marker. The projection is computed
    /// off the main actor once for each read basis and period, from the budget and the period of that read, and a
    /// stale result is discarded. The first load, and a load that takes longer than a moment, show a progress
    /// indicator instead of a chart that belongs to another period; a quick period step keeps the old chart until
    /// the new one reshapes it, so the marks and the title change together. The days list is a pushed route that
    /// names the budget and the period of the chart, and the root of the stack that holds this section.
    struct NativeBudgetPaceSection: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let plan: BudgetPlan
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @State private var selected: EntityID<BudgetPeriod>?
        @State private var pace: NativeBudgetPace?
        /// The period that `pace` belongs to, which differs from the selected period while a step is loading.
        @State private var paceID: EntityID<BudgetPeriod>?
        @State private var bounds: NativeBudgetPace.Bounds?
        @State private var failed = false
        @State private var slow = false

        /// What a load depends on: the read basis, the period, and the financial day, so a new day reloads the
        /// series, the today marker, and the bounds without a new read.
        private struct LoadKey: Equatable {
            let basis: CalculationReadBasis?
            let period: EntityID<BudgetPeriod>?
            let today: FinancialDate?
            var rates: [ExchangeRateBasis] = []
        }

        /// How long a load may take before the section shows the progress indicator.
        private static let patience = Duration.milliseconds(400)

        private var periods: [BudgetPeriod] {
            plan.periods.filter { $0.metadata.state.hasFinancialEffect }
                .sorted { $0.definition.dates.start < $1.definition.dates.start }
        }

        /// The period that contains today.
        private var current: BudgetPeriod? {
            NativeFinancialDay.current(referenceDate).flatMap { NativeBudgetPace.currentPeriod(in: plan, today: $0) }
        }

        /// The selected period, or the one that contains today.
        private var period: BudgetPeriod? {
            if let selected, let match = periods.first(where: { $0.id == selected }) { return match }
            return current
        }

        var body: some View {
            Section {
                if periods.count > 1, let period {
                    NativeBudgetPeriodStepper(
                        periods: periods, selection: Binding(get: { period.id }, set: { selected = $0 }),
                        bounds: bounds, currentID: current?.id)
                }
                content
            } header: {
                Text.shell("Cumulative spending").foregroundStyle(OverviewColors.secondaryLabel)
            }
            .task(
                id: LoadKey(
                    basis: ledger.financialRead?.basis, period: nil, today: NativeFinancialDay.current(referenceDate))
            ) {
                await loadBounds()
            }
            .task(
                id: LoadKey(
                    basis: ledger.financialRead?.basis, period: period?.id,
                    today: NativeFinancialDay.current(referenceDate), rates: currency?.value?.activeRates ?? [])
            ) {
                await load()
            }
        }

        @ViewBuilder private var content: some View {
            if slow || (pace == nil && !failed) {
                ProgressView().frame(maxWidth: .infinity).accessibilityIdentifier("native.chart.budgetPace.loading")
            } else if let pace {
                NativeBudgetPaceChart(pace: pace)
                daysLink(pace)
            } else {
                Text.shell("Unavailable").foregroundStyle(Color.primary)
            }
        }

        @ViewBuilder private func daysLink(_ pace: NativeBudgetPace) -> some View {
            if !hidden, pace.state == .ready, let paceID {
                NavigationLink(
                    value: ShellRoute.budgetDays(
                        root: root, spaceID: ledger.spaceID.rawValue, budgetID: plan.budget.id.rawValue,
                        periodID: paceID.rawValue)
                ) {
                    Text.shell("Show days as a list")
                }
                .accessibilityIdentifier("native.chart.budgetPace.list")
            }
        }

        private func load() async {
            guard let read = ledger.financialRead else {
                pace = nil
                paceID = nil
                failed = false
                return
            }
            guard let today = NativeFinancialDay.current(referenceDate), let period else {
                pace = nil
                paceID = nil
                failed = true
                return
            }
            let budgetID = plan.budget.id
            let periodID = period.id
            let rates = currency?.value?.activeRates ?? []
            let timer = Task {
                try? await Task.sleep(for: Self.patience)
                if !Task.isCancelled { slow = true }
            }
            // A cancelled load ends after its successor started: only the current load clears the progress flag.
            defer {
                timer.cancel()
                if !Task.isCancelled { slow = false }
            }
            let outcome = await offMainActor {
                NativeBudgetPaceOutcome.load(
                    budget: budgetID, period: periodID, read: read, today: today, rates: rates)
            }
            guard !Task.isCancelled, ledger.financialRead?.basis == read.basis else { return }
            switch outcome {
            case .absent: break
            case .failed:
                pace = nil
                paceID = nil
                failed = true
            case .pace(let made):
                pace = made
                paceID = periodID
                failed = false
            }
        }

        /// The stepper bounds depend on the read basis only, so a period step does not scan the records again.
        private func loadBounds() async {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate) else {
                bounds = nil
                return
            }
            let plan = plan
            let result = await offMainActor { NativeBudgetPace.bounds(in: plan, read: read, today: today) }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis { bounds = result }
        }

        /// Runs `work` off the main actor and cancels it with the calling task.
        private func offMainActor<Result: Sendable>(_ work: @escaping @Sendable () -> Result) async -> Result {
            let task = Task.detached(priority: .userInitiated, operation: work)
            return await withTaskCancellationHandler {
                await task.value
            } onCancel: {
                task.cancel()
            }
        }
    }

    /// The days of a pace chart as a list: the day, its spending, and the total through that day. Days without
    /// spending are not listed, because the line holds its value through them.
    struct NativeBudgetPaceDaysList: View {
        let pace: NativeBudgetPace
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize

        private var spendingDays: [NativeBudgetPace.Day] {
            pace.days.filter { !$0.spending.value.isZero }
        }

        var body: some View {
            List {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if spendingDays.isEmpty {
                    Text.shell("No spending in this period")
                } else {
                    Section {
                        ForEach(spendingDays) { day in row(day) }
                    } header: {
                        Text(verbatim: OverviewPresentation.period(pace.period, locale: locale))
                    }
                }
            }
            .navigationTitle(Text.shell("Cumulative spending")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.chart.budgetPace.days")
        }

        /// The date and the amounts side by side, or one under the other at an accessibility text size.
        private func row(_ day: NativeBudgetPace.Day) -> some View {
            let spending = NativeBudgetFigure(day.spending)
            let wide = textSize.isAccessibilitySize
            let layout =
                wide
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return layout {
                if let date = NativeFinancialDay.display(day.day) {
                    Text(date, format: .dateTime.weekday().day().month().locale(locale))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                VStack(alignment: wide ? .leading : .trailing, spacing: 2) {
                    Text(verbatim: spending.map { NativeBudgetPaceText.shown($0, locale: locale) } ?? "")
                        .monospacedDigit()
                    Text(
                        verbatim: Localizer(locale: locale)(
                            "Total \(NativeBudgetPaceText.shown(day.cumulativeFigure, locale: locale))")
                    )
                    .font(.caption).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spoken(day, spending: spending)))
        }

        /// The day, its spending, and the total through it, each amount in its spoken form.
        private func spoken(_ day: NativeBudgetPace.Day, spending: NativeBudgetFigure?) -> String {
            let localizer = Localizer(locale: locale)
            let date =
                NativeFinancialDay.display(day.day)?
                .formatted(.dateTime.weekday(.wide).day().month(.wide).locale(locale)) ?? ""
            let amount = spending.map { NativeBudgetPaceText.spoken($0, locale: locale) } ?? ""
            let total = localizer("Total \(NativeBudgetPaceText.spoken(day.cumulativeFigure, locale: locale))")
            return [date, amount, total].joined(separator: ", ")
        }
    }
#endif
