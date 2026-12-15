import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacEntryForm: View {
    let ledger: MacLedger
    @Binding var input: MacEntryInput
    let finish: () -> Void
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @FocusState private var focus: Bool

    private var name: String { input.account.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var money: Money? {
        guard let currency = Currency(isoCode: input.code) else { return nil }
        return LocalizedMoneyInput.money(input.amount, currency: currency, locale: locale)
    }

    var body: some View {
        Form {
            Section {
                TextField("Account name", text: $input.account)
                    .focused($focus).accessibilityIdentifier("accountName")
                Picker("Currency", selection: $input.code) {
                    ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
                }
                if hidden {
                    Text("Show amounts to edit this record.")
                } else {
                    TextField("Opening balance", text: $input.amount).accessibilityIdentifier("amount")
                    if !input.amount.isEmpty && money == nil {
                        Text("Enter a valid opening balance.").foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Set up your account").font(.title2.bold())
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

    private func save(_ money: Money) async {
        input.failed = false
        let submittedID = input.id
        do {
            _ = try await ledger.saveEntry {
                try await $0.saveAccount(in: $1, name: name, opening: money)
            }
            if input.release(submittedID: submittedID) { finish() }
        } catch {
            if input.id == submittedID { input.failed = true }
        }
    }
}
