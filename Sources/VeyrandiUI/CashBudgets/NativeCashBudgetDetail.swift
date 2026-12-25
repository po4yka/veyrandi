#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeCashBudgetDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let budgetID: EntityID<Budget>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var rateSession
        @Figures private var figures
        @State private var editor: CashBudgetEditorRoute?
        @State private var assignment: CashBudgetAssignmentRoute?
        @State private var use: CashBudgetUseRoute?
        @State private var move: CashBudgetMoveRoute?
        @State private var proposal: CashBudgetProposalRoute?
        private var source: NativeCashBudgetSource? {
            guard let book = ledger.book, let plan = book.planning.budgets.first(where: { $0.budget.id == budgetID }),
                plan.budget.metadata.state.isActive,
                let reference = plan.fundingTarget,
                let target = book.planning.targets.first(where: { $0.id == reference.id }),
                let categoryReference = plan.rules.first?.selection.categories.first,
                let category = book.catalog.categories.first(where: { $0.id == categoryReference.id })
            else { return nil }
            return NativeCashBudgetSource.ifValid(plan: plan, target: target, category: category)
        }
        private var evaluation: NativeBudgetEvaluation? {
            guard let source, let read = ledger.financialRead, let day = ledger.financialDay(referenceDate)
            else { return nil }
            return NativeBudgetAnalysis.evaluateIfAvailable(
                source.plan, read: read, cutoff: day, rates: rateSession?.value?.activeRates ?? [])
        }

    }

    extension NativeCashBudgetDetail {
        @ViewBuilder var body: some View {
            let captured = evaluation
            LumenList {
                if let source {
                    NativeCashBudgetStandingSection(plan: source.plan, evaluation: captured)
                    terms(source)
                    fundingSummary(captured?.funding)
                    periods(source.plan, results: captured?.calculation.value, funding: captured?.funding)
                    NativeBudgetRemoveSection(budgetID: budgetID)
                } else {
                    Text.shell("Unavailable")
                }
            }
            .accessibilityIdentifier("native.budget.cash.detail")
            .navigationTitle(Text(verbatim: ownerName))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if let source, let input = NativeCashBudgetInput.editingIfAvailable(source) {
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            editor = .init(input: input)
                        } label: {
                            Text.shell("Edit")
                        }
                        .accessibilityIdentifier("native.budget.cash.edit").nativeWriteControl()
                    }
                }
            }
            .sheet(item: $editor) { route in
                NativeCashBudgetForm(input: route.input, locale: locale, draft: nil, now: ledger.now())
            }
            .sheet(item: $assignment) { route in
                NativeCashBudgetAssignmentForm(input: route.input, locale: locale, draft: nil)
            }
            .sheet(item: $use) { route in NativeCashBudgetUseForm(input: route.input, locale: locale, draft: nil) }
            .sheet(item: $move) { route in NativeCashBudgetMoveForm(input: route.input, locale: locale, draft: nil) }
            .sheet(item: $proposal) { route in
                NativeCashBudgetProposalForm(input: route.input, locale: locale, draft: nil)
            }
            .leavesWhenRemoved(source?.plan.budget.metadata.state.isActive)
        }
        private func terms(_ source: NativeCashBudgetSource) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: NativeNameMask.name(source.category.name, hidden: hidden)).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Category")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.cash.categoryValue")
                LabeledContent {
                    Text(verbatim: source.plan.budget.definition.currency.code).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Currency")
                }
                LabeledContent {
                    NativeBudgetCycleLabel(cycle: source.plan.schedule.cycle)
                } label: {
                    Text.shell("Repeat every")
                }
                .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.cash.cycle")
                date("Start date", source.plan.schedule.anchor)
                date("Repeat until", source.plan.schedule.horizon.end)
            }
        }
        @ViewBuilder private func fundingSummary(_ run: FundingRun?) -> some View {
            Section {
                if let run, run.isComplete || run.lacksOnlyRates(outside: [run.read.reportingCurrency]) {
                    money("Not set aside", run.unassigned, identifier: "native.budget.cash.pool")
                    money("Not enough to set aside", run.shortage, identifier: "native.budget.cash.shortage")
                    fundAction
                } else if !(run?.gaps.contains { if case .conversion = $0 { true } else { false } } ?? false) {
                    Text.shell("Budget source inputs are incomplete.")
                }
            }
            if let run, let book = ledger.book, let pool = NativeCashBudgetPool.makeIfAvailable(run: run, book: book) {
                poolSources(pool)
            }
        }
        private func periods(
            _ plan: BudgetPlan, results: [BudgetPeriodCalculation]?, funding: FundingRun?
        ) -> some View {
            ForEach(Array(plan.periods.enumerated()), id: \.element.id) { index, period in
                let result = results?.first { $0.period == period.id }
                Section {
                    if let result, result.isComplete {
                        let id = "native.budget.cash.period."
                        quantity("Money set aside", result.capacity, identifier: id + "assigned.\(index)")
                        quantity("Spent", result.spending)
                        leftOrOver(result, index: index)
                    } else {
                        Text.shell("Budget source inputs are incomplete.")
                    }
                    if let source, let funding, let book = ledger.book {
                        ForEach(
                            NativeCashBudgetFunding.inactiveUses(source, period: period, run: funding, book: book)
                        ) { NativeInactiveLinkRow(title: "Spending not counted", link: $0) }
                    }
                    if let source, let day = ledger.financialDay(referenceDate) {
                        consumeActions(source: source, period: period, day: day)
                        Button {
                            assignment = .init(
                                input: .init(
                                    budget: source, period: period, cutoff: day,
                                    timeZoneIdentifier: TimeZone.current.identifier))
                        } label: {
                            Text.shell("Set aside")
                        }.buttonStyle(.actionCapsule)
                            .disabled(!period.metadata.state.isActive || ledger.isSaving || ledger.isLoading)
                            .accessibilityIdentifier("native.budget.cash.assign." + period.id.rawValue.uuidString)
                            .nativeWriteControl()
                    }
                } header: {
                    if let title = periodTitle(period.definition.dates) {
                        Text(verbatim: title)
                    } else {
                        Text.shell("Unavailable")
                    }
                }
            }
        }
        private func moveButton(
            _ allocation: FundingAllocation, source: NativeCashBudgetSource, period: BudgetPeriod, day: FinancialDate
        ) -> some View {
            Button {
                move = .init(
                    input: .init(
                        budget: source, period: period, allocation: allocation, cutoff: day,
                        timeZoneIdentifier: TimeZone.current.identifier))
            } label: {
                Text.shell("Move money set aside")
            }.buttonStyle(.actionCapsule)
                .disabled(ledger.isSaving || ledger.isLoading || !period.metadata.state.isActive)
                .accessibilityIdentifier(
                    "native.budget.cash.move." + period.id.rawValue.uuidString + "."
                        + allocation.id.rawValue.uuidString
                )
                .nativeWriteControl()
        }
        private func consumeActions(
            source: NativeCashBudgetSource, period: BudgetPeriod, day: FinancialDate
        ) -> some View {
            let allocations =
                ledger.book?.planning.allocations.filter {
                    $0.metadata.state.isActive && $0.target.id == source.target.id
                        && $0.period == period.definition.dates && remaining($0)?.isPositive != false
                } ?? []
            return ForEach(allocations, id: \.id) { allocation in
                Button {
                    use = .init(
                        input: .init(
                            budget: source, period: period, allocation: allocation, cutoff: day,
                            timeZoneIdentifier: TimeZone.current.identifier))
                } label: {
                    allocationLabel(allocation)
                }
                .disabled(ledger.isSaving || ledger.isLoading || !period.metadata.state.isActive)
                .accessibilityIdentifier(
                    "native.budget.cash.consume." + period.id.rawValue.uuidString + "."
                        + allocation.id.rawValue.uuidString
                )
                .nativeWriteControl()
                Button {
                    var input = NativeCashBudgetUseInput(
                        budget: source, period: period, allocation: allocation, cutoff: day,
                        timeZoneIdentifier: TimeZone.current.identifier)
                    input.choice = .released(confirmedProtectedRelease: false)
                    use = .init(input: input)
                } label: {
                    allocationLabel(allocation, release: true)
                }
                .disabled(ledger.isSaving || ledger.isLoading || !period.metadata.state.isActive)
                .accessibilityIdentifier(
                    "native.budget.cash.release." + period.id.rawValue.uuidString + "."
                        + allocation.id.rawValue.uuidString
                )
                .nativeWriteControl()
                moveButton(allocation, source: source, period: period, day: day)
            }
        }
    }

    extension NativeCashBudgetDetail {
        private func poolSources(_ pool: NativeCashBudgetPool) -> some View {
            Section {
                ForEach(pool.included) { account in
                    LabeledContent {
                        if hidden {
                            Text.shell("Amounts are hidden")
                        } else if let balance = account.balance {
                            figureText(balance)
                        }
                    } label: {
                        Text(verbatim: NativeNameMask.name(account.name, hidden: hidden))
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.cash.pool.in")
                }
                ForEach(pool.excluded) { account in
                    LabeledContent {
                        Text.shell("Not counted").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text(verbatim: NativeNameMask.name(account.name, hidden: hidden))
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.cash.pool.out")
                }
                money("Deficit", pool.deficit, identifier: "native.budget.cash.pool.deficit")
                ForEach(pool.unknownRates, id: \.code) { currency in
                    Text.shell("No rate for \(currency.code). This amount is not counted.")
                }
                money("Set aside in budgets", pool.heldByBudgets, identifier: "native.budget.cash.pool.budgets")
                money("Set aside for goals", pool.heldByGoals, identifier: "native.budget.cash.pool.goals")
                money("Set aside for plans", pool.heldByPlans, identifier: "native.budget.cash.pool.plans")
            } header: {
                Text.shell("How this is counted")
            } footer: {
                Text.shell("Expected income and credit are not counted.")
            }
        }
        private func periodTitle(_ range: FinancialDateRange) -> String? {
            guard let start = NativeFinancialDay.display(range.start), let end = NativeFinancialDay.display(range.end)
            else { return nil }
            return start.formatted(.dateTime.shown(in: locale).year().month().day()) + " – "
                + end.formatted(.dateTime.shown(in: locale).year().month().day())
        }
        private func date(_ title: LocalizedStringKey, _ value: FinancialDate) -> some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(value) {
                    Text(verbatim: date.formatted(.dateTime.shown(in: locale).year().month().day()))
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
        }
        @ViewBuilder private func leftOrOver(_ result: BudgetPeriodCalculation, index: Int) -> some View {
            switch result.capacity.flatMap({ NativeCashBudgetStanding.figure(setAside: $0, spent: result.spending) }) {
            case .left(let left): quantity("Left", left, identifier: "native.budget.cash.period.left.\(index)")
            case .over(let over): quantity("Over", over, identifier: "native.budget.cash.period.over.\(index)")
            case nil: EmptyView()
            }
        }
        private func quantity(
            _ title: LocalizedStringKey, _ value: ExactQuantity?, identifier: String = ""
        ) -> some View {
            let projection = value.flatMap(NativeMoneyDisplay.displayAmountIfAvailable)
            return money(
                title, projection?.money, rounded: projection?.quantization.wasRounded == true, identifier: identifier)
        }
        private func money(
            _ title: LocalizedStringKey, _ value: Money?, rounded: Bool = false, identifier: String = ""
        ) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let value {
                    figureText(value, rounded: rounded)
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }
        @ViewBuilder private func figureText(_ value: Money, rounded: Bool = false) -> some View {
            let today = ledger.financialDay(referenceDate)
            if let today, let time = figures.text(value, on: today, as: .level, estimated: rounded) {
                Text(verbatim: time.shown).monospacedDigit().accessibilityLabel(Text(verbatim: time.spoken))
            } else {
                Text(verbatim: (rounded ? "≈ " : "") + Localizer(locale: locale).money(value)).monospacedDigit()
            }
        }
    }
    extension NativeCashBudgetDetail {
        @ViewBuilder private var fundAction: some View {
            if let source, let read = ledger.financialRead, let day = ledger.financialDay(referenceDate),
                let input = NativeCashBudgetProposalInput.ifAvailable(
                    currency: source.plan.budget.definition.currency, read: read, cutoff: day,
                    timeZoneIdentifier: TimeZone.current.identifier), !input.lines.isEmpty
            {
                Button {
                    proposal = .init(input: input)
                } label: {
                    Text.shell("Set aside for envelopes")
                }
                .buttonStyle(.actionCapsule).disabled(ledger.isSaving || ledger.isLoading)
                .accessibilityIdentifier("native.budget.cash.fund").nativeWriteControl()
            }
        }

        private var ownerName: String {
            NativePlanningOwnerLabel.text(
                source?.plan.budget.definition.name ?? "", kind: .budget, hidden: hidden, locale: locale)
        }

        private func remaining(_ allocation: FundingAllocation) -> Money? {
            allocation.remainingIfAvailable(
                after: ledger.book?.planning.uses.filter { $0.allocation.id == allocation.id } ?? [])
        }

        private func allocationLabel(_ allocation: FundingAllocation, release: Bool = false) -> some View {
            VStack(alignment: .leading) {
                Text.shell(release ? "Free up money set aside" : "Use money set aside")
                if hidden {
                    Text.shell("Amounts are hidden").font(Font.allo(.footnote))
                } else {
                    let left = remaining(allocation) ?? allocation.assignment.money
                    Text(verbatim: Localizer(locale: locale).money(left))
                        .font(Font.allo(.footnote)).monospacedDigit()
                }
                NativeFundingSourceLabel(source: allocation.assignment.source, book: ledger.book).font(
                    Font.allo(.footnote))
            }
        }
    }
#endif
