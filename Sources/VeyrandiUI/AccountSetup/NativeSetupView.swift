#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSetupView: View {
        enum Purpose { case firstAccount, additionalAccount }
        private enum SetupField: Hashable { case account, opening }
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
        @State private var search = ""
        private let common = ["EUR", "GEL", "RUB", "USD"]

        private var matches: [String] {
            let term = search.trimmingCharacters(in: .whitespacesAndNewlines)
            return Currency.supportedCodes.filter { code in
                if term.isEmpty { return !common.contains(code) }
                return code.containsInSearch(term)
                    || locale.localizedString(forCurrencyCode: code)?.containsInSearch(term) == true
            }
        }
        @State private var accountStep = false
        @State private var name = ""
        @State private var opening = ""
        @State private var date: Date
        @State private var accountType = AccountType.bank
        @FocusState private var focus: SetupField?
        @State private var identity = NativeAccountSetup()
        @State private var pending: LedgerCommand?
        @State private var saveInstant: Date?
        @State private var pendingBasis: CalculationReadBasis?
        @State private var lastAttempt: (command: LedgerCommand, basis: CalculationReadBasis)?

        init(purpose: Purpose, now: Date, onAccepted: @escaping () -> Void) {
            self.purpose = purpose
            self.onAccepted = onAccepted
            _date = State(initialValue: now)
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
            LumenList {
                if currencyFailed {
                    Text.shell("The reporting currency could not be saved. Your choice is kept. Try again.")
                }
                if search.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Section {
                        currencyRows(common)
                    } header: {
                        Text.shell("Common currencies")
                    } footer: {
                        if purpose == .firstAccount {
                            Text.shell("Choose the currency for your first account and reports.")
                        }
                    }
                    if purpose == .firstAccount { Section { NativeDataRestoreLink() } }
                }
                let codes = matches
                let current = Set(Locale.commonISOCurrencyCodes)
                let active = codes.filter { current.contains($0) }
                let other = codes.filter { !current.contains($0) }
                if !active.isEmpty {
                    Section {
                        currencyRows(active)
                    } header: {
                        Text.shell("A to Z")
                    }
                }
                if !other.isEmpty {
                    Section {
                        currencyRows(other)
                    } header: {
                        Text.shell("Other currencies")
                    }
                }
                if codes.isEmpty { Text.shell("No matching currencies") }
            }
            .searchable(text: $search, prompt: Text.shell("Currency name or code"))
            .onChange(of: search) { _, value in
                if !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                    let code = currency?.code, !matches.contains(code)
                {
                    currency = nil
                }
            }
            .disabled(savingCurrency)
            .accessibilityIdentifier("native.setup.currency")
            .navigationTitle(Text.shell("Currency"))
            .safeAreaInset(edge: .bottom) {
                primary(
                    "Continue", identifier: "native.setup.continue", enabled: currency != nil && !savingCurrency,
                    reason: nil
                ) {
                    Task { await acceptCurrency() }
                }
            }
        }

        private func currencyRows(_ codes: [String]) -> some View {
            ForEach(codes, id: \.self) { code in
                Button {
                    currency = Currency(supportedCode: code)
                } label: {
                    HStack {
                        Text(verbatim: code)
                        Text(verbatim: locale.localizedString(forCurrencyCode: code) ?? code).foregroundStyle(
                            Lumen.secondaryInk)
                        Spacer()
                        if currency?.code == code {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                .accessibilityLabel(Text(verbatim: code))
                .accessibilityValue(Text(verbatim: locale.localizedString(forCurrencyCode: code) ?? ""))
                .accessibilityAddTraits(currency?.code == code ? .isSelected : [])
            }
        }

    }

    extension NativeSetupView {
        private var parsedOpening: Money? {
            guard let currency else { return nil }
            let typed = opening.trimmingCharacters(in: .whitespacesAndNewlines)
            return LocalizedMoneyInput.money(typed.isEmpty ? "0" : typed, currency: currency, locale: locale)
        }

        private var accountForm: some View {
            LumenForm {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text.shell("Account name").font(Font.allo(.subheadline)).accessibilityHidden(true)
                        TextField(text: $name, prompt: Text(verbatim: "")) { Text.shell("Account name") }
                            .focused($focus, equals: .account)
                            .accessibilityLabel(Text.shell("Account name"))
                            .accessibilityIdentifier("native.setup.account")
                    }
                    .lumenRowID(SetupField.account)
                    LumenPicker(selection: $accountType) {
                        ForEach(AccountType.allCases, id: \.self) { type in
                            Text.shell(LocalizedStringKey(type.rawValue.capitalized)).tag(type)
                        }
                    } label: {
                        Text.shell("Account type")
                    }
                    DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Balance date") }
                    VStack(alignment: .leading, spacing: 8) {
                        balanceLabel.font(Font.allo(.subheadline)).accessibilityHidden(true)
                        TextField(text: $opening, prompt: Text(verbatim: "0").foregroundStyle(Lumen.secondaryInk)) {
                            balanceLabel
                        }
                        .fieldKeyboard(.numbersAndPunctuation)
                        .focused($focus, equals: .opening)
                        .accessibilityLabel(balanceLabel)
                        .accessibilityIdentifier("native.setup.opening")
                    }
                    .lumenRowID(SetupField.opening)
                }
                .disabled(ledger.isSaving || ledger.failure == .unknownOutcome)
                if purpose == .firstAccount {
                    NativeAddImportSection(identifier: "native.setup.import")
                }
                failureRecovery
            }
            .lumenRevealsFocus(focus)
            .navigationTitle(Text.shell(purpose == .firstAccount ? "First account" : "New account"))
            .toolbarTitleDisplayMode(focus == nil ? .automatic : .inline)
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
        private func primary(
            _ key: LocalizedStringKey, identifier: String, enabled: Bool, reason: LocalizedStringKey? = nil,
            action: @escaping () -> Void,
        ) -> some View {
            VStack(spacing: 8) {
                if !enabled, let reason {
                    Text.shell(reason).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("\(identifier).reason")
                }
                Button(action: action) {
                    Text.shell(key).font(Font.allo(.body, weight: .medium))
                        .foregroundStyle(ShellTint.ink(for: palette))
                        .frame(maxWidth: .infinity).padding(.vertical, 8)
                }
                .lumenPrimaryAction().disabled(!enabled)
                .accessibilityIdentifier(identifier)
            }
            .padding()
        }

        private var balanceLabel: Text {
            Text.shell("Balance · \(currency?.code ?? "")")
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

        private var starter: [NativeStarterCategory: String] {
            guard ledger.book?.catalog.categories.isEmpty == true else { return [:] }
            let text = Localizer(locale: locale)
            return [
                .groceries: text("Groceries"), .eating: text("Eating out"), .transport: text("Transport"),
                .housing: text("Housing"), .health: text("Health"), .subscriptions: text("Subscriptions"),
                .salary: text("Salary"),
            ]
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
                let instant = ledger.now()
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = .current
                let parts = calendar.dateComponents([.year, .month, .day], from: date)
                guard let year = parts.year, let month = parts.month, let day = parts.day,
                    let financialDate = FinancialDate.ifValid(year: year, month: month, day: day)
                else { return }
                pending = identity.commandIfAvailable(
                    .init(name: name, type: accountType, opening: opening, date: financialDate, starter: starter),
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
                self.pending = nil
            }
        }
    }
#endif
