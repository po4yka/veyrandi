import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSpendingPlans: View {
    let ledger: MacLedger
    let request: MacReport.Request
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var view = NativePlanDiscovery.View.all
    @State private var filters = NativePlanDiscovery.Filters()
    @State private var search = ""
    @State private var selection: UUID?
    @State private var editing: Edit?
    @State private var paying: MacStagePayment?
    @State private var transition: MacPlanTransition?
    @State private var failed = false

    struct Edit: Identifiable {
        let id = UUID()
        let life: MacLife
        let original: NativePlan?
        let kind: PlanKind
    }

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Text("Spending plans").font(Font.allo(.body, weight: .medium))
                Spacer()
                Button("Done") { dismiss() }.keyboardShortcut(.cancelAction)
            }
            if hidden || ledger.read?.basis.spaceID != request.basis.spaceID {
                ContentUnavailableView("Book hidden", systemImage: "eye.slash")
            } else if ledger.lifeFailed {
                Button("Retry") { Task { await ledger.loadLife() } }
            } else if let life = ledger.life, let read = ledger.read, life.scope.spaceID == request.basis.spaceID {
                plans(life, read: read)
            } else {
                ProgressView()
            }
        }
        .frame(minWidth: 680, idealWidth: 900, minHeight: 440, idealHeight: 540)
        .padding().task { await ledger.loadLife() }
        .sheet(item: $transition) { change in
            MacPlanStatusEditor(ledger: ledger, change: change).modifier(MacSheetPrivacy())
        }
        .sheet(item: $paying) { item in
            MacStageEditor(ledger: ledger, request: item).modifier(MacSheetPrivacy())
        }
        .sheet(item: $editing) { edit in
            MacSpendingEditor(ledger: ledger, edit: edit, currency: request.currency) { selection = $0 }
                .modifier(MacSheetPrivacy())
        }
        .alert("Check the plan, linked payments and the money set aside.", isPresented: $failed) {
            Button("Close", role: .cancel) {}
        }
    }

    @ViewBuilder private func plans(_ life: MacLife, read: FinancialEngineRead) -> some View {
        let items = NativePlanDiscovery.plans(life.book, view: view, search: search, filters: filters, locale: locale)
        controls(life)
        MacSpendingSummary(plans: items, read: read, request: request)
        HSplitView {
            Table(items, selection: $selection) {
                TableColumn("Name", value: \.name)
                TableColumn("Status") { plan in Text(plan.status.macName) }.width(min: 70, ideal: 90)
                TableColumn("Date") { plan in
                    if let date = plan.targetDate { MacFinancialDateText(day: date) }
                }.width(min: 75, ideal: 110)
            }.alternatingRowBackgrounds(.disabled).frame(minWidth: 350).overlay {
                if items.isEmpty {
                    ContentUnavailableView {
                        Label("No plans", systemImage: "calendar")
                    } actions: {
                        if !life.book.plans.isEmpty { Button("Clear filters") { clear() } }
                    }
                }
            }
            if let plan = items.first(where: { $0.id == selection }) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(verbatim: plan.name).font(Font.allo(.body, weight: .medium))
                        if let note = plan.note { Text(verbatim: note) }
                        MacSpendingFigures(
                            plan: plan, read: read, request: request, canSave: ledger.canSave, paying: $paying
                        )
                        .id(plan)
                        if plan.kind == .purchase {
                            MacWishlist(ledger: ledger, life: life, read: read, plan: plan, day: request.today)
                        }
                        MacSpendingTerms(
                            ledger: ledger, plan: plan, life: life, currency: plan.currency ?? request.currency)
                        MacPlanRecordLink(ledger: ledger, plan: plan, life: life, read: read, day: request.today)
                        MacSpendingFunding(
                            ledger: ledger, plan: plan, read: read, today: request.today,
                            currency: plan.currency ?? request.currency
                        ).id(plan.id)
                        history(plan)
                        actions(plan, life: life, read: read)
                    }.padding()
                }.frame(minWidth: 280, idealWidth: 320)
            }
        }
        .onChange(of: items.map(\.id), initial: true) { _, ids in
            if !ids.contains(where: { $0 == selection }) { selection = ids.first }
        }
    }

    @ViewBuilder private func history(_ plan: NativePlan) -> some View {
        if !plan.history.isEmpty {
            DisclosureGroup("History") {
                ForEach(plan.history.indices.reversed(), id: \.self) { index in
                    let item = plan.history[index]
                    LabeledContent(item.status.macName) { Text(item.changedAt, format: .dateTime) }
                    if let reason = item.reason { Text(verbatim: reason) }
                }
            }
        }
    }

    private func controls(_ life: MacLife) -> some View {
        HStack {
            Picker("Plans", selection: $view) {
                Text("All").tag(NativePlanDiscovery.View.all)
                Text("Purchases").tag(NativePlanDiscovery.View.purchases)
                Text("Expenses").tag(NativePlanDiscovery.View.expenses)
            }.labelsHidden().pickerStyle(.segmented).fixedSize()
            TextField("Search plans", text: $search)
            Menu("Filters", systemImage: "line.3.horizontal.decrease") {
                Picker("Archive", selection: $filters.archive) {
                    Text("Current").tag(NativePlanDiscovery.ArchiveVisibility.current)
                    Text("Include archived").tag(NativePlanDiscovery.ArchiveVisibility.includeArchived)
                    Text("Archived").tag(NativePlanDiscovery.ArchiveVisibility.archivedOnly)
                }
                Toggle("Show cancelled", isOn: $filters.showCancelled)
                Button("Clear filters") { clear() }
            }.fixedSize()
            Menu("Create", systemImage: "plus") {
                Button("Purchase") { editing = .init(life: life, original: nil, kind: .purchase) }
                Button("Expense") { editing = .init(life: life, original: nil, kind: .other) }
            }.disabled(!ledger.canSave).fixedSize().accessibilityIdentifier("newSpendingPlan")
        }
    }

    private func clear() {
        view = .all
        search = ""
        filters = .init()
    }

    private func actions(_ plan: NativePlan, life: MacLife, read: FinancialEngineRead) -> some View {
        HStack {
            Button("Edit") { editing = .init(life: life, original: plan, kind: plan.kind) }
                .disabled(plan.archived)
            Menu("Actions") {
                if !plan.archived {
                    if plan.status != .draft { action(.draft, plan: plan, life: life, read: read) }
                    if plan.status != .active { action(.active, plan: plan, life: life, read: read) }
                    if plan.status == .active || plan.status == .draft {
                        action(.onHold, plan: plan, life: life, read: read)
                    }
                    if plan.status != .completed && plan.status != .cancelled {
                        action(.completed, plan: plan, life: life, read: read)
                        action(.cancelled, plan: plan, life: life, read: read)
                    }
                }
                Button(plan.archived ? "Restore" : "Archive") {
                    var next = plan
                    next.archived.toggle()
                    next.updatedAt = max(next.createdAt, Date())
                    save(next, in: life)
                }
            }.accessibilityIdentifier("spendingActions")
        }.disabled(!ledger.canSave)
    }

    private func action(_ status: NativePlanStatus, plan: NativePlan, life: MacLife, read: FinancialEngineRead)
        -> some View
    {
        Button(status.macAction) {
            do {
                if status == .completed {
                    let next = try NativePlanLifecycle.complete(plan, read: read, cutoff: request.today, at: Date())
                    save(next, in: life)
                } else {
                    let held = try NativePlanFundingPreparation.heldBalances(
                        plan, currency: plan.currency ?? request.currency, read: read, cutoff: request.today)
                    transition = MacPlanTransition(
                        plan: plan, status: status, life: life, read: read, day: request.today,
                        held: status == .cancelled ? held : [])
                }
            } catch { failed = true }
        }
    }

    private func save(_ plan: NativePlan, in life: MacLife) {
        var book = life.book
        guard let index = book.plans.firstIndex(where: { $0.id == plan.id }) else { return }
        book.plans[index] = plan
        Task { if !(await ledger.saveLife(book, scope: life.scope)) { failed = true } }
    }
}

private struct MacSpendingFigures: View {
    let plan: NativePlan
    let read: FinancialEngineRead
    let request: MacReport.Request
    let canSave: Bool
    @Binding var paying: MacStagePayment?
    private struct Calculation: Hashable {
        let plan: NativePlan
        let request: MacReport.Request
    }
    @State private var figures: NativePlanFigures?
    @State private var failed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let figures {
                LabeledContent("Estimated cost") {
                    LumenMoneyText(money: figures.cost.cash, size: .row)
                        .accessibilityIdentifier("spendingEstimate")
                }
                row("Paid", figures.paid)
                row("Still to pay", figures.stillToPay)
                if !plan.archived, plan.status == .active || plan.status == .draft,
                    let unpaid = NativePlanRecords.firstUnpaidStage(plan, paidByStage: figures.paidByStage)
                {
                    Button("Pay next stage…") { paying = .init(plan: plan, unpaid: unpaid) }
                        .disabled(
                            !canSave
                                || !MacWindowEntries.activeUnits(in: read.ledger).contains {
                                    $0.currency == unpaid.left.currency
                                }
                        ).accessibilityIdentifier("payNextStage")
                }
                row("Money set aside", figures.assigned)
                row("Shortage", figures.shortage)
                ForEach(figures.inactivePayments) { MacInactivePayment(link: $0) }
                if !figures.cost.complete { Text("Some costs are missing.") }
            } else if failed {
                Text("Check the plan, linked payments and the money set aside.")
            } else {
                ProgressView()
            }
        }.task(id: Calculation(plan: plan, request: request)) {
            figures = nil
            failed = false
            do {
                let result = try await Self.calculate(plan, read, request)
                if !Task.isCancelled { figures = result }
            } catch { if !Task.isCancelled { failed = true } }
        }
    }

    @concurrent private static func calculate(
        _ plan: NativePlan, _ read: FinancialEngineRead, _ request: MacReport.Request
    ) async throws -> NativePlanFigures {
        try NativePlanAnalysis.evaluate(
            plan, read: read, cutoff: request.today, rates: request.preferences.activeRates,
            reporting: plan.currency ?? request.currency)
    }

    private func row(_ title: LocalizedStringKey, _ amount: Money?) -> some View {
        LabeledContent(title) { LumenMoneyText(money: amount, size: .row) }
    }
}

extension NativePlanStatus {
    var macName: LocalizedStringKey {
        switch self {
        case .draft: "Draft"
        case .active: "Active"
        case .onHold: "On hold"
        case .completed: "Completed"
        case .cancelled: "Cancelled"
        }
    }

    var macAction: LocalizedStringKey {
        switch self {
        case .draft: "Move to drafts"
        case .active: "Activate"
        case .onHold: "Put on hold"
        case .completed: "Complete"
        case .cancelled: "Cancel plan"
        }
    }
}
