#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct PlanningRoot: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var draftRecovery: NativePlanningDraftSession?
        @State private var selectedDraft: PlanningDraftRoute?
        @State private var subscriptionEditor: SubscriptionEditorRoute?
        @State private var subscriptionPicker = false
        @State private var subscriptionStart: NativeSubscriptionStart?
        @State private var editor: BudgetEditorRoute?
        @State private var goalEditor: GoalEditorRoute?
        @State private var cashEditor: CashBudgetEditorRoute?
        @State private var bars: NativeBudgetBars = [:]
        @State private var lead: NativePlanningLead?
        @State private var leadPending = true
        @State private var repeatingPayment: NativeRepeatingPaymentRoute?
        @State private var isCreatingRepeatingPayment = false
        @State private var agenda = NativePlanningAgendaRoutes()
        @State private var planForm: NativePlanFormRoute?
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?

        @Environment(ShellState.self) private var shell
        @Environment(\.nativePurchases) private var purchases

        private var isEmptySharedSpace: Bool {
            !shell.capturedSpace.isPersonal && budgets.isEmpty && ledger.book?.events.isEmpty == true
                && purchases?.book.waits.isEmpty != false
                && purchases?.book.captures.contains { $0.state == .pending } != true
        }

        private var budgets: [BudgetPlan] {
            (ledger.book?.planning.budgets ?? []).filter { $0.budget.metadata.state.isActive }
        }

        var body: some View {
            ScrollViewReader { proxy in
                planningList.onChange(of: agenda.scrollTarget) { _, day in
                    if let day { proxy.scrollTo(day, anchor: .top) }
                }
            }
            .planningAgendaSheets($agenda)
        }

        private var upcoming: NativePlannedAgenda? {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return nil }
            return NativePlannedCalendar.agendaIfAvailable(in: book, today: today)
        }

        private var planningList: some View {
            let payments = upcoming
            let calendar = NativePlanningAgendaSection(agenda: payments, routes: $agenda)
            let empty = payments?.groups.isEmpty == true
            return List {
                NativeRootHeader()
                Group {
                    if !empty { calendar }
                    goalsSection
                    NativePlanningContextCard()
                    budgetsSection
                    subscriptionsSection
                    NativeRepeatingPaymentsSection(selected: $repeatingPayment)
                    if empty { calendar }
                    if isEmptySharedSpace {
                        NativePlanningEmptyDecisions()
                    } else {
                        NativePurchaseDecisionsLink()
                    }
                    Section {
                        if !isEmptySharedSpace { NativeWorkComparisonLink() }
                        NativePlansLink()
                        NativeLifeToolsLink(root: .planning)
                    }
                    NativePlanningDraftList(recovery: draftRecovery) { selectedDraft = PlanningDraftRoute(value: $0) }
                }
                .lumenListRows()
            }
            .accessibilityIdentifier("shell.root.planning")
            .safeAreaInset(edge: .bottom) {
                if let notice { NativeBudgetUndoBanner(notice: notice) }
            }
            .rootChrome(for: .planning, mood: lead.map { LumenHeroMood(pace: $0.pace).lumen } ?? .neutral)
            .environment(\.planningMenu, menu)
            .sheet(item: $planForm) { NativePlanForm(route: $0, locale: locale) }
            .onChange(of: ledger.spaceID) { _, _ in
                notice?.clear()
                lead = nil
                leadPending = true
            }
            .task(id: ledger.spaceID) { await reloadDrafts() }
            .budgetBars($bars, today: ledger.financialDay(referenceDate))
            .task(
                id: LeadKey(
                    basis: ledger.financialRead?.basis, today: ledger.financialDay(referenceDate),
                    rates: currency?.value?.activeRates ?? [])
            ) {
                await reloadLead()
            }
            .onChange(of: ledger.financialRead?.basis) { _, _ in Task { await reloadDrafts() } }
            .sheet(item: $repeatingPayment) { NativeRepeatingPaymentSheet(id: $0.id) }
            .sheet(isPresented: $isCreatingRepeatingPayment) { NativeRepeatingPaymentForm(original: nil) }
            .sheet(item: $selectedDraft, onDismiss: refreshDrafts) { draft in
                NativePlanningDraftRestore(draft: draft.value)
            }
            .sheet(item: $subscriptionEditor) { route in
                NativeSubscriptionForm(
                    original: route.original, spaceID: route.spaceID, day: route.day, locale: locale,
                    start: route.start)
            }
            .sheet(isPresented: $subscriptionPicker, onDismiss: openChosenSubscription) {
                NativeSubscriptionPicker { subscriptionStart = $0 }
            }
            .sheet(item: $editor, onDismiss: refreshDrafts) { route in
                NativeBudgetForm(input: route.input, locale: locale, draft: nil)
            }
            .sheet(item: $goalEditor, onDismiss: refreshDrafts) { route in
                NativeGoalForm(input: route.input, locale: locale, draft: nil, now: ledger.now())
            }
            .sheet(item: $cashEditor, onDismiss: refreshDrafts) { route in
                NativeCashBudgetForm(input: route.input, locale: locale, draft: nil, now: ledger.now())
            }
        }
        private func refreshDrafts() { Task { await reloadDrafts() } }

        private var menu: NativePlanningMenu {
            NativePlanningMenu(
                hasBudget: !budgets.isEmpty,
                canCreate: ledger.financialRead != nil,
                budget: {
                    notice?.clear()
                    guard let day = ledger.financialDay(referenceDate) else { return }
                    do {
                        editor = .init(
                            input: .init(spaceID: ledger.spaceID, anchor: day, horizonEnd: try day.adding(days: 365)))
                    } catch {
                        editor = nil
                    }
                },
                cashBudget: newCashBudget,
                subscription: {
                    subscriptionStart = nil
                    subscriptionPicker = true
                },
                repeating: { isCreatingRepeatingPayment = true },
                goal: { goalEditor = .init(input: .init(spaceID: ledger.spaceID)) },
                purchase: { planForm = .init(original: nil, purchase: true) },
                expense: { planForm = .init(original: nil, purchase: false) })
        }

        @ViewBuilder private func budgetLabel(_ plan: BudgetPlan) -> some View {
            let name = NativePlanningOwnerLabel.text(
                plan.budget.definition.name, kind: .budget, hidden: hidden, locale: locale)
            if let shares = bars[plan.budget.id] {
                NativeBudgetRowLabel(name: name, shares: shares)
            } else {
                Text(verbatim: name)
            }
        }

        private func reloadDrafts() async {
            let model: NativePlanningDraftSession
            if let draftRecovery, draftRecovery.ledger === ledger {
                model = draftRecovery
            } else {
                model = NativePlanningDraftSession(ledger: ledger)
            }
            draftRecovery = model
            await model.loadDrafts()
        }

    }

    extension PlanningRoot {
        fileprivate struct LeadKey: Hashable {
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
        }

        fileprivate func reloadLead() async {
            guard let read = ledger.financialRead, let today = ledger.financialDay(referenceDate) else {
                lead = nil
                if ledger.financialRead != nil { leadPending = false }
                return
            }
            let rates = currency?.value?.activeRates ?? []
            let result = await offMainActor { NativePlanningLead.make(read: read, today: today, rates: rates) }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis {
                lead = result
                leadPending = false
            }
        }

        @ViewBuilder fileprivate var budgetsSection: some View {
            if lead != nil || !budgets.isEmpty {
                budgetsBlock
            }
        }

        private var budgetsBlock: some View {
            Section {
                if let lead, let plan = budgets.first(where: { $0.budget.id == lead.budgetID }) {
                    NativePlanningLeadBlock(lead: lead, plan: plan)
                } else if leadPending, let plan = budgets.first(where: { $0.budget.definition.mode == .expenseLimit }) {
                    NativeBudgetLeadLoading(name: NativeBudgetLeadName.text(plan, hidden: hidden, locale: locale))
                } else if ledger.book != nil, !budgets.contains(where: { $0.budget.definition.mode == .expenseLimit }) {
                    NativePlanningNoBudget()
                }
                ForEach(budgets.filter { $0.budget.id != lead?.budgetID }, id: \.budget.id) { plan in
                    NavigationLink(
                        value: ShellRoute.budget(
                            root: .planning, spaceID: ledger.spaceID.rawValue, budgetID: plan.budget.id.rawValue)
                    ) {
                        budgetLabel(plan)
                    }
                    .accessibilityIdentifier(
                        (plan.budget.definition.mode == .cashAssignment
                            ? "native.budget.cash.row." : "native.budget.row.") + plan.budget.id.rawValue.uuidString
                    )
                }
            } header: {
                Text.shell("Budgets").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func newCashBudget() {
            notice?.clear()
            guard let day = ledger.financialDay(referenceDate) else { return }
            do {
                var input = NativeCashBudgetInput(
                    spaceID: ledger.spaceID, anchor: day, horizonEnd: try day.adding(days: 13))
                input.cycle = .weeks(1)
                cashEditor = .init(input: input)
            } catch {
                cashEditor = nil
            }
        }

        @ViewBuilder private var subscriptionsSection: some View {
            if ledger.book?.planning.subscriptions.isEmpty == false {
                subscriptionsBlock
            }
        }

        private var subscriptionsBlock: some View {
            Section {
                subscriptionLinks
                let numbers = NativePlanNumbers(hidden ? ledger.book?.planning : nil)
                ForEach(activeSubscriptions, id: \.subscription.id) { owner in
                    NavigationLink(
                        value: ShellRoute.subscription(
                            root: .planning, spaceID: ledger.spaceID.rawValue, ownerID: owner.subscription.id.rawValue)
                    ) {
                        SubscriptionOwnerLabel(owner: owner, numbers: numbers)
                    }.accessibilityIdentifier("native.subscription.row.\(owner.subscription.id.rawValue.uuidString)")
                }
                subscriptionListLinks
            } header: {
                Text.shell("Subscriptions").foregroundStyle(Lumen.secondaryInk)
            }
        }

        @ViewBuilder private var subscriptionLinks: some View {
            if ledger.book?.planning.subscriptions.isEmpty == false {
                NativeSubscriptionCostsLink(root: .planning)
                NavigationLink(
                    value: ShellRoute.subscriptionReview(root: .planning, spaceID: ledger.spaceID.rawValue)
                ) {
                    LabeledContent {
                        if toReview > 0 { Text("\(toReview) to review", bundle: .module) }
                    } label: {
                        Text.shell("Review subscriptions")
                    }
                }
                .accessibilityIdentifier("native.subscription.review.open")
            }
        }

        @ViewBuilder private var subscriptionListLinks: some View {
            if otherSubscriptions > 0 {
                NavigationLink(value: ShellRoute.subscriptions(root: .planning, spaceID: ledger.spaceID.rawValue)) {
                    LabeledContent {
                        Text(otherSubscriptions, format: .number).foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Paused, ending and ended")
                    }
                }
                .accessibilityIdentifier("native.subscriptions.others")
            }
            if ledger.book?.planning.subscriptions.isEmpty == false {
                NavigationLink(value: ShellRoute.subscriptions(root: .planning, spaceID: ledger.spaceID.rawValue)) {
                    Text.shell("All subscriptions")
                }
                .accessibilityIdentifier("native.subscriptions.open")
            }
        }

        private var activeSubscriptions: [SubscriptionPlan] {
            guard let today = ledger.financialDay(referenceDate) else { return [] }
            return NativeSubscriptionStatus.groups(ledger.book?.planning.subscriptions ?? [], on: today)
                .first { $0.group == .active }?.plans ?? []
        }

        private var otherSubscriptions: Int {
            guard let today = ledger.financialDay(referenceDate) else { return 0 }
            return NativeSubscriptionStatus.groups(ledger.book?.planning.subscriptions ?? [], on: today)
                .filter { $0.group == .pausedOrEnding || $0.group == .ended }.map(\.plans.count).reduce(0, +)
        }

        private var toReview: Int {
            guard let book = ledger.book, let today = ledger.financialDay(referenceDate) else { return 0 }
            let plans = book.planning.subscriptions.filter { $0.subscription.metadata.state.isActive }
            let decisions: [SubscriptionDecisionPoint]
            do {
                decisions = try SubscriptionDecisionPoints.evaluate(plans, accounts: book.accounts, today: today)
            } catch {
                decisions = []
            }
            let usage = SubscriptionPortfolio.dueForUsageReview(plans, today: today)
            return Set(decisions.map(\.subscription) + usage.map(\.subscription.id)).count
        }

        private func openChosenSubscription() {
            guard let start = subscriptionStart, let day = ledger.financialDay(referenceDate) else { return }
            subscriptionStart = nil
            subscriptionEditor = .init(original: nil, spaceID: ledger.spaceID, day: day, start: start)
        }

        @ViewBuilder private var goalsSection: some View {
            if let planning = ledger.book?.planning {
                let active = planning.goals.filter { goal in
                    goal.metadata.state.isActive
                        && planning.targets.first { $0.id == goal.target.id }?.metadata.state.isActive == true
                }
                let ids = Set(active.map(\.id))
                let archived = planning.goals.filter { !ids.contains($0.id) }
                if !active.isEmpty { goalsBlock(active, header: "Goals") }
                if !archived.isEmpty { goalsBlock(archived, header: "Archived goals") }
            }
        }

        private func goalsBlock(_ goals: [SavingsGoal], header: LocalizedStringKey) -> some View {
            Section {
                ForEach(goals, id: \.id) { goal in
                    NavigationLink(
                        value: ShellRoute.goal(
                            root: .planning, spaceID: ledger.spaceID.rawValue, goalID: goal.id.rawValue)
                    ) {
                        Text(
                            verbatim: NativePlanningOwnerLabel.text(
                                ledger.book?.planning.targets.first { $0.id == goal.target.id }?.name ?? "",
                                kind: .goal, hidden: hidden, locale: locale))
                    }
                    .accessibilityIdentifier("native.goal.row.\(goal.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell(header).foregroundStyle(Lumen.secondaryInk)
            }
        }

    }
#endif
