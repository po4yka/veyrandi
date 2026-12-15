import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPlanRecordLink: View {
    let ledger: MacLedger
    let plan: NativePlan
    let life: MacLife
    let read: FinancialEngineRead
    let day: FinancialDate
    @State private var open = false

    var body: some View {
        Button("Link a record") { open = true }
            .disabled(plan.archived || !ledger.canSave)
            .sheet(isPresented: $open) {
                MacPlanLinkEditor(ledger: ledger, plan: plan, life: life, snapshot: read, day: day)
                    .modifier(MacSheetPrivacy())
            }
    }
}

private struct MacPlanLinkEditor: View {
    let ledger: MacLedger
    @State var plan: NativePlan
    @State var life: MacLife
    @State var snapshot: FinancialEngineRead
    @State var day: FinancialDate
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var hidden
    @State private var selected: EntityID<LedgerEvent>?
    @State private var stage: EntityID<PaymentStage>?
    @State private var role = NativePlanPaymentRole.payment
    @State private var amount = ""
    @State private var review: NativePlanRecords.Link?
    @State private var pending = false
    @State private var busy = false
    @State private var failed = false

    private var candidates: [NativeWaitCandidate] {
        NativePlanRecords.candidates(
            plan: plan, book: life.book, read: snapshot.ledger, stage: stage, role: role, today: day)
    }

    private var current: Bool {
        !ledger.lifeFailed && ledger.life?.scope == life.scope
            && ledger.life?.book.revision == life.book.revision
            && (pending || ledger.read?.basis == snapshot.basis)
            && (pending || MacFinancialDateText.localDay(Date()) == day)
    }

    var body: some View {
        VStack(alignment: .leading) {
            Text(verbatim: plan.name).font(.body.weight(.medium))
            if hidden {
                Text("Show amounts to edit this record.")
            } else if !current {
                Text("The book changed. Reopen the editor.")
            } else if let review, let link = review.plan.payments.last {
                Form {
                    LabeledContent("Amount") { MacMoneyText(money: link.amount) }
                    if let item = plan.stages.first(where: { $0.id == stage }) {
                        LabeledContent("Payment stage", value: item.name)
                    }
                    Text("The record keeps its own amount. This links part of it to the plan.")
                    if review.command != nil { Text("This payment uses money assigned to the plan.") }
                }.formStyle(.grouped)
            } else {
                fields
            }
            if failed { Text("Check the plan, linked payments and funding.") }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction).disabled(pending && current)
                Spacer()
                if let review {
                    Button("Edit") {
                        self.review = nil; failed = false
                    }.disabled(pending)
                    Button("Save") { Task { await save(review) } }
                        .keyboardShortcut(.defaultAction).disabled(!current || hidden || !ledger.canSave)
                } else {
                    Button("Review changes") { prepare() }.keyboardShortcut(.defaultAction)
                        .disabled(selected == nil || amount.isEmpty || hidden || !current || !ledger.canSave)
                }
            }
        }.padding().frame(minWidth: 470, idealWidth: 530, minHeight: 390, idealHeight: 470)
            .disabled(busy).interactiveDismissDisabled(busy || (pending && current))
    }

    @ViewBuilder private var fields: some View {
        Picker("Payment stage", selection: $stage) {
            Text("No stage").tag(EntityID<PaymentStage>?.none)
            ForEach(plan.stages) { Text(verbatim: $0.name).tag(Optional($0.id)) }
        }.onChange(of: stage) {
            role = .payment; clear()
        }
        if plan.stages.first(where: { $0.id == stage })?.refundable == true {
            Picker("Record type", selection: $role) {
                Text("Payment").tag(NativePlanPaymentRole.payment)
                Text("Returned").tag(NativePlanPaymentRole.depositReturned)
                Text("Retained").tag(NativePlanPaymentRole.depositRetained)
            }.onChange(of: role) { clear() }
        }
        let items = candidates
        Table(items, selection: $selected) {
            TableColumn("Date") { MacFinancialDateText(day: $0.day) }
            TableColumn("Payee") { Text(verbatim: $0.payee ?? "") }
            TableColumn("Amount") { MacMoneyText(money: $0.amount) }
        }.overlay {
            if items.isEmpty { Text("There is no confirmed record to link yet.") }
        }
        .onChange(of: selected) {
            if let item = items.first(where: { $0.id == selected }) {
                amount = LocalizedMoneyInput.text(item.amount, locale: locale)
            }
        }
        TextField("Amount", text: $amount)
    }

    private func clear() {
        amount = ""
        selected = nil
        failed = false
    }

    private func prepare() {
        guard current, let device = ledger.session?.deviceID,
            let candidate = candidates.first(where: { $0.id == selected }),
            let event = snapshot.ledger.events.first(where: { $0.id == selected })
        else { failed = true; return }
        do {
            let money = try LocalizedMoneyInput.parse(amount, currency: candidate.amount.currency, locale: locale)
            review = try NativePlanRecords.link(
                .init(event, amount: money, stage: stage, role: role), plan: plan, plans: life.book.plans,
                read: snapshot,
                context: .init(
                    cutoff: day, timeZoneIdentifier: TimeZone.current.identifier, deviceID: device, at: Date()))
            failed = false
        } catch { failed = true }
    }

    private func save(_ link: NativePlanRecords.Link) async {
        guard !busy, current, !hidden else { return }
        busy = true
        defer { busy = false }
        if !pending, let command = link.command {
            guard await ledger.apply(in: snapshot, prepare: { _, _ in command }) else { failed = true; return }
            pending = true
        }
        guard current else { failed = true; return }
        let saved = await ledger.savePaymentPlan(link.plan, in: life)
        if saved { dismiss() } else { failed = true }
    }
}
