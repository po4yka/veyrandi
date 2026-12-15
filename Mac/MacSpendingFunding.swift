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
        DisclosureGroup("Funding") {
            VStack(alignment: .leading, spacing: 8) {
                if let review {
                    LabeledContent(releasing ? "Release" : "Reserve cash") {
                        LumenMoneyText(money: review.money, size: .row)
                    }
                    Text("The account balances will stay the same.").font(.footnote)
                    if releasing { Toggle("Confirm release of protected money", isOn: $confirmed) }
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
                    Picker("Funding", selection: $releasing) {
                        Text("Reserve cash").tag(false)
                        Text("Release").tag(true)
                    }.pickerStyle(.segmented).labelsHidden()
                    HStack {
                        TextField("Amount", text: $amount)
                        Text(verbatim: currency.code)
                    }
                    Button("Review changes") { prepare() }.disabled(!ledger.canSave)
                }
                if failed { Text("Check the plan, linked payments and funding.") }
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
