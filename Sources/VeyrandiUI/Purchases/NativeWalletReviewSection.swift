#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeWalletReviewSection: View {
        let session: NativePurchaseSession
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !pending.isEmpty {
                Section {
                    ForEach(pending) { capture in
                        VStack(alignment: .leading, spacing: 6) {
                            LabeledContent {
                                Text(verbatim: text.money(capture.amount)).monospacedDigit().foregroundStyle(
                                    Lumen.secondaryInk)
                            } label: {
                                if hidden { Text.shell("Wallet payment") } else { Text(verbatim: capture.merchant) }
                                Text.shell("\(text.instant(capture.capturedAt)) · Not confirmed")
                            }
                            NativeWalletEnvelopeLine(capture: capture)
                            HStack {
                                Button {
                                    present(.confirmWallet(capture))
                                } label: {
                                    Text.shell("Confirm")
                                }
                                .buttonStyle(.bordered)
                                Button(role: .destructive) {
                                    Task { await reject(capture) }
                                } label: {
                                    Text.shell("Reject")
                                }
                                .buttonStyle(.bordered)
                            }
                        }
                        .accessibilityIdentifier("native.purchases.wallet.\(capture.id)")
                    }
                } header: {
                    Text.shell("Wallet payments to review")
                } footer: {
                    Text.shell("Reject a declined or repeated payment. Only a confirmed payment counts in totals.")
                }
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var pending: [NativeWalletCapture] {
            session.book.captures.filter { $0.state == .pending }.sorted { $0.capturedAt > $1.capturedAt }
        }

        private func reject(_ capture: NativeWalletCapture) async {
            let recorded = ledger.book.flatMap { NativeWalletConfirmation.recorded(capture, in: $0) }
            await session.update { book in
                guard let index = book.captures.firstIndex(where: { $0.id == capture.id }) else { return }
                book.captures[index].state = recorded.map { .confirmed($0) } ?? .rejected
            }
        }
    }

    struct NativeWalletConfirmSheet: View {
        let session: NativePurchaseSession
        let capture: NativeWalletCapture
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @Environment(\.locale) private var locale
        @State private var unit: EntityID<AccountUnit>?
        @Environment(\.amountsHidden) private var hidden
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var failed = false
        @State private var saving = false
        @State private var recorded: EntityID<LedgerEvent>?

        var body: some View {
            NavigationStack {
                LumenForm {
                    accountSection.disabled(recorded != nil)
                    if failed { Text.shell("Could not save the expense. Check the account and try again.") }
                    if recorded != nil {
                        Text.shell("The expense is saved, but the payment is still listed. Save again to finish.")
                            .accessibilityIdentifier("native.purchases.wallet.unmarked")
                    }
                }
                .lumenSheetTitle(
                    verbatim: hidden ? Localizer(locale: locale)("Wallet payment") : capture.merchant
                )
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                        .disabled(recorded != nil)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button {
                            Task { await confirm() }
                        } label: {
                            Text.shell("Save expense")
                        }
                        .disabled(unit == nil || saving)
                        .accessibilityIdentifier("native.purchases.wallet.confirm")
                    }
                }
                .onAppear(perform: suggest)
            }
            .interactiveDismissDisabled(recorded != nil)
        }

        private func suggest() {
            if unit == nil, let book = ledger.book {
                unit = NativeWalletConfirmation.suggestedUnit(for: capture, book: book)?.id
                category = NativePurchaseEnvelopes.category(forMerchant: capture.merchant, ledger: book)
            }
        }

        @ViewBuilder private var accountSection: some View {
            Section {
                LumenPicker(selection: $unit) {
                    Text.shell("Choose an account").tag(EntityID<AccountUnit>?.none)
                    ForEach(units, id: \.unit.id) { Text(verbatim: $0.name).tag(Optional($0.unit.id)) }
                } label: {
                    Text.shell("Account")
                }
                .accessibilityIdentifier("native.purchases.wallet.account")
                if !hidden {
                    LumenPicker(selection: $category) {
                        Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                        ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                            Text(verbatim: $0.name).tag(Optional($0.id))
                        }
                    } label: {
                        Text.shell("Category")
                    }
                }
            } footer: {
                if units.isEmpty { Text.shell("No account holds the currency of this payment.") }
            }
        }

        private var units: [(unit: AccountUnit, name: String)] {
            guard let book = ledger.book else { return [] }
            return book.units.compactMap { unit in
                guard unit.metadata.state.isActive, unit.currency == capture.amount.currency,
                    let account = book.accounts.first(where: { $0.id == unit.account.id && $0.metadata.state.isActive })
                else { return nil }
                guard hidden else { return (unit, account.name) }
                let label = NativeAccountUnitLabel.textIfInBook(
                    for: .init(spaceID: book.spaceID, id: unit.id), in: book, hidden: true, locale: locale)
                return (unit, label ?? Localizer(locale: locale)("Unavailable"))
            }
            .sorted { $0.name < $1.name }
        }

        private func confirm() async {
            guard !saving else { return }
            saving = true
            defer { saving = false }
            if recorded == nil, let book = ledger.book {
                recorded = NativeWalletConfirmation.recorded(capture, in: book)
            }
            if recorded == nil {
                guard let unit, let read = ledger.financialRead else { return }
                let space = ledger.spaceID
                guard
                    let prepared = NativeWalletConfirmation.prepareIfAvailable(
                        capture, unit: .init(spaceID: space, id: unit),
                        category: category.map { .init(spaceID: space, id: $0) },
                        read: read, stamp: (ledger.deviceID, ledger.now())),
                    let event = prepared.command.operations.compactMap({ operation -> EntityID<LedgerEvent>? in
                        if case .event(let value) = operation { return value.id }
                        return nil
                    }).first,
                    await ledger.commitOnce(prepared.command, expectedBasis: prepared.basis, at: ledger.now())
                else {
                    failed = true
                    return
                }
                recorded = event
                failed = false
            }
            guard let event = recorded else { return }
            let marked = await session.update { book in
                guard let index = book.captures.firstIndex(where: { $0.id == capture.id }) else { return }
                book.captures[index].state = .confirmed(event)
            }
            if marked { dismiss() }
        }
    }
#endif
