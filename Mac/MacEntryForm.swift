import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacEntryForm: View {
    let ledger: MacLedger
    @Binding var input: MacEntryInput
    let first: Bool
    let finish: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @FocusState private var focus: Bool

    private var name: String { input.account.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var money: Money? {
        guard let currency = Currency(isoCode: input.code) else { return nil }
        return LocalizedMoneyInput.money(input.openingText, currency: currency, locale: locale)
    }

    var body: some View {
        Form {
            if first {
                Text("Veyrandi keeps your money records on this Mac. Start with the account you use most.")
                    .foregroundStyle(.secondary).accessibilityIdentifier("setupIntro")
            }
            Section {
                TextField("Account name", text: $input.account, prompt: Text("Main card"))
                    .textFieldStyle(.roundedBorder)
                    .focused($focus).accessibilityIdentifier("accountName")
                Picker("Account type", selection: $input.type) {
                    ForEach(AccountType.allCases, id: \.self) { type in
                        Text(Self.label(type)).tag(type)
                    }
                }
                DatePicker("Opening date", selection: $input.date, displayedComponents: .date)
                Picker("Currency", selection: $input.code) {
                    ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
                }.accessibilityIdentifier("accountCurrency")
                balance
            } header: {
                Text(first ? LocalizedStringKey("Set up your account") : "New account").font(
                    Font.allo(.body, weight: .medium))
            }
            if !first {
                Button("Cancel") { finish() }.keyboardShortcut(.cancelAction)
            }
            if input.failed { Text("Could not save. Check the book and try again.") }
            Button("Create account") {
                guard let money else { return }
                Task { await save(money) }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .accessibilityIdentifier("saveEntry")
            .disabled(hidden || !ledger.canSave || money == nil || name.isEmpty)
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .disabled(ledger.busy)
        .onAppear { focus = true }
    }

    private var zero: String { 0.formatted(.number.locale(locale)) }

    @ViewBuilder private var balance: some View {
        if hidden {
            Text("Show amounts to edit this record.")
        } else {
            TextField("Opening balance", text: $input.amount, prompt: Text(verbatim: zero))
                .textFieldStyle(.roundedBorder).accessibilityIdentifier("amount")
            if money == nil {
                Text("Enter a valid opening balance.").foregroundStyle(.secondary)
            }
        }
    }

    static func label(_ type: AccountType) -> LocalizedStringKey {
        switch type {
        case .bank: "Bank"
        case .cash: "Cash"
        case .savings: "Savings"
        case .deposit: "Deposit"
        case .credit: "Credit"
        case .investment: "Investment"
        }
    }

    private func save(_ money: Money) async {
        guard let day = MacFinancialDateText.localDay(input.date) else { input.failed = true; return }
        let terms = NativeAccountTerms(name: name, type: input.type, opening: money, date: day)
        input.failed = false
        let submittedID = input.id
        do {
            _ = try await ledger.saveEntry {
                try await $0.saveAccount(in: $1, terms: terms, first: first)
            }
            if input.release(submittedID: submittedID) { finish() }
        } catch {
            if input.id == submittedID { input.failed = true }
        }
    }
}
