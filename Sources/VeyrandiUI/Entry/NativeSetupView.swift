#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Short first-run setup. There is no default currency and no optimistic account creation.
    struct NativeSetupView: View {
        enum Purpose { case firstAccount, additionalAccount }
        let purpose: Purpose
        let onAccepted: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.dismiss) private var dismiss
        @Environment(\.nativePalette) private var palette
        @Environment(\.nativeCurrencySession) private var currencySettings
        @State private var savingCurrency = false
        @State private var currencyFailed = false
        @State private var currency: Currency?
        @State private var accountStep = false
        @State private var name = ""
        @State private var opening = ""
        @State private var date = Date()
        @State private var accountType = AccountType.bank
        @State private var identity = NativeAccountSetup()
        @State private var pending: LedgerCommand?
        @State private var saveInstant: Date?
        @State private var pendingBasis: CalculationReadBasis?
        /// The last command that was sent and not accepted. A changed or refused attempt cannot use its identity.
        @State private var lastAttempt: (command: LedgerCommand, basis: CalculationReadBasis)?

        init(purpose: Purpose, onAccepted: @escaping () -> Void) {
            self.purpose = purpose
            self.onAccepted = onAccepted
        }

        var body: some View {
            NavigationStack {
                Group {
                    if accountStep {
                        accountForm
                    } else {
                        currencies
                    }
                }
                .toolbar {
                    if purpose == .additionalAccount {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(role: .close) { dismiss() }
                                .disabled(ledger.isSaving || ledger.failure == .unknownOutcome)
                                .accessibilityIdentifier("native.accounts.cancel")
                        }
                    }
                }
            }
            .onChange(of: currency) { pending = nil }
            .interactiveDismissDisabled(ledger.isSaving || ledger.failure == .unknownOutcome)
        }

        private var currencies: some View {
            List {
                if currencyFailed {
                    Text.shell("The reporting currency could not be saved. Your choice is kept. Try again.")
                }
                Section {
                    Text.shell(
                        purpose == .firstAccount
                            ? "Choose the currency for your first account and reports."
                            : "Choose the currency for this account.",
                    )
                }
                Section {
                    currencyRows(["EUR", "GEL", "RUB", "USD"])
                } header: {
                    Text.shell("Common currencies")
                }
                if purpose == .firstAccount {
                    // A reinstall restores its backup without a throwaway first account. The row follows the common
                    // currencies, so they stay on the first screen at the largest text size.
                    Section {
                        NativeDataRestoreLink()
                    }
                }
                Section {
                    currencyRows(Currency.supportedCodes)
                } header: {
                    Text.shell("A to Z")
                }
            }
            .disabled(savingCurrency)
            .accessibilityIdentifier("native.setup.currency")
            .navigationTitle(Text.shell("Currency"))
            .safeAreaInset(edge: .bottom) {
                primary(
                    "Continue", identifier: "native.setup.continue", enabled: currency != nil && !savingCurrency,
                    reason: currency == nil ? "Choose a currency." : nil
                ) {
                    Task { await acceptCurrency() }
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
                            .secondary,
                        )
                        Spacer()
                        if currency?.code == code {
                            Image(systemName: "checkmark")
                        }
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
                    DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Balance date") }
                    TextField(text: $opening) { balanceLabel }
                        .keyboardType(.numbersAndPunctuation)
                        .accessibilityIdentifier("native.setup.opening")
                } header: {
                    Text.shell("Personal")
                }
                .disabled(ledger.isSaving || ledger.failure == .unknownOutcome)
                if purpose == .firstAccount {
                    NativeSetupImportSection()
                }
                failureRecovery
            }
            .navigationTitle(Text.shell(purpose == .firstAccount ? "First account" : "New account"))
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
            // A setup that closes with a refused attempt leaves no kept review of that attempt.
            .onDisappear {
                guard let last = lastAttempt, ledger.failure != .unknownOutcome else { return }
                Task { await ledger.releaseUnsaved(last.command, expectedBasis: last.basis) }
            }
            .onChange(of: name) { pending = nil }
            .onChange(of: opening) { pending = nil }
            .onChange(of: date) { pending = nil }
            .onChange(of: accountType) { pending = nil }
            .safeAreaInset(edge: .bottom) {
                primary(
                    "Create account", identifier: "native.setup.save", enabled: canSave, reason: saveBlockedReason
                ) {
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
                    .buttonStyle(.actionCapsule)
                    .accessibilityIdentifier("native.setup.lookup")
                }
            }
        }

        private var canSave: Bool {
            !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty && parsedOpening != nil
                && !ledger.isSaving && ledger.failure != .unknownOutcome
        }
    }

    extension NativeSetupView {
        /// The docked button of a step. While it is off, the line above it says why (DESIGN.md section 12).
        private func primary(
            _ key: LocalizedStringKey, identifier: String, enabled: Bool, reason: LocalizedStringKey? = nil,
            action: @escaping () -> Void,
        ) -> some View {
            VStack(spacing: 8) {
                if !enabled, let reason {
                    Text.shell(reason).font(.footnote).foregroundStyle(.secondary)
                        .accessibilityIdentifier("\(identifier).reason")
                }
                Button(action: action) {
                    Text.shell(key).font(.headline.weight(.bold))
                        .foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent).disabled(!enabled)
                .accessibilityIdentifier(identifier)
            }
            .padding().background(.background)
        }

        /// "Balance on 24 Sep 2026, EUR": the label names the day that the balance belongs to.
        private var balanceLabel: Text {
            Text.shell(
                "Balance on \(date, format: .dateTime.day().month(.abbreviated).year()), \(currency?.code ?? "")")
        }

        private var saveBlockedReason: LocalizedStringKey? {
            if ledger.isSaving { return nil }
            if name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return "Enter an account name." }
            if parsedOpening == nil { return "Enter the balance." }
            return nil
        }

        private func acceptCurrency() async {
            guard let currency, !savingCurrency else { return }
            if purpose == .additionalAccount {
                accountStep = true; return
            }
            savingCurrency = true
            defer { savingCurrency = false }
            guard let currencySettings else { currencyFailed = true; return }
            if !currencySettings.hasLoaded {
                await currencySettings.load()
            }
            guard await currencySettings.chooseReportingCurrency(currency) else { currencyFailed = true; return }
            currencyFailed = false
            accountStep = true
        }

        /// The earlier attempt can have a kept review with this operation identity. A new command under
        /// the same identity would always conflict, so that review is removed and the identity replaced.
        /// Returns false when the save must stop.
        private func removeKeptReview(of last: (command: LedgerCommand, basis: CalculationReadBasis)) async -> Bool {
            let operationID = last.command.identity.operationID
            guard ledger.pendingReviews.contains(where: { $0.operationID == operationID }) else { return true }
            let outcome = await ledger.abandonReviewedCommand(
                operationID: operationID, payloadDigest: last.command.identity.payloadDigest,
                expectedBasis: last.basis)
            switch outcome {
            case .saved:
                onAccepted()
                return false
            case .blocked: return false
            case .discarded: return true
            }
        }

        private func save() async {
            guard canSave, let opening = parsedOpening else { return }
            if pending == nil {
                if let last = lastAttempt {
                    guard await removeKeptReview(of: last) else { return }
                    identity = NativeAccountSetup()
                    lastAttempt = nil
                }
                guard let basis = ledger.financialRead?.basis else { return }
                let instant = Date()
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = .current
                let parts = calendar.dateComponents([.year, .month, .day], from: date)
                guard let year = parts.year, let month = parts.month, let day = parts.day,
                    let financialDate = try? FinancialDate(year: year, month: month, day: day)
                else { return }
                pending = try? identity.command(
                    .init(name: name, type: accountType, opening: opening, date: financialDate),
                    spaceID: ledger.spaceID, deviceID: ledger.deviceID, instant: instant,
                )
                saveInstant = instant
                pendingBasis = basis
            }
            guard let pending, let saveInstant, let pendingBasis else { return }
            lastAttempt = (pending, pendingBasis)
            if await ledger.commit(pending, expectedBasis: pendingBasis, at: saveInstant) {
                onAccepted()
            } else if ledger.failure != .unknownOutcome {
                // Nothing was saved. The next attempt reads the current data; the old basis would conflict again.
                self.pending = nil
            }
        }
    }

    /// A bank file can create the accounts it names, so the first account can come from it.
    private struct NativeSetupImportSection: View {
        @State private var importing = false

        var body: some View {
            Section {
                Button {
                    importing = true
                } label: {
                    Label {
                        Text.shell("Import a bank file")
                    } icon: {
                        Image(systemName: "doc.badge.plus")
                    }
                }
                .accessibilityIdentifier("native.setup.import")
            }
            .sheet(isPresented: $importing) { NativeBankImportSheet() }
        }
    }
#endif
