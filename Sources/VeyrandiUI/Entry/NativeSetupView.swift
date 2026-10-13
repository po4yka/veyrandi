#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Short first-run setup. There is no default currency and no optimistic account creation.
    struct NativeSetupView: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.nativePalette) private var palette
        @State private var currency: Currency?
        @State private var accountStep = false
        @State private var name = ""
        @State private var opening = ""
        @State private var date = Date()
        @State private var accountType = AccountType.bank
        @State private var identity = NativeAccountSetup()
        @State private var pending: LedgerCommand?
        @State private var saveInstant: Date?
        @State private var pendingGeneration: Revision?

        var body: some View {
            NavigationStack {
                if accountStep { accountForm } else { currencies }
            }
            .onChange(of: currency) { pending = nil }
        }

        private var currencies: some View {
            List {
                Section { Text.shell("Choose the currency for your first account.") }
                Section {
                    currencyRows(["EUR", "GEL", "RUB", "USD"])
                } header: {
                    Text.shell("Common currencies")
                }
                Section {
                    currencyRows(Currency.supportedCodes)
                } header: {
                    Text.shell("A to Z")
                }
            }
            .accessibilityIdentifier("native.setup.currency")
            .navigationTitle(Text.shell("Currency"))
            .safeAreaInset(edge: .bottom) {
                primary("Continue", identifier: "native.setup.continue", enabled: currency != nil) {
                    accountStep = true
                }
            }
        }

        private func currencyRows(_ codes: [String]) -> some View {
            ForEach(codes, id: \.self) { code in
                Button {
                    currency = try? Currency(code: code)
                } label: {
                    HStack {
                        Text(verbatim: code)
                        Text(verbatim: locale.localizedString(forCurrencyCode: code) ?? code).foregroundStyle(
                            .secondary)
                        Spacer()
                        if currency?.code == code { Image(systemName: "checkmark") }
                    }
                }
                .accessibilityLabel(Text(verbatim: code))
                .accessibilityAddTraits(currency?.code == code ? .isSelected : [])
            }
        }

        private var parsedOpening: Money? {
            guard let currency else { return nil }
            return try? LocalizedMoneyInput.parse(opening, currency: currency, locale: locale)
        }

        private var accountForm: some View {
            Form {
                Section {
                    TextField(text: $name) { Text.shell("Account name") }
                        .accessibilityIdentifier("native.setup.account")
                    Picker(selection: $accountType) {
                        ForEach(AccountType.allCases, id: \.self) { type in
                            Text.shell(LocalizedStringKey(type.rawValue.capitalized)).tag(type)
                        }
                    } label: {
                        Text.shell("Account type")
                    }
                    LabeledContent {
                        Text(verbatim: currency?.code ?? "")
                    } label: {
                        Text.shell("Currency")
                    }
                    TextField(text: $opening) { Text.shell("Opening balance") }
                        .keyboardType(.numbersAndPunctuation)
                        .accessibilityIdentifier("native.setup.opening")
                    DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Balance date") }
                    Text.shell("The opening balance belongs to the start of this day.")
                        .font(.footnote).foregroundStyle(.secondary)
                } header: {
                    Text.shell("Personal")
                }
                failureRecovery
            }
            .navigationTitle(Text.shell("First account"))
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        accountStep = false
                    } label: {
                        Text.shell("Back")
                    }
                    .disabled(ledger.isSaving || ledger.failure == .unknownOutcome)
                }
            }
            .onChange(of: name) { pending = nil }
            .onChange(of: opening) { pending = nil }
            .onChange(of: date) { pending = nil }
            .onChange(of: accountType) { pending = nil }
            .safeAreaInset(edge: .bottom) {
                primary("Create account", identifier: "native.setup.save", enabled: canSave) {
                    Task { await save() }
                }
            }
        }

        @ViewBuilder private var failureRecovery: some View {
            if let failure = ledger.failure {
                Section {
                    switch failure {
                    case .unknownOutcome:
                        Text.shell("The save outcome is unknown. Check the original operation.")
                    case .conflict:
                        Text.shell("The saved data changed. Review the current account before retrying.")
                    case .open, .save:
                        Text.shell("Setup was not saved. Your entries remain available.")
                    }
                    Button {
                        Task { await ledger.load() }
                    } label: {
                        Text.shell("Check original operation")
                    }
                    .accessibilityIdentifier("native.setup.lookup")
                }
            }
        }

        private var canSave: Bool {
            !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedOpening != nil
                && !ledger.isSaving && ledger.failure != .unknownOutcome
        }

        private func primary(
            _ key: LocalizedStringKey, identifier: String, enabled: Bool, action: @escaping () -> Void
        ) -> some View {
            Button(action: action) {
                Text.shell(key).font(.headline.weight(.bold))
                    .foregroundStyle(ShellTint.ink(for: palette))
                    .frame(maxWidth: .infinity).padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent).disabled(!enabled)
            .accessibilityIdentifier(identifier)
            .padding().background(.background)
        }

        private func save() async {
            guard canSave, let opening = parsedOpening else { return }
            if pending == nil {
                guard let generation = ledger.book?.generation else { return }
                let instant = Date()
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = .current
                let parts = calendar.dateComponents([.year, .month, .day], from: date)
                guard let year = parts.year, let month = parts.month, let day = parts.day,
                    let financialDate = try? FinancialDate(year: year, month: month, day: day)
                else { return }
                pending = try? identity.command(
                    .init(name: name, type: accountType, opening: opening, date: financialDate),
                    spaceID: ledger.spaceID, deviceID: ledger.deviceID, instant: instant)
                saveInstant = instant
                pendingGeneration = generation
            }
            guard let pending, let saveInstant, let pendingGeneration else { return }
            _ = await ledger.commit(pending, expectedGeneration: pendingGeneration, at: saveInstant)
        }
    }
#endif
