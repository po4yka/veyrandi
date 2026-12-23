import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacSpendingFunding: View {
    let ledger: MacLedger
    let plan: NativePlan
    let read: FinancialEngineRead
    let today: FinancialDate
    let currency: Currency
    @Environment(\.locale) private var locale
    @State private var releasing = false
    @State private var amount = ""
    @State private var review: Review?
    @State private var saving = false
    @State private var failed = false
    @State private var confirmed = false

    private struct Review {
        let money: Money
        let basis: CalculationReadBasis
        let revision: Int
    }

    var body: some View {
        DisclosureGroup("Money set aside") {
            VStack(alignment: .leading, spacing: 8) {
                if let review {
                    LabeledContent(releasing ? "Free up" : "Set aside money") {
                        LumenMoneyText(money: review.money, size: .row)
                    }
                    Text("The account balances will stay the same.").font(Font.allo(.footnote))
                    if releasing { Toggle("Confirm freeing up protected money", isOn: $confirmed) }
                    HStack {
                        Button("Edit") {
                            self.review = nil; confirmed = false; failed = false
                        }
                        Spacer()
                        Button("Save") { Task { await save(review) } }
                            .disabled(!ledger.canSave || (releasing && !confirmed) || !current(review))
                    }
                    if !current(review) { Text("The book changed. Reopen the editor.") }
                } else {
                    Picker("Money set aside", selection: $releasing) {
                        Text("Set aside money").tag(false)
                        Text("Free up").tag(true)
                    }.pickerStyle(.segmented).labelsHidden()
                    HStack {
                        TextField("Amount", text: $amount)
                        Text(verbatim: currency.code)
                    }
                    Button("Review changes") { prepare() }.disabled(!ledger.canSave)
                }
                if failed { Text("Check the plan, linked payments and the money set aside.") }
            }.padding(.top, 8)
        }.disabled(saving || plan.archived)
    }

    private func current(_ item: Review) -> Bool {
        ledger.read?.basis == item.basis && ledger.life?.book.revision == item.revision
            && ledger.life?.book.plans.contains(plan) == true && !ledger.lifeFailed
    }

    private func prepare() {
        guard let life = ledger.life, life.book.plans.contains(plan) else { failed = true; return }
        do {
            let money = try LocalizedMoneyInput.parse(amount, currency: currency, locale: locale)
            try money.requirePositive()
            review = Review(money: money, basis: read.basis, revision: life.book.revision)
            confirmed = false
            failed = false
        } catch { failed = true }
    }

    private func save(_ item: Review) async {
        guard !saving, current(item), !releasing || confirmed, let session = ledger.session else { return }
        saving = true
        defer { saving = false }
        do {
            if !releasing,
                let owner = try NativePlanFundingPreparation.owner(
                    plan, read: read, deviceID: session.deviceID, at: Date())
            {
                guard await ledger.apply(in: read, prepare: { _, _ in owner }) else { failed = true; return }
            }
            guard ledger.session === session, let latest = ledger.read, ledger.life?.book.revision == item.revision,
                !ledger.lifeFailed, MacFinancialDateText.localDay(Date()) == today
            else { failed = true; return }
            let accepted = await ledger.apply(in: latest) { device, instant in
                let context = NativePlanFundingContext(
                    cutoff: today, timeZoneIdentifier: TimeZone.current.identifier, deviceID: device, at: instant)
                if releasing {
                    return try NativePlanFundingPreparation.release(
                        plan, amount: item.money, read: latest, context: context
                    ).command
                }
                return try NativePlanFundingPreparation.assign(
                    plan, amount: item.money, source: .pool, read: latest, context: context
                ).command
            }
            failed = !accepted
            if accepted { amount = ""; confirmed = false; review = nil }
        } catch { failed = true }
    }
}

struct MacPlanTransition: Identifiable {
    let id = UUID()
    let plan: NativePlan
    let status: NativePlanStatus
    let life: MacLife
    let read: FinancialEngineRead
    let day: FinancialDate
    let held: [Money]
}

struct MacPlanStatusEditor: View {
    let ledger: MacLedger
    let change: MacPlanTransition
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var hidden
    @State private var reason = ""
    @State private var release = false
    @State private var busy = false
    @State private var failed = false

    private var current: Bool {
        ledger.read?.basis == change.read.basis && ledger.life?.scope == change.life.scope
            && ledger.life?.book.revision == change.life.book.revision && !ledger.lifeFailed
            && MacFinancialDateText.localDay(Date()) == change.day
    }

    private var note: String { reason.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(verbatim: change.plan.name).fontWeight(.medium)
            TextField("Reason (optional)", text: $reason, axis: .vertical)
                .lineLimit(1...4).accessibilityIdentifier("planStatusReason")
            if note.count > 200 { Text("Enter a reason of up to 200 characters.") }
            if change.status == .cancelled {
                Text("Payments and deposits stay on record. Cancelling reverses no charge.")
                if !change.held.isEmpty {
                    HStack {
                        Toggle("Free up money set aside", isOn: $release)
                        Spacer()
                        VStack(alignment: .trailing) {
                            ForEach(change.held, id: \.currency) { held in
                                LumenMoneyText(money: held, size: .row)
                            }
                        }
                    }
                }
            } else if change.plan.status == .cancelled || change.plan.status == .completed {
                Text("Reopening creates no payment and sets aside no money.")
            }
            if !current { Text("The book changed. Reopen the editor.") }
            if failed { Text("Check the plan, linked payments and the money set aside.") }
            HStack {
                Spacer()
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Button(change.status.macAction) { Task { await save() } }
                    .disabled(!current || hidden || !ledger.canSave || note.count > 200)
                    .keyboardShortcut(.defaultAction)
            }
        }.padding().frame(width: 420).disabled(busy).interactiveDismissDisabled(busy)
    }

    private func save() async {
        guard !busy, !hidden, current, note.count <= 200, let session = ledger.session else { return }
        busy = true
        defer { busy = false }
        do {
            let instant = Date()
            let next = try NativePlanLifecycle.transition(
                change.plan, to: change.status, reason: note.isEmpty ? nil : note, at: instant)
            var funding: NativePlanFundingPrepared?
            if release, !change.held.isEmpty {
                funding = try NativePlanFundingPreparation.releaseBalances(
                    change.plan, amounts: change.held, read: change.read,
                    context: .init(
                        cutoff: change.day, timeZoneIdentifier: TimeZone.current.identifier,
                        deviceID: session.deviceID, at: instant))
            }
            failed = !(await ledger.savePlan(next, in: change.life, funding: funding))
            if !failed { dismiss() }
        } catch { failed = true }
    }
}
