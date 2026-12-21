import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacPaymentDetail: View {
    let ledger: MacLedger
    let read: FinancialEngineRead
    let occurrence: NativeOccurrence
    let close: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @State private var action: Action?
    @State private var date = Date()
    @State private var amount = ""
    @State private var record: EntityID<LedgerEvent>?
    @State private var review: NativeOccurrencePrepared?
    @State private var issue: Text?

    private enum Action: String {
        case approve = "Record payment", record = "Record amount", change = "Change this payment"
        case link = "Link a record", unlink = "Unlink record", skip = "Skip payment", postpone = "Postpone"
    }

    private func title(_ choice: Action) -> LocalizedStringKey {
        if occurrence.isIncome {
            switch choice {
            case .approve: return "Record income"
            case .change: return "Change this income"
            case .skip: return "Skip this income"
            default: break
            }
        }
        return LocalizedStringKey(choice.rawValue)
    }

    private var candidates: [NativeOccurrenceLinkCandidate] {
        NativeOccurrenceAgenda.linkCandidatesIfAvailable(for: occurrence, in: read.ledger)
    }

    var body: some View {
        LabeledContent("Status") { Text(occurrence.macLabel) }
        if occurrence.isOpen {
            LabeledContent("Remaining") {
                LumenMoneyText(
                    money: occurrence.remaining, size: .row, signed: occurrence.isIncome,
                    estimated: occurrence.isEstimate
                )
                .accessibilityIdentifier("paymentRemaining")
            }
        }
        if !hidden {
            if let action {
                editor(action)
            } else {
                if occurrence.isOpen { choices.disabled(!ledger.canSave) }
                ForEach(occurrence.payments, id: \.event) { payment in
                    VStack(alignment: .leading, spacing: 12) {
                        Text(occurrence.isIncome ? LocalizedStringKey("Received") : "Paid")
                            .font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
                        MacFinancialDateText(day: payment.date)
                        LumenMoneyText(money: payment.amount, size: .row, signed: occurrence.isIncome)
                        if payment.coverage != nil {
                            Button("Unlink record") {
                                begin(.unlink)
                                record = payment.event
                                amount = LocalizedMoneyInput.text(payment.amount, locale: locale)
                            }.disabled(!ledger.canSave)
                        }
                    }
                }
            }
        }
    }

    private var choices: some View {
        Section {
            Button(title(.approve)) { begin(.approve) }
                .disabled(!occurrence.isDue || occurrence.isEstimate || !occurrence.payments.isEmpty)
            Button("Record amount") { begin(.record) }
            if !candidates.isEmpty { Button("Link a record") { begin(.link) } }
            if occurrence.payments.isEmpty {
                Button(title(.change)) { begin(.change) }
                Button("Postpone") { begin(.postpone) }
                Button(title(.skip)) { begin(.skip) }
            }
        }
    }

    private func begin(_ choice: Action) {
        date = occurrence.dueDate.macDate ?? Date()
        if choice == .record { date = Date() }
        if choice == .postpone { date = occurrence.dueDate.addingDaysIfInRange(1)?.macDate ?? date }
        amount = LocalizedMoneyInput.text(occurrence.unlinked, locale: locale)
        record = nil
        issue = nil
        action = choice
    }

    @ViewBuilder private func editor(_ choice: Action) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title(choice)).font(Font.allo(.body, weight: .medium)).accessibilityAddTraits(.isHeader)
            Group {
                if choice == .link { records }
                if choice == .unlink || choice == .link { Text("The original record stays in the book.") }
                if choice == .record || choice == .change || choice == .link {
                    TextField("Amount", text: $amount).accessibilityIdentifier("paymentAmount")
                }
                if choice == .record || choice == .change || choice == .postpone {
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                }
                if choice == .unlink, let payment = occurrence.payments.first(where: { $0.event == record }) {
                    MacFinancialDateText(day: payment.date)
                    LumenMoneyText(money: payment.amount, size: .row, signed: occurrence.isIncome)
                }
            }.disabled(review != nil)
            if let review {
                MacPlanConfirmation(
                    ledger: ledger, read: read, command: review.command, back: { self.review = nil }, finish: close)
            } else {
                if let issue { issue }
                HStack {
                    Button("Cancel") { action = nil }
                    Button("Review changes") { prepare(choice) }
                        .disabled(!ledger.canSave || (choice == .link && record == nil))
                }
            }
        }
    }

    private var records: some View {
        Picker("Record", selection: $record) {
            Text("Choose a record").tag(EntityID<LedgerEvent>?.none)
            ForEach(candidates) { candidate in
                HStack {
                    MacFinancialDateText(day: candidate.event.dates.financialDate)
                    Text(verbatim: candidate.event.content.annotations.note ?? "")
                    LumenMoneyText(money: candidate.free, size: .row)
                }.tag(Optional(candidate.id))
            }
        }.onChange(of: record) {
            if let choice = candidates.first(where: { $0.id == record }) {
                let value = choice.free.amount < occurrence.unlinked.amount ? choice.free : occurrence.unlinked
                amount = LocalizedMoneyInput.text(value, locale: locale)
            }
        }
    }

    private func linkedPayment() throws -> NativeOccurrencePayment {
        guard let payment = occurrence.payments.first(where: { $0.event == record }) else {
            throw DomainValidationError.conflict
        }
        return payment
    }

    private func prepare(_ choice: Action) {
        guard let session = ledger.session, session.financialRead?.basis == read.basis else {
            issue = Text("The book changed. Reopen the editor."); return
        }
        guard let day = MacFinancialDateText.localDay(date) else { issue = Text("Choose a date in Date."); return }
        if let found = fieldIssue(choice, day: day) { issue = found; return }
        let stamp = NativeOccurrenceStamp(operationID: UUID(), deviceID: session.deviceID, instant: Date())
        do {
            let money = try LocalizedMoneyInput.parse(amount, currency: occurrence.amount.currency, locale: locale)
            review = try prepared(choice, money: money, day: day, stamp: stamp)
            issue = nil
        } catch { issue = MacFormIssue.failure(error) }
    }

    private func fieldIssue(_ choice: Action, day: FinancialDate) -> Text? {
        if choice == .record || choice == .change || choice == .link {
            let currency = occurrence.amount.currency
            if let found = MacFormIssue.amount(amount, in: Text("Amount"), currency: currency, locale: locale) {
                return found
            }
            if choice != .change, let money = LocalizedMoneyInput.money(amount, currency: currency, locale: locale),
                money.amount > occurrence.unlinked.amount
            {
                return Text("Enter an amount that is not more than the unpaid part in Amount.")
            }
        }
        if choice == .change, day < occurrence.slot {
            return Text("Choose the planned date or a later one in Date.")
        }
        if choice == .postpone, day <= occurrence.dueDate {
            return Text("Choose a date after the due date in Date.")
        }
        return nil
    }

    private func prepared(
        _ choice: Action, money: Money, day: FinancialDate, stamp: NativeOccurrenceStamp
    ) throws -> NativeOccurrencePrepared {
        switch choice {
        case .approve: return try NativeOccurrenceCommands.approve(occurrence, read: read, stamp: stamp)
        case .skip: return try NativeOccurrenceCommands.skip(occurrence, read: read, stamp: stamp)
        case .postpone: return try NativeOccurrenceCommands.postpone(occurrence, to: day, read: read, stamp: stamp)
        case .change:
            return try NativeOccurrenceCommands.change(
                occurrence, amount: money, dueDate: day, read: read, stamp: stamp)
        case .record:
            return try NativeOccurrenceCommands.record(occurrence, amount: money, on: day, read: read, stamp: stamp)
        case .link:
            guard let record else { throw DomainValidationError.conflict }
            return try NativeOccurrenceCommands.link(
                occurrence, record: record, amount: money, read: read, stamp: stamp)
        case .unlink:
            return try NativeOccurrenceCommands.unlink(linkedPayment(), of: occurrence, read: read, stamp: stamp)
        }
    }
}

extension NativeOccurrence {
    var macLabel: LocalizedStringKey {
        switch status {
        case .planned: "Planned"
        case .remaining: isIncome ? "Partly received" : "Partly paid"
        case .paid, .approved: isIncome ? "Received" : "Paid"
        case .skipped: "Skipped"
        case .postponed: "Postponed"
        case .overdue: "Overdue"
        }
    }
}
