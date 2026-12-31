import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacDebtPayment: View {
    let review: MacCapitalReview
    let plan: DebtPlan
    @Environment(\.locale) private var locale
    @State private var date = Date()
    @State private var account: ScopedReference<AccountUnit>?
    @State private var principal = ""
    @State private var interest = ""
    @State private var fees = ""
    @State private var captured: (input: NativeDebtRepaymentInput, instant: Date)?
    @State private var preview: NativeDebtRepaymentPrepared?
    private var currency: Currency { plan.debt.definition.principal.currency }
    private var book: LedgerBook { review.edit.source.ledger }
    private var needsConsent: Bool {
        preview?.projection.requiresOverpaymentConfirmation == true && preview?.review.confirmedOverpayment != true
    }

    var body: some View {
        MacCapitalForm(
            review: review, complete: !needsConsent, prepare: { prepare(confirmed: false) },
            fields: { fields })
    }

    @ViewBuilder private var fields: some View {
        if let preview, review.ready || needsConsent {
            MacDebtPaymentFacts(prepared: preview, book: book, account: account)
        }
        if needsConsent {
            Button("Confirm overpayment credit") { prepare(confirmed: true) }
                .disabled(review.stale || !review.ledger.canSave)
            Button("Edit") { preview = nil }
        }
        Section("Record repayment") {
            Text(verbatim: plan.debt.definition.name).font(Font.allo(.body, weight: .medium))
            Text(plan.debt.definition.direction == .owed ? LocalizedStringKey("Money I owe") : "Owed to me")
            LabeledContent("Currency", value: currency.code)
            accounts
            DatePicker("Date", selection: $date, displayedComponents: .date)
            TextField("Principal", text: $principal).accessibilityIdentifier("repaymentPrincipal")
            TextField("Interest", text: $interest)
            TextField("Fee", text: $fees)
        }.disabled(review.ready || needsConsent)
    }

    private var accounts: some View {
        let names = MacJournalNames(book)
        let active = Set(book.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        let units = book.units.filter {
            $0.currency == currency && active.contains($0.account.id) && $0.metadata.state.isActive
                && $0.id != plan.debt.definition.liabilityAccount?.id
        }
        return Picker("Account", selection: $account) {
            Text("Choose").tag(ScopedReference<AccountUnit>?.none)
            ForEach(units, id: \.id) { unit in
                Text(verbatim: (names.accounts[unit.id] ?? "") + " · " + unit.currency.code)
                    .tag(Optional(ScopedReference(spaceID: book.spaceID, id: unit.id)))
            }
        }.accessibilityIdentifier("repaymentAccount")
    }

    private func amount(_ raw: String) throws -> Money {
        try LocalizedMoneyInput.parse(raw.isEmpty ? "0" : raw, currency: currency, locale: locale)
    }

    private var issue: Text? {
        guard account != nil else { return Text("Choose an account in Account.") }
        let fields: [(String, LocalizedStringKey)] = [(principal, "Principal"), (interest, "Interest"), (fees, "Fee")]
        for (text, name) in fields where !text.isEmpty {
            let found = MacFormIssue.amount(
                text, in: Text(name), currency: currency, locale: locale, allowsZero: true)
            if let found { return found }
        }
        let amounts = fields.compactMap { LocalizedMoneyInput.money($0.0, currency: currency, locale: locale) }
        if amounts.contains(where: \.isPositive) { return nil }
        return Text("Enter an amount greater than zero in \(Text("Principal")).")
    }

    private func prepare(confirmed: Bool) {
        guard let day = MacFinancialDateText.localDay(date), !review.stale else { review.invalid = true; return }
        if let found = issue {
            review.issue = found
            review.invalid = true
            return
        }
        do {
            if !confirmed { captured = nil }
            let instant = captured?.instant ?? Date()
            var input =
                captured?.input
                ?? NativeDebtRepaymentInput(
                    source: plan, cutoff: review.edit.today,
                    timeZoneIdentifier: TimeZone.current.identifier)
            input.date = day
            input.unit = account
            captured = (input, instant)
            input.confirmedOverpayment = confirmed
            let payment = try NativeDebtRepaymentAmounts(
                principal: amount(principal), interest: amount(interest), fees: amount(fees))
            let result = try NativeDebtRepaymentPreparation.prepare(
                input, amounts: payment, read: review.edit.source, deviceID: review.session.deviceID, at: instant)
            if confirmed, preview?.projection != result.projection { throw DomainValidationError.conflict }
            preview = result
            review.invalid = false
            if !result.projection.requiresOverpaymentConfirmation || confirmed {
                review.prepare(at: instant) { _, _ in result.command }
            }
        } catch {
            review.issue = MacFormIssue.failure(error)
            review.invalid = true
        }
    }
}

struct MacDebtPaymentFacts: View {
    let prepared: NativeDebtRepaymentPrepared
    let book: LedgerBook
    let account: ScopedReference<AccountUnit>?

    var body: some View {
        Section("After payment") {
            MacDebtAmounts(position: prepared.projection.after)
            let names = MacJournalNames(book)
            ForEach(prepared.projection.balances.filter { $0.unit.id == account?.id }, id: \.unit.id) { balance in
                if case .anchored(let value) = balance.basis {
                    LabeledContent {
                        LumenMoneyText(money: value, size: .row)
                    } label: {
                        Text(verbatim: names.accounts[balance.unit.id] ?? value.currency.code)
                    }
                }
            }
        }
        Section("Repayment") {
            MacSettlementAmounts(amounts: prepared.review.settlement.settlement.amounts)
        }
    }
}

struct MacDebtDetail: View {
    let read: FinancialEngineRead
    let plan: DebtPlan
    let today: FinancialDate
    let selection: MacCapitalSelection
    let canWrite: Bool
    @State private var timeline: NativeDebtPaymentTimeline?
    @State private var unavailable = false

    var body: some View {
        let position = NativeDebtPositionRead.value(for: plan, read: read, cutoff: today)
        Section {
            Text(verbatim: plan.debt.definition.name).font(Font.allo(.body, weight: .medium))
            Text(plan.debt.definition.direction == .owed ? LocalizedStringKey("Money I owe") : "Owed to me")
            LabeledContent("Opening date") { MacFinancialDateText(day: plan.opened) }
            LabeledContent("Debt amount") { LumenMoneyText(money: plan.debt.definition.principal, size: .row) }
            if let position { MacDebtAmounts(position: position) } else { Text("Some values are unavailable.") }
            Button("Record repayment") { selection.open(.repayment(plan), in: read) }
                .disabled(!canWrite || position == nil || !plan.debt.metadata.state.isActive)
            Button("Edit debt") { selection.open(.debt(plan), in: read) }
                .disabled(!canWrite || !plan.debt.metadata.state.isActive)
            Menu("More") {
                if plan.policy.accrual == .datedTerms {
                    Button("Change rate") { selection.open(.change(plan, .rate), in: read) }
                }
                Button("Add fee") { selection.open(.change(plan, .fee), in: read) }
                Button("Waive amount") { selection.open(.change(plan, .waiver), in: read) }
            }.disabled(!canWrite || !plan.debt.metadata.state.isActive)
            if plan.debt.definition.direction == .owed {
                Button("Run a repayment scenario") { selection.open(.payoff(plan), in: read) }
                    .disabled(!canWrite || !plan.debt.metadata.state.isActive)
                    .accessibilityIdentifier("debtScenario")
            }
        }.task(id: plan) { loadTimeline() }
        if let payoff = plan.payoff { MacPayoffSchedule(payoff: payoff, book: read.ledger) }
        if let timeline {
            DisclosureGroup("Payment schedule") {
                ForEach(timeline.steps, id: \.date) { step in
                    LabeledContent {
                        LumenMoneyText(money: step.amount, size: .row)
                    } label: {
                        MacFinancialDateText(day: step.date)
                    }
                }
            }
        } else if unavailable {
            Text("Payment schedule unavailable.")
        }
        ForEach(plan.settlements.sorted { $0.date < $1.date }, id: \.settlement.id) { item in
            VStack(alignment: .leading, spacing: 12) {
                MacFinancialDateText(day: item.date).font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(
                    .isHeader)
                if !item.settlement.metadata.state.hasFinancialEffect { Text("Reversed") }
                switch item.settlement.kind {
                case .payment: Text("Repayment")
                case .waiver: Text("Waiver")
                case .writeOff: Text("Write-off")
                }
                MacSettlementAmounts(amounts: item.settlement.amounts)
                if let reason = item.reason { Text(verbatim: reason) }
                if item.settlement.metadata.state.hasFinancialEffect {
                    Button("Reverse entry") {
                        selection.open(.change(plan, .reverse(item.settlement.id)), in: read)
                    }.disabled(!canWrite || !plan.debt.metadata.state.isActive)
                } else if let reason = item.reversalReason {
                    Text(verbatim: reason)
                }
            }
        }
    }

    private func loadTimeline() {
        do {
            timeline = try NativeDebtPaymentTimeline.evaluate(plan, read: read, cutoff: today)
            unavailable = false
        } catch { timeline = nil; unavailable = true }
    }
}

struct MacDebtAmounts: View {
    let position: DebtPosition

    var body: some View {
        figure("Left to repay", position.principal)
        figure("Accrued interest", position.interest)
        figure("Debt fees", position.fees)
        figure("Overpayment credit", position.overpayment)
    }

    private func figure(_ title: LocalizedStringKey, _ quantity: ExactQuantity) -> some View {
        let amount = quantity.quantizedMoney
        return LabeledContent(title) {
            LumenMoneyText(money: amount?.money, size: .row, estimated: amount?.quantization.wasRounded == true)
        }
    }
}

struct MacSettlementAmounts: View {
    let amounts: DebtSettlementAmounts

    var body: some View {
        LabeledContent("Principal") { LumenMoneyText(money: amounts.principal, size: .row) }
        LabeledContent("Interest") { LumenMoneyText(money: amounts.interest, size: .row) }
        LabeledContent("Fee") { LumenMoneyText(money: amounts.fees, size: .row) }
        if let total = amounts.actualMoney {
            LabeledContent("Total") { LumenMoneyText(money: total, size: .row) }
        }
    }
}
