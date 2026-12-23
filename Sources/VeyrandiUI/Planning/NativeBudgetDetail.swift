#if os(iOS)
    import Foundation
    import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeBudgetDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let budgetID: EntityID<Budget>
        let root: RootDestination
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var editor: BudgetEditorRoute?
        @State private var cover: NativeBudgetCoverRoute?

        private var plan: BudgetPlan? {
            ledger.book?.planning.budgets.first { $0.budget.id == budgetID && $0.budget.metadata.state.isActive }
        }

        var body: some View {
            NativeBudgetContentViewport {
                List {
                    Group {
                        if let plan {
                            if plan.budget.definition.mode == .expenseLimit {
                                NativeBudgetEnvelopeFiguresSection(plan: plan, cover: $cover)
                                NativeBudgetPaceSection(plan: plan, root: root)
                            }
                            periodRows(plan)
                            terms(plan)
                            NativeBudgetRemoveSection(budgetID: budgetID)
                        } else {
                            Text.shell("Unavailable").foregroundStyle(Color.primary).lumenOpenRows()
                        }
                    }
                    .lumenListRows()
                }
                .scrollEdgeEffectStyle(.hard, for: .bottom)
                .accessibilityIdentifier("native.budget.detail")
            }
            .lumenPage()
            .navigationTitle(
                Text(
                    verbatim: NativePlanningOwnerLabel.text(
                        plan?.budget.definition.name ?? "", kind: .budget, hidden: hidden, locale: locale))
            )
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let plan {
                    ToolbarItem(placement: .primaryAction) {
                        NativeBudgetEditButton(title: Localizer(locale: locale)("Edit")) {
                            if let input = NativeBudgetInput.editingIfAvailable(plan) { editor = .init(input: input) }
                        }
                    }
                }
            }
            .sheet(item: $editor) { route in NativeBudgetForm(input: route.input, locale: locale, draft: nil) }
            .sheet(item: $cover) { route in
                NativeBudgetCoverForm(
                    input: route.input, suggested: route.suggested, today: route.today, locale: locale)
            }
            .leavesWhenRemoved(plan?.budget.metadata.state.isActive)
        }

        private func terms(_ plan: BudgetPlan) -> some View {
            Section {
                Text.shell("Expense limit").font(Font.allo(.footnote)).foregroundStyle(
                    Color("ShellSecondaryLabel", bundle: .presentation))
                LabeledContent {
                    Text(verbatim: plan.budget.definition.currency.code).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Currency")
                }
                .accessibilityElement(children: .combine)
                amount("Limit", plan.schedule.limit, valuedToday: true)
                LabeledContent {
                    NativeBudgetCycleLabel(cycle: plan.schedule.cycle).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Repeat every")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.budget.schedule")
                date("Start date", plan.schedule.anchor)
                date("Repeat until", plan.schedule.horizon.end)
                Text.shell(rolloverTitle(plan.schedule.rollover.mode))
                if plan.schedule.rollover.cap != nil {
                    amount("Rollover cap", plan.schedule.rollover.cap, valuedToday: true)
                }
            }
        }

        @ViewBuilder private func periodRows(_ plan: BudgetPlan) -> some View {
            if let results = results(for: plan) {
                let times = periodTimes(plan, results)
                ForEach(shownPeriods(plan), id: \.id) { period in
                    Section {
                        dateRange(period.definition.dates)
                            .font(Font.allo(.body, weight: .medium))
                            .accessibilityAddTraits(.isHeader)
                            .accessibilityIdentifier(
                                "native.budget.period." + period.id.rawValue.uuidString + ".header")
                        if let result = results.first(where: { $0.period == period.id }) {
                            if hidden {
                                Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                            } else if result.isComplete {
                                let time = times[period.id]
                                quantity(
                                    "Spent", result.spentFigure,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".spending",
                                    time: time?.spent)
                                quantity(
                                    "Carried to the next period", result.carryFigure,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".carry",
                                    time: time?.carry)
                                quantity(
                                    "Left", result.remainingFigure,
                                    identifier: "native.budget.period." + period.id.rawValue.uuidString + ".remaining",
                                    time: time?.remaining)
                            } else {
                                Text.shell("Budget source inputs are incomplete.").foregroundStyle(Color.primary)
                            }
                        } else {
                            Text.shell("Unavailable").foregroundStyle(Color.primary)
                        }
                    }
                }
            } else {
                Text.shell("Budget source inputs are incomplete.")
            }
        }

        private func shownPeriods(_ plan: BudgetPlan) -> [BudgetPeriod] {
            guard let today = ledger.financialDay(referenceDate) else { return plan.periods }
            return plan.periods.filter { $0.definition.dates.start <= today }.reversed()
        }

        private func quantity(
            _ title: LocalizedStringKey, _ projection: NativeBudgetFigure?, identifier: String,
            time: (shown: String, spoken: String)? = nil
        ) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let time {
                    Text(verbatim: time.shown).monospacedDigit().foregroundStyle(Color.primary)
                        .accessibilityLabel(Text(verbatim: time.spoken))
                        .accessibilityIdentifier(identifier + ".value")
                } else if let projection {
                    Text(verbatim: NativeBudgetPaceText.shown(projection, locale: locale))
                        .monospacedDigit().foregroundStyle(Color.primary)
                        .accessibilityLabel(Text(verbatim: NativeBudgetPaceText.spoken(projection, locale: locale)))
                        .accessibilityIdentifier(identifier + ".value")
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title).accessibilityIdentifier(identifier + ".label")
            }
            .accessibilityElement(children: .combine)
        }

        @ViewBuilder private func dateRange(_ range: FinancialDateRange) -> some View {
            let start = NativeFinancialDay.display(range.start)
            let end = NativeFinancialDay.display(range.end)
            if let start, let end {
                Text(
                    verbatim: start.formatted(.dateTime.shown(in: locale).year().month().day()) + " – "
                        + end.formatted(.dateTime.shown(in: locale).year().month().day())
                ).foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.budget.period")
            }
        }

        private func amount(_ title: LocalizedStringKey, _ money: Money?, valuedToday: Bool = false) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden").foregroundStyle(Color.primary)
                } else if let money, valuedToday,
                    let time = figures.text(money, on: ledger.financialDay(referenceDate), as: .cost, estimated: false)
                {
                    Text(verbatim: time.shown).monospacedDigit().foregroundStyle(Color.primary)
                        .accessibilityLabel(Text(verbatim: time.spoken))
                } else if let money {
                    Text(verbatim: Localizer(locale: locale).money(money)).monospacedDigit().foregroundStyle(
                        Color.primary)
                } else {
                    Text.shell("Unavailable").foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }

        private func date(_ title: LocalizedStringKey, _ day: FinancialDate) -> some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(day) {
                    Text(date, format: .dateTime.year().month().day()).foregroundStyle(Color.primary)
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }

        private func rolloverTitle(_ mode: RolloverMode) -> LocalizedStringKey {
            switch mode {
            case .none: "No rollover"
            case .positiveOnly: "Positive rollover"
            case .signed: "Signed rollover"
            }
        }
    }

    extension NativeBudgetDetail {
        private func results(for plan: BudgetPlan) -> [BudgetPeriodCalculation]? {
            guard let read = ledger.financialRead, let day = ledger.financialDay(referenceDate) else {
                return nil
            }
            return NativeBudgetAnalysis.evaluateIfAvailable(
                plan, read: read, cutoff: day, rates: currency?.value?.activeRates ?? [])?
                .calculation.value
        }

        typealias PeriodTime = (
            spent: (shown: String, spoken: String), carry: (shown: String, spoken: String)?,
            remaining: (shown: String, spoken: String)
        )

        private func periodTime(_ times: [FigureTime], _ result: BudgetPeriodCalculation) -> PeriodTime? {
            guard let remaining = result.remaining else { return nil }
            let (spent, rest) = (times[0].text, times[1].text)
            guard let carry = result.carry else { return (spent, nil, rest) }
            if carry.value.isZero {
                let zero = FigureEntry(hours: .zero, money: carry.value, as: .level, estimated: false)
                return (spent, figures.text(zero), rest)
            }
            guard carry.value == remaining.value else { return nil }
            return (spent, rest, rest)
        }

        private func periodTimes(
            _ plan: BudgetPlan, _ results: [BudgetPeriodCalculation]
        ) -> [EntityID<BudgetPeriod>: PeriodTime] {
            guard let read = ledger.financialRead, let day = ledger.financialDay(referenceDate),
                let times = figures.block({ basis in
                    let hours = basis.periods(
                        plan, calculations: results, at: (read, day, currency?.value?.activeRates ?? []))
                    return FigureBlock(
                        entries: results.flatMap { result in
                            [
                                FigureEntry(
                                    hours: hours[result.period]?.spent, money: result.spending.value, as: .level,
                                    estimated: result.spentFigure?.isEstimated == true),
                                FigureEntry(
                                    hours: hours[result.period]?.left, money: result.remaining?.value, as: .level,
                                    estimated: result.remainingFigure?.isEstimated == true),
                            ]
                        })
                })
            else { return [:] }
            var shown: [EntityID<BudgetPeriod>: PeriodTime] = [:]
            for (index, result) in results.enumerated() {
                guard let time = periodTime(Array(times[(index * 2)..<(index * 2 + 2)]), result) else { return [:] }
                shown[result.period] = time
            }
            return shown
        }
    }

    private struct NativeBudgetContentViewport<Content: View>: UIViewControllerRepresentable {
        let content: Content

        init(@ViewBuilder content: () -> Content) {
            self.content = content()
        }

        func makeUIViewController(context: UIViewControllerRepresentableContext<Self>) -> NativeBudgetContentController<
            Content
        > {
            NativeBudgetContentController(content: content, environment: context.environment)
        }

        func updateUIViewController(
            _ controller: NativeBudgetContentController<Content>, context: UIViewControllerRepresentableContext<Self>
        ) {
            controller.update(content: content, environment: context.environment)
        }

        static func dismantleUIViewController(_ controller: NativeBudgetContentController<Content>, coordinator: ()) {
            controller.removeContent()
        }
    }

    private struct NativeBudgetHostedContent<Content: View>: View {
        let content: Content
        let environment: EnvironmentValues

        var body: some View { content.environment(\.self, environment) }
    }

    @MainActor
    private final class NativeBudgetContentController<Content: View>: UIViewController {
        private let host: UIHostingController<NativeBudgetHostedContent<Content>>

        init(content: Content, environment: EnvironmentValues) {
            host = UIHostingController(rootView: NativeBudgetHostedContent(content: content, environment: environment))
            super.init(nibName: nil, bundle: nil)
            host.safeAreaRegions = []
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { return nil }

        override func loadView() {
            view = UIView()
            view.backgroundColor = .clear
            host.view.backgroundColor = .clear
            view.clipsToBounds = true
            addChild(host)
            host.view.clipsToBounds = true
            host.view.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(host.view)
            let safeArea = view.safeAreaLayoutGuide
            NSLayoutConstraint.activate([
                host.view.leadingAnchor.constraint(equalTo: safeArea.leadingAnchor),
                host.view.trailingAnchor.constraint(equalTo: safeArea.trailingAnchor),
                host.view.topAnchor.constraint(equalTo: safeArea.topAnchor),
                host.view.bottomAnchor.constraint(equalTo: safeArea.bottomAnchor),
            ])
            host.didMove(toParent: self)
        }

        func update(content: Content, environment: EnvironmentValues) {
            host.rootView = NativeBudgetHostedContent(content: content, environment: environment)
        }

        func removeContent() {
            guard host.parent === self else { return }
            host.willMove(toParent: nil)
            host.view.removeFromSuperview()
            host.removeFromParent()
        }
    }

    struct BudgetEditorRoute: Identifiable {
        let input: NativeBudgetInput
        var id: UUID { input.operationID }
    }
#endif
