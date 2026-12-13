import SwiftUI
import VeyrandiApplication
import VeyrandiCore

struct MacEntryForm: View {
    let ledger: MacLedger
    let unit: AccountUnit?
    private var currency: Currency? { unit?.currency }
    @Binding var input: MacEntryInput
    var sourceAvailable = true
    let finish: (Bool) -> Void
    @Environment(\.locale) private var locale
    @State private var discard = false
    @FocusState private var focus: Field?

    private enum Field { case account, amount, note }

    private var setup: Bool { currency == nil }
    private var name: String { input.account.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var money: Money? {
        guard let selected = currency ?? (Currency(isoCode: input.code)),
            let value = NativeLocalizedDecimalInput.value(
                input.amount, maximumFractionDigits: selected.minorUnits, localeIdentifier: locale.identifier)
        else { return nil }
        let parsed = Money(value, currency: selected)
        return setup || parsed.isPositive ? parsed : nil
    }

    var body: some View {
        Form {
            Section {
                if setup {
                    TextField("Account name", text: $input.account)
                        .focused($focus, equals: .account).accessibilityIdentifier("accountName")
                    Picker("Currency", selection: $input.code) {
                        ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
                    }
                }
                TextField(
                    setup ? String(localized: "Opening balance") : String(localized: "Amount"), text: $input.amount
                )
                .focused($focus, equals: .amount).accessibilityIdentifier("amount")
                if !input.amount.isEmpty && money == nil {
                    Text(
                        setup
                            ? LocalizedStringKey("Enter a valid opening balance.")
                            : "Enter a positive amount with valid currency precision."
                    )
                    .foregroundStyle(.secondary)
                }
                if !setup {
                    LabeledContent("Currency", value: currency?.code ?? "")
                    TextField("Note", text: $input.note)
                        .focused($focus, equals: .note).accessibilityIdentifier("expenseNote")
                }
            } header: {
                Text(setup ? LocalizedStringKey("Set up your account") : "New expense").font(.title2.bold())
            }
            if input.failed {
                Text("Could not save. Check the book and try again.").foregroundStyle(.primary)
            }
            actions
        }
        .formStyle(.grouped)
        .disabled(ledger.busy)
        .onAppear { focus = setup ? .account : .amount }
    }

    private var actions: some View {
        HStack {
            Spacer()
            if !setup {
                Button("Cancel") {
                    if input.hasExpenseDraft { discard = true } else { finish(false) }
                }
                .keyboardShortcut(.cancelAction)
                .confirmationDialog("Discard this expense?", isPresented: $discard) {
                    Button("Discard", role: .destructive) { finish(false) }
                    Button("Keep editing", role: .cancel) {}
                }
            }
            Button(setup ? LocalizedStringKey("Create account") : "Save expense") {
                guard sourceAvailable, let money else { return }
                Task { await save(money) }
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .accessibilityIdentifier("saveEntry")
            .disabled(!sourceAvailable || money == nil || (setup && name.isEmpty))
        }
    }

    private func save(_ money: Money) async {
        input.failed = false
        let submittedID = input.id
        do {
            let disposition: MacEntryInput.Submission
            if setup {
                disposition = try await ledger.saveEntry {
                    try await $0.saveAccount(in: $1, name: name, opening: money)
                }
            } else if let unit {
                disposition = try await ledger.saveEntry { session, read in
                    try await session.saveExpense(
                        in: read, amount: money, note: input.note.trimmingCharacters(in: .whitespacesAndNewlines),
                        source: .init(spaceID: unit.metadata.spaceID, id: unit.id))
                }
            } else {
                return
            }
            if input.release(submittedID: submittedID) { finish(disposition == .saved) }
        } catch {
            if input.id == submittedID { input.failed = true }
        }
    }
}
