#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeCashBudgetDetail: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        let budgetID: EntityID<Budget>
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.nativeCurrencySession) private var rateSession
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
            return NativeCashBudgetSource.checked(plan: plan, target: target, category: category)
        }
        private var evaluation: NativeBudgetEvaluation? {
            guard let source, let read = ledger.financialRead, let day = NativeFinancialDay.current(referenceDate)
            else { return nil }
            do {
                return try NativeBudgetAnalysis.evaluate(
                    source.plan, read: read, cutoff: day, rates: rateSession?.value?.activeRates ?? [])
            } catch {
                NativeFailureLog.record("cash budget detail evaluation", error)
                return nil
            }
        }

    }

    extension NativeCashBudgetDetail {
        @ViewBuilder var body: some View {
            let captured = evaluation
            LumenList {
                if let source {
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
                if let source, let input = editInput(source) {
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
            .sheet(item: $editor) { route in NativeCashBudgetForm(input: route.input, locale: locale, draft: nil) }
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
                    Text(verbatim: source.category.name).foregroundStyle(Lumen.secondaryInk)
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
                date("Anchor date", source.plan.schedule.anchor)
                date("Horizon end", source.plan.schedule.horizon.end)
            }
        }
        @ViewBuilder private func fundingSummary(_ funding: FundingRun?) -> some View {
            Section {
                if let funding, funding.isComplete {
                    money("Unassigned pool", funding.unassigned, identifier: "native.budget.cash.pool")
                    money("Funding shortage", funding.shortage, identifier: "native.budget.cash.shortage")
                    fundAction
                } else {
                    Text.shell("Budget source inputs are incomplete.")
                }
            }
            if let funding, let book = ledger.book,
                let pool = fundingPool(funding, book: book)
            {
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
                        quantity("Assigned", result.capacity, identifier: "native.budget.cash.period.assigned.\(index)")
                        quantity("Spending", result.spending)
                        quantity(
                            "Outstanding", result.remaining, identifier: "native.budget.cash.period.remaining.\(index)")
                    } else {
                        Text.shell("Budget source inputs are incomplete.")
                    }
                    if let source, let funding, let book = ledger.book {
                        ForEach(
                            NativeCashBudgetFunding.inactiveUses(source, period: period, run: funding, book: book)
                        ) { NativeInactiveLinkRow(title: "Spending not counted", link: $0) }
                    }
                    if let source, let day = NativeFinancialDay.current(referenceDate) {
                        consumeActions(source: source, period: period, day: day)
                        Button {
                            assignment = .init(
                                input: .init(
                                    budget: source, period: period, cutoff: day,
                                    timeZoneIdentifier: TimeZone.current.identifier))
                        } label: {
                            Text.shell("Assign cash")
                        }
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
                Text.shell("Move assigned money")
            }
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
                            Text(verbatim: Localizer(locale: locale).money(balance)).monospacedDigit()
                        }
                    } label: {
                        Text(verbatim: account.name)
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.cash.pool.in")
                }
                ForEach(pool.excluded) { account in
                    LabeledContent {
                        Text.shell("Not counted").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text(verbatim: account.name)
                    }
                    .accessibilityElement(children: .combine).accessibilityIdentifier("native.budget.cash.pool.out")
                }
                money("Deficit", pool.deficit, identifier: "native.budget.cash.pool.deficit")
                ForEach(pool.unknownRates, id: \.code) { currency in
                    Text.shell("No rate for \(currency.code). Left out of the pool.")
                }
                money("Held by budgets", pool.heldByBudgets, identifier: "native.budget.cash.pool.budgets")
                money("Held by goals", pool.heldByGoals, identifier: "native.budget.cash.pool.goals")
                money("Held by plans", pool.heldByPlans, identifier: "native.budget.cash.pool.plans")
            } header: {
                Text.shell("Pool sources")
            } footer: {
                Text.shell("Expected income and credit are not counted.")
            }
        }
        private func periodTitle(_ range: FinancialDateRange) -> String? {
            guard let start = NativeFinancialDay.display(range.start), let end = NativeFinancialDay.display(range.end)
            else { return nil }
            return start.formatted(.dateTime.locale(locale).year().month().day()) + " – "
                + end.formatted(.dateTime.locale(locale).year().month().day())
        }
        private func date(_ title: LocalizedStringKey, _ value: FinancialDate) -> some View {
            LabeledContent {
                if let date = NativeFinancialDay.display(value) {
                    Text(verbatim: date.formatted(.dateTime.locale(locale).year().month().day()))
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
        }
        private func quantity(
            _ title: LocalizedStringKey, _ value: ExactQuantity?, identifier: String = ""
        ) -> some View {
            let projection = value.flatMap { NativeBudgetAnalysis.recordedDisplayAmount($0) }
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
                    Text(verbatim: (rounded ? "≈ " : "") + Localizer(locale: locale).money(value)).monospacedDigit()
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }
    }
    extension NativeCashBudgetDetail {
        @ViewBuilder private var fundAction: some View {
            if let source, let read = ledger.financialRead, let day = NativeFinancialDay.current(referenceDate),
                let input = proposalInput(source, read: read, day: day), !input.lines.isEmpty
            {
                Button {
                    proposal = .init(input: input)
                } label: {
                    Text.shell("Fund envelopes")
                }
                .disabled(ledger.isSaving || ledger.isLoading)
                .accessibilityIdentifier("native.budget.cash.fund").nativeWriteControl()
            }
        }

        private var ownerName: String {
            NativePlanningOwnerLabel.text(
                source?.plan.budget.definition.name ?? "", kind: .budget, hidden: hidden, locale: locale)
        }

        private func remaining(_ allocation: FundingAllocation) -> Money? {
            do {
                return try allocation.remaining(
                    after: ledger.book?.planning.uses.filter { $0.allocation.id == allocation.id } ?? [])
            } catch {
                NativeFailureLog.record("cash budget detail remaining", error)
                return nil
            }
        }

        private func editInput(_ source: NativeCashBudgetSource) -> NativeCashBudgetInput? {
            do {
                return try NativeCashBudgetInput(editing: source)
            } catch {
                NativeFailureLog.record("cash budget detail editor", error)
                return nil
            }
        }

        private func fundingPool(_ funding: FundingRun, book: LedgerBook) -> NativeCashBudgetPool? {
            do {
                return try NativeCashBudgetPool.make(run: funding, book: book)
            } catch {
                NativeFailureLog.record("cash budget detail pool", error)
                return nil
            }
        }

        private func proposalInput(
            _ source: NativeCashBudgetSource, read: FinancialEngineRead, day: FinancialDate
        ) -> NativeCashBudgetProposalInput? {
            do {
                return try NativeCashBudgetProposalInput(
                    currency: source.plan.budget.definition.currency, read: read, cutoff: day,
                    timeZoneIdentifier: TimeZone.current.identifier)
            } catch {
                NativeFailureLog.record("cash budget detail proposal", error)
                return nil
            }
        }

        private func allocationLabel(_ allocation: FundingAllocation, release: Bool = false) -> some View {
            VStack(alignment: .leading) {
                Text.shell(release ? "Release reserved cash" : "Use reserved cash")
                if hidden {
                    Text.shell("Amounts are hidden").font(.caption)
                } else {
                    Group {
                        if let left = remaining(allocation) {
                            Text(verbatim: Localizer(locale: locale).money(left)).monospacedDigit()
                        } else {
                            Text.shell("Unavailable")
                        }
                    }
                    .font(.caption)
                }
                NativeFundingSourceLabel(source: allocation.assignment.source, book: ledger.book).font(.caption)
            }
        }
    }
#endif
