#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Planning reads saved schedules from the same accepted generation as its financial inputs.
    struct PlanningRoot: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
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
        @State private var repeatingPayment: NativeRepeatingPaymentRoute?
        @State private var isCreatingRepeatingPayment = false
        @State private var agenda = NativePlanningAgendaRoutes()
        @Environment(NativeBudgetUndoNotice.self) private var notice: NativeBudgetUndoNotice?
        /// After a restore the Undo button leaves with its notice, so VoiceOver lands on New budget.
        @AccessibilityFocusState private var newBudgetFocused: Bool

        /// Removed budgets are archived; Planning lists only the active ones.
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

        private var planningList: some View {
            List {
                NativeRootHeader()
                NativePlanningAgendaSection(routes: $agenda)
                NativePlanningContextCard()
                budgetsSection
                subscriptionsSection
                NativeRepeatingPaymentsSection(
                    selected: $repeatingPayment, isCreating: $isCreatingRepeatingPayment)
                NativePurchaseDecisionsLink()
                NativeWorkComparisonLink()
                NativePlansLink()
                NativeLifeToolsLink(root: .planning)
                goalsSection
                NativePlanningDraftList(recovery: draftRecovery) { selectedDraft = PlanningDraftRoute(value: $0) }
            }
            .accessibilityIdentifier("shell.root.planning")
            .safeAreaInset(edge: .bottom) {
                if let notice { NativeBudgetUndoBanner(notice: notice) }
            }
            .rootChrome(for: .planning)
            .onChange(of: ledger.spaceID) { _, _ in notice?.clear() }
            .onChange(of: notice?.restoredCount) { _, _ in newBudgetFocused = true }
            .task(id: ledger.spaceID) { await reloadDrafts() }
            .budgetBars($bars, today: NativeFinancialDay.current(referenceDate))
            .task(id: LeadKey(basis: ledger.financialRead?.basis, today: NativeFinancialDay.current(referenceDate))) {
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
                NativeGoalForm(input: route.input, locale: locale, draft: nil)
            }
            .sheet(item: $cashEditor, onDismiss: refreshDrafts) { route in
                NativeCashBudgetForm(input: route.input, locale: locale, draft: nil)
            }
        }
        private func refreshDrafts() { Task { await reloadDrafts() } }

        /// The name of a budget, with its bar and status once the current period is calculated. A cash budget keeps
        /// its name only: its remaining amount is the outstanding funded cash, not the limit less the spending.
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
        }

        /// Evaluates the lead off the main actor; a newer basis or day cancels the older task.
        fileprivate func reloadLead() async {
            guard let read = ledger.financialRead, let today = NativeFinancialDay.current(referenceDate) else {
                lead = nil
                return
            }
            let task = Task.detached(priority: .userInitiated) { NativePlanningLead.make(read: read, today: today) }
            let result = await withTaskCancellationHandler {
                await task.value
            } onCancel: {
                task.cancel()
            }
            if !Task.isCancelled, ledger.financialRead?.basis == read.basis { lead = result }
        }

        fileprivate var budgetsSection: some View {
            Section {
                if let lead {
                    NavigationLink(
                        value: ShellRoute.budget(
                            root: .planning, spaceID: ledger.spaceID.rawValue, budgetID: lead.budgetID.rawValue)
                    ) {
                        VStack(alignment: .leading, spacing: 12) {
                            NativePlanningLeadSentence(lead: lead)
                            if let shares = bars[lead.budgetID] { NativeBudgetBar(shares: shares, style: .lead) }
                        }
                        .padding(.vertical, 4)
                    }
                }
                Button {
                    notice?.clear()
                    if let day = NativeFinancialDay.current(referenceDate), let end = try? day.adding(days: 365) {
                        editor = .init(input: .init(spaceID: ledger.spaceID, anchor: day, horizonEnd: end))
                    }
                } label: {
                    Text.shell("New budget")
                }
                .buttonStyle(.actionCapsule)
                .disabled(ledger.financialRead == nil)
                .accessibilityFocused($newBudgetFocused)
                .accessibilityIdentifier("native.budget.new").nativeWriteControl()
                newCashBudgetButton
                if ledger.book != nil, budgets.isEmpty {
                    Text.shell("No budget records yet").accessibilityIdentifier("shell.empty.planning")
                }
                ForEach(budgets, id: \.budget.id) { plan in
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
                Text.shell("Budgets")
            }
        }

        private var newCashBudgetButton: some View {
            Button {
                notice?.clear()
                if let day = NativeFinancialDay.current(referenceDate), let end = try? day.adding(days: 13) {
                    var input = NativeCashBudgetInput(spaceID: ledger.spaceID, anchor: day, horizonEnd: end)
                    input.cycle = .weeks(1)
                    cashEditor = .init(input: input)
                }
            } label: {
                Text.shell("New cash budget")
            }
            .buttonStyle(.actionCapsule)
            .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.budget.cash.new")
            .nativeWriteControl()
        }

        private var subscriptionsSection: some View {
            Section {
                Button {
                    subscriptionStart = nil
                    subscriptionPicker = true
                } label: {
                    Text.shell("New subscription")
                }
                .buttonStyle(.actionCapsule)
                .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.subscription.new")
                .nativeWriteControl()
                if ledger.book?.planning.subscriptions.isEmpty == false {
                    NativeSubscriptionCostsLink(root: .planning)
                    NavigationLink(
                        value: ShellRoute.subscriptionReview(root: .planning, spaceID: ledger.spaceID.rawValue)
                    ) {
                        Text.shell("Review subscriptions")
                    }
                    .accessibilityIdentifier("native.subscription.review.open")
                }
                ForEach(ledger.book?.planning.subscriptions ?? [], id: \.subscription.id) { owner in
                    NavigationLink(
                        value: ShellRoute.subscription(
                            root: .planning, spaceID: ledger.spaceID.rawValue, ownerID: owner.subscription.id.rawValue)
                    ) {
                        SubscriptionOwnerLabel(owner: owner)
                    }.accessibilityIdentifier("native.subscription.row.\(owner.subscription.id.rawValue.uuidString)")
                }
            } header: {
                Text.shell("Subscriptions")
            }
        }

        /// The picker closes first; the form opens after it, with the chosen start.
        private func openChosenSubscription() {
            guard let start = subscriptionStart, let day = NativeFinancialDay.current(referenceDate) else { return }
            subscriptionStart = nil
            subscriptionEditor = .init(original: nil, spaceID: ledger.spaceID, day: day, start: start)
        }

        private var goalsSection: some View {
            Section {
                Button {
                    goalEditor = .init(input: .init(spaceID: ledger.spaceID))
                } label: {
                    Text.shell("New goal")
                }
                .buttonStyle(.actionCapsule)
                .disabled(ledger.financialRead == nil).accessibilityIdentifier("native.goal.new").nativeWriteControl()
                ForEach(ledger.book?.planning.goals ?? [], id: \.id) { goal in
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
                Text.shell("Goals")
            }
        }

    }

    private struct SubscriptionOwnerLabel: View {
        let owner: SubscriptionPlan
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            VStack(alignment: .leading) {
                if hidden { Text.shell("Subscription") } else { Text(verbatim: owner.subscription.name) }
                if owner.subscription.metadata.state == .archived {
                    Text.shell("Archived local tracking").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }

    private struct PlanningDraftRoute: Identifiable {
        let value: NativePlanningDraft
        var id: UUID { value.id }
    }
#endif
