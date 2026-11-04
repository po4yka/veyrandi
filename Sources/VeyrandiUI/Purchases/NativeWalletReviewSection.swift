#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Wallet payments that wait for review (F-019, F-022, F-268). A draft is not confirmed and is in no total; a
    /// confirmation adds one ordinary expense, and a rejection removes the draft.
    struct NativeWalletReviewSection: View {
        let session: NativePurchaseSession
        /// The page presents the sheet: a sheet on a section of a list reaches its header, rows, and footer, and they
        /// compete.
        @Binding var confirming: NativeWalletCapture?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !pending.isEmpty {
                Section {
                    ForEach(pending) { capture in
                        VStack(alignment: .leading, spacing: 6) {
                            LabeledContent {
                                Text(verbatim: text.money(capture.amount)).monospacedDigit()
                            } label: {
                                Text(verbatim: capture.merchant)
                                Text.shell("\(text.instant(capture.capturedAt)) · Not confirmed")
                            }
                            NativeWalletEnvelopeLine(capture: capture)
                            HStack {
                                Button {
                                    confirming = capture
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
            await session.update { book in
                guard let index = book.captures.firstIndex(where: { $0.id == capture.id }) else { return }
                book.captures[index].state = .rejected
            }
        }
    }

    /// Confirms a Wallet payment as an expense: the account in its currency and an optional category.
    struct NativeWalletConfirmSheet: View {
        let session: NativePurchaseSession
        let capture: NativeWalletCapture
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var unit: EntityID<AccountUnit>?
        @State private var category: EntityID<VeyrandiCore.Category>?
        @State private var failed = false
        @State private var saving = false

        var body: some View {
            NavigationStack {
                Form {
                    accountSection
                    if failed { Text.shell("Could not save the expense. Check the account and try again.") }
                }
                .navigationTitle(Text(verbatim: capture.merchant))
                .toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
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
        }

        private func suggest() {
            if unit == nil, let book = ledger.book {
                unit = NativeWalletConfirmation.suggestedUnit(for: capture, book: book)?.id
                category = NativePurchaseEnvelopes.category(forMerchant: capture.merchant, ledger: book)
            }
        }

        @ViewBuilder private var accountSection: some View {
            Section {
                Picker(selection: $unit) {
                    Text.shell("Choose an account").tag(EntityID<AccountUnit>?.none)
                    ForEach(units, id: \.unit.id) { Text(verbatim: $0.name).tag(Optional($0.unit.id)) }
                } label: {
                    Text.shell("Account")
                }
                Picker(selection: $category) {
                    Text.shell("None").tag(EntityID<VeyrandiCore.Category>?.none)
                    ForEach(NativePurchaseCatalog.categories(ledger.book), id: \.id) {
                        Text(verbatim: $0.name).tag(Optional($0.id))
                    }
                } label: {
                    Text.shell("Category")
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
                return (unit, account.name)
            }
            .sorted { $0.name < $1.name }
        }

        private func confirm() async {
            guard let unit, let read = ledger.financialRead else { return }
            saving = true
            defer { saving = false }
            let space = ledger.spaceID
            guard
                let prepared = try? NativeWalletConfirmation.prepare(
                    capture, unit: .init(spaceID: space, id: unit),
                    category: category.map { .init(spaceID: space, id: $0) },
                    read: read, stamp: (ledger.deviceID, Date())),
                let event = prepared.command.operations.compactMap({ operation -> EntityID<LedgerEvent>? in
                    if case .event(let value) = operation { return value.id }
                    return nil
                }).first,
                await ledger.commit(prepared.command, expectedBasis: prepared.basis, at: Date())
            else {
                failed = true
                return
            }
            await session.update { book in
                guard let index = book.captures.firstIndex(where: { $0.id == capture.id }) else { return }
                book.captures[index].state = .confirmed(event)
            }
            dismiss()
        }
    }
#endif
