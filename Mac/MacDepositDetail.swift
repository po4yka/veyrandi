import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacDepositDetail: View {
    let event: LedgerEvent
    let deposit: LedgerEvent
    let read: FinancialEngineRead
    let ledger: MacLedger
    @State private var request: MacDepositRequest?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Refundable deposit").font(Font.allo(.body, weight: .medium))
            if let state = NativeDeposit.stateIfAvailable(of: deposit, in: read.ledger) {
                LabeledContent("Paid") { MacMoneyText(money: state.paid) }
                LabeledContent("Returned") { MacMoneyText(money: state.returned) }
                LabeledContent("Retained") { MacMoneyText(money: state.retained) }
                LabeledContent("Not yet returned") {
                    MacMoneyText(money: state.outstanding).accessibilityIdentifier("depositExposure")
                }
                if state.outstanding.isPositive {
                    Button("Return deposit") { open(.returned, state.outstanding, replacing: nil) }
                        .accessibilityIdentifier("returnDeposit")
                    Button("Retain deposit") { open(.retained, state.outstanding, replacing: nil) }
                }
                if event.id != deposit.id,
                    let part = event.components.first(where: {
                        $0.purpose == .depositReturn || $0.purpose == .retainedDeposit
                    })
                {
                    Button(part.purpose == .depositReturn ? "Edit deposit return" : "Edit retained deposit") {
                        open(part.purpose == .depositReturn ? .returned : .retained, part.amount, replacing: event)
                    }
                }
            } else {
                Text("The original deposit is unavailable.")
            }
        }
        .disabled(!ledger.canSave)
        .sheet(item: $request) { item in
            MacDepositEditor(ledger: ledger, request: item).modifier(MacSheetPrivacy())
        }
    }

    private func open(_ kind: NativeDepositSettlementKind, _ amount: Money, replacing: LedgerEvent?) {
        request = .init(deposit: deposit, kind: kind, amount: amount, replacing: replacing, read: read)
    }
}

private struct MacDepositRequest: Identifiable {
    let id = UUID()
    let deposit: LedgerEvent
    let kind: NativeDepositSettlementKind
    let amount: Money
    let replacing: LedgerEvent?
    let read: FinancialEngineRead
}

private struct MacDepositEditor: View {
    let ledger: MacLedger
    let request: MacDepositRequest
    @Environment(\.locale) private var locale
    @Environment(\.dismiss) private var dismiss
    @Environment(\.amountsHidden) private var hidden
    @State private var amount = ""
    @State private var date = Date()
    @State private var review: LedgerCommand?
    @State private var failed = false
    @State private var saving = false
    private var stale: Bool { ledger.read?.basis != request.read.basis }
    private var returned: Bool { request.kind == .returned }

    var body: some View {
        VStack {
            if hidden {
                Text("Show amounts to edit this record.")
            } else {
                Form {
                    Section(returned ? LocalizedStringKey("Return deposit") : "Retain deposit") {
                        TextField("Amount", text: $amount).accessibilityIdentifier("depositAmount")
                        LabeledContent("Currency", value: request.amount.currency.code)
                        DatePicker("Date", selection: $date, displayedComponents: .date)
                    }.disabled(review != nil)
                    if returned {
                        Text("This return reduces the amount not yet returned and is not income.")
                    } else {
                        Text("No money moves. The retained deposit becomes a cost.")
                    }
                    if stale { Text("The book changed. Reopen the editor.") }
                    if failed {
                        if review == nil {
                            Text("Use an amount up to the outstanding deposit and a date on or after it.")
                        } else {
                            Text("Could not save. Check the book and try again.")
                        }
                    }
                }.formStyle(.grouped)
            }
            HStack {
                Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                if let review {
                    Button("Edit") {
                        self.review = nil; failed = false
                    }
                    Button("Save") { Task { await save(review) } }
                        .keyboardShortcut(.defaultAction).disabled(hidden || stale || !ledger.canSave)
                } else {
                    Button("Review changes") { prepare() }
                        .keyboardShortcut(.defaultAction).disabled(hidden || stale || !ledger.canSave || amount.isEmpty)
                }
            }.padding()
        }
        .frame(width: 420, height: 340)
        .disabled(saving).interactiveDismissDisabled(saving)
        .onAppear {
            amount = LocalizedMoneyInput.text(request.amount, locale: locale)
            let start = request.deposit.dates.financialDate.macDate ?? date
            date = request.replacing?.dates.financialDate.macDate ?? max(start, date)
        }
    }

    private func prepare() {
        guard let day = MacFinancialDateText.localDay(date), let session = ledger.session else { failed = true; return }
        do {
            let value = try LocalizedMoneyInput.parse(amount, currency: request.amount.currency, locale: locale)
            review = try NativeDeposit.prepare(
                request.kind, of: request.deposit, amount: value, on: day, book: request.read.ledger,
                stamp: (session.deviceID, Date()), operationID: request.id, replacing: request.replacing)
            failed = false
        } catch { failed = true }
    }

    private func save(_ command: LedgerCommand) async {
        guard !saving, !stale, !hidden else { return }
        saving = true
        failed = !(await ledger.apply(in: request.read) { _, _ in command })
        saving = false
        if !failed { dismiss() }
    }
}
