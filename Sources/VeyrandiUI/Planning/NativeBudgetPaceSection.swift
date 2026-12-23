#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetPaceSection: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let plan: BudgetPlan
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.amountsHidden) private var hidden
        @State private var selected: EntityID<BudgetPeriod>?
        @State private var pace: NativeBudgetPace?
        @State private var paceID: EntityID<BudgetPeriod>?
        @State private var bounds: NativeBudgetPace.Bounds?
        @State private var failed = false
        @State private var slow = false

        private struct LoadKey: Equatable {
            let basis: CalculationReadBasis?
            let period: EntityID<BudgetPeriod>?
            let today: FinancialDate?
            var rates: [ExchangeRateBasis] = []
        }

        private static let patience = Duration.milliseconds(400)

        private var periods: [BudgetPeriod] {
            plan.periods.filter { $0.metadata.state.hasFinancialEffect }
                .sorted { $0.definition.dates.start < $1.definition.dates.start }
        }

        private var current: BudgetPeriod? {
            ledger.financialDay(referenceDate).flatMap { NativeBudgetPace.currentPeriod(in: plan, today: $0) }
        }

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
                    basis: ledger.financialRead?.basis, period: nil, today: ledger.financialDay(referenceDate))
            ) {
                await loadBounds()
            }
            .task(
                id: LoadKey(
                    basis: ledger.financialRead?.basis, period: period?.id,
                    today: ledger.financialDay(referenceDate), rates: currency?.value?.activeRates ?? [])
            ) {
                await load()
            }
        }

        @ViewBuilder private var content: some View {
            if slow || (pace == nil && !failed) {
                ProgressView().frame(maxWidth: .infinity).accessibilityIdentifier("native.chart.budgetPace.loading")
            } else if let pace {
                NativeBudgetPaceChart(pace: pace, today: ledger.financialDay(referenceDate))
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
            guard let today = ledger.financialDay(referenceDate), let period else {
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

        private func loadBounds() async {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate) else {
                bounds = nil
                return
            }
            let plan = plan
            let result = await offMainActor { NativeBudgetPace.bounds(in: plan, read: read, today: today) }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis { bounds = result }
        }
    }

    struct NativeBudgetPaceDaysList: View {
        let pace: NativeBudgetPace
        let today: FinancialDate?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dynamicTypeSize) private var textSize
        @Figures private var figures

        private var spendingDays: [NativeBudgetPace.Day] {
            pace.days.filter { !$0.spending.value.isZero }
        }

        var body: some View {
            List {
                if hidden {
                    Text.shell("Amounts are hidden").lumenOpenRows()
                } else if spendingDays.isEmpty {
                    Text.shell("No spending in this period").lumenOpenRows()
                } else {
                    Group {
                        Section {
                            ForEach(spendingDays) { day in row(day) }
                        } header: {
                            Text(verbatim: OverviewPresentation.period(pace.period, locale: locale))
                        }
                    }
                    .lumenListRows()
                }
            }
            .navigationTitle(Text.shell("Cumulative spending")).toolbarTitleDisplayMode(.inline)
            .accessibilityIdentifier("native.chart.budgetPace.days")
        }

        private func times(
            _ day: NativeBudgetPace.Day
        ) -> (spent: (shown: String, spoken: String), total: (shown: String, spoken: String))? {
            guard let today,
                let times = figures.block({ basis in
                    basis.budget(pace, today: today, after: day).map { time in
                        FigureBlock(entries: [
                            FigureEntry(
                                hours: time.spending, money: day.spending.value, as: .level,
                                estimated: day.spendingFigure?.isEstimated == true),
                            FigureEntry(
                                hours: time.spent, money: day.cumulative.value, as: .level,
                                estimated: day.cumulativeFigure.isEstimated),
                        ])
                    }
                })
            else { return nil }
            return (times[0].text, times[1].text)
        }

        private func row(_ day: NativeBudgetPace.Day) -> some View {
            let spending = day.spendingFigure
            let time = times(day)
            let wide = textSize.isAccessibilitySize
            let layout =
                wide
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
                : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 8))
            return layout {
                if let date = NativeFinancialDay.display(day.day) {
                    Text(date, format: .dateTime.weekday().day().month().shown(in: locale))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                let total = time?.total.shown ?? NativeBudgetPaceText.shown(day.cumulativeFigure, locale: locale)
                VStack(alignment: wide ? .leading : .trailing, spacing: 2) {
                    Text(
                        verbatim: time?.spent.shown
                            ?? spending.map { NativeBudgetPaceText.shown($0, locale: locale) } ?? ""
                    )
                    .monospacedDigit()
                    Text(
                        verbatim: Localizer(locale: locale)(
                            "Total \(total)")
                    )
                    .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(OverviewColors.secondaryLabel)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: spoken(day, spending: spending, time: time)))
        }

        private func spoken(
            _ day: NativeBudgetPace.Day, spending: NativeBudgetFigure?,
            time: (spent: (shown: String, spoken: String), total: (shown: String, spoken: String))?
        ) -> String {
            let localizer = Localizer(locale: locale)
            let date =
                NativeFinancialDay.display(day.day)?
                .formatted(.dateTime.weekday(.wide).day().month(.wide).shown(in: locale)) ?? ""
            let amount = time?.spent.spoken ?? spending.map { NativeBudgetPaceText.spoken($0, locale: locale) } ?? ""
            let total = localizer(
                "Total \(time?.total.spoken ?? NativeBudgetPaceText.spoken(day.cumulativeFigure, locale: locale))")
            return [date, amount, total].joined(separator: ", ")
        }
    }
#endif
