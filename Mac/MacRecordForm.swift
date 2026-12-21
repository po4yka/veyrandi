import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct MacRecordForm: View {
    let ledger: MacLedger
    let entry: NativeEntrySession
    let book: LedgerBook
    let units: [AccountUnit]
    let finish: (Bool, NativeEntryKind?) -> Void
    @State private var capture: MacCaptureStart?
    @State private var discard = false
    @State private var linking = false
    @FocusState private var editingAmount: Bool
    @Environment(\.amountsHidden) private var hidden

    var body: some View {
        if entry.saved && entry.draft?.planPayment != nil {
            if hidden {
                Text("Show amounts to edit this record.")
            } else if linking {
                ProgressView()
            } else {
                MacPaymentRecovery(ledger: ledger, entry: entry) { finish(true, nil) }
            }
        } else if let draft = entry.draft {
            VStack(spacing: 0) {
                Form {
                    if hidden {
                        Text("Show amounts to edit this record.")
                    } else {
                        Group {
                            if draft.original == nil && draft.planPayment == nil {
                                Button("Receipt, document or text…", systemImage: "doc.text.viewfinder") {
                                    capture = MacCaptureStart(file: nil)
                                }.accessibilityIdentifier("captureEntry")
                            }
                            if let payment = draft.planPayment,
                                let plan = ledger.life?.book.plans.first(where: { $0.id == payment.plan })
                            {
                                LabeledContent("Plan", value: plan.name)
                                if payment.refundable { Text("Refundable deposit") }
                            }
                            fields(draft)
                            details(draft)
                        }
                        .disabled(draft.prepared != nil || !ledger.canWrite)
                    }
                    if unresolved(draft) {
                        Button("Check the previous save") {
                            Task {
                                await entry.reviewAgain()
                                if entry.saved && entry.draft?.planPayment == nil { finish(true, nil) }
                            }
                        }
                        .disabled(!ledger.canSave)
                    }
                    if let failure = entry.failure { Text(message(failure)).foregroundStyle(Lumen.overspend) }
                }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
                Divider()
                actions(draft).padding()
            }
            .disabled(entry.busy)
            .onAppear { editingAmount = true }
            .sheet(item: $capture) { request in
                MacCapture(ledger: ledger, source: entry.ledger, start: request, account: draft.source?.id)
            }
            .dropDestination(
                for: URL.self,
                isEnabled: !hidden && draft.original == nil && draft.planPayment == nil && draft.prepared == nil
                    && ledger.canSave && !entry.busy
            ) { urls, _ in
                guard urls.count == 1, let url = urls.first, url.isFileURL else { return }
                capture = MacCaptureStart(file: url)
            }
            .confirmationDialog("Discard this record?", isPresented: $discard) {
                Button("Discard", role: .destructive) { cancel() }
                Button("Keep editing", role: .cancel) {}
            }
        } else {
            ProgressView("Opening record")
        }
    }

    private func field<T>(_ path: WritableKeyPath<NativeEntryDraft, T>, _ draft: NativeEntryDraft) -> Binding<T> {
        Binding(
            get: { (entry.draft ?? draft)[keyPath: path] },
            set: { value in entry.updateInput { $0[keyPath: path] = value } })
    }

    private func fields(_ draft: NativeEntryDraft) -> some View {
        let source = units.first { $0.id == draft.source?.id }
        let destination = units.first { $0.id == draft.destination?.id }
        return Section {
            Picker(
                "Record type",
                selection: Binding(
                    get: { draft.kind },
                    set: { kind in
                        entry.updateInput {
                            $0.kind = kind
                            $0.category = nil
                            if kind == .transfer {
                                $0.counterparty = nil
                            } else {
                                $0.destination = nil; $0.receivedText = ""; $0.feeText = ""; $0.rateText = ""
                            }
                        }
                    })
            ) {
                Text("Expense").tag(NativeEntryKind.expense)
                Text("Income").tag(NativeEntryKind.income)
                Text("Transfer").tag(NativeEntryKind.transfer)
                Text("Refund").tag(NativeEntryKind.refund)
            }.disabled(draft.planPayment != nil).accessibilityIdentifier("recordKind")
            TextField("Amount", text: field(\.amountText, draft))
                .focused($editingAmount).accessibilityIdentifier("amount")
            if !draft.amountText.isEmpty && entry.parsedInputAmount == nil {
                amountIssue(draft, currency: draft.foreignCurrency ?? source?.currency).foregroundStyle(.secondary)
            }
            account("Account", field(\.source, draft), units).accessibilityIdentifier("recordSource")
            if draft.kind == .transfer {
                account("Destination", field(\.destination, draft), units.filter { $0.id != source?.id })
                    .accessibilityIdentifier("recordDestination")
                if let source, let destination, destination.currency != source.currency {
                    TextField("Amount received", text: field(\.receivedText, draft))
                    TextField("Exchange rate", text: field(\.rateText, draft))
                }
                TextField("Fee", text: field(\.feeText, draft))
            } else if let source {
                currency(draft, source: source)
            }
            DatePicker("Date", selection: date(draft), displayedComponents: .date)
            openingNotice(draft, source: source)
        } header: {
            Text(draft.original == nil ? LocalizedStringKey("Add record") : "Edit record").font(
                Font.allo(.body, weight: .medium))
        }
    }

    @ViewBuilder private func openingNotice(_ draft: NativeEntryDraft, source: AccountUnit?) -> some View {
        if let source,
            book.openings.contains(where: {
                $0.accountUnit.id == source.id && $0.metadata.state.isActive && draft.date < $0.date
            })
        {
            Text("This record predates the account. It appears in reports but won’t change this balance.")
                .foregroundStyle(.secondary)
        }
    }

    private func amountIssue(_ draft: NativeEntryDraft, currency: Currency?) -> Text {
        if entry.inputValue != nil { return Text("Enter an amount greater than zero.") }
        let separator = Locale(identifier: draft.inputLocaleIdentifier).decimalSeparator ?? "."
        let parts = draft.amountText.trimmingCharacters(in: .whitespacesAndNewlines).components(separatedBy: separator)
        if let currency, parts.count == 2, parts[1].count > currency.minorUnits, parts[1].allSatisfy(\.isNumber) {
            if currency.minorUnits == 0 { return Text("Enter a whole amount in \(currency.code).") }
            return Text("Use up to \(currency.minorUnits) decimal places for \(currency.code).")
        }
        return Text("Check the amount. Use \(separator) as the decimal separator.")
    }

    private func date(_ draft: NativeEntryDraft) -> Binding<Date> {
        let calendar = Calendar(identifier: .gregorian)
        return Binding(
            get: {
                let day = draft.date
                return calendar.date(from: .init(year: day.year, month: day.month, day: day.day, hour: 12)) ?? Date()
            },
            set: { value in
                if let day = MacFinancialDateText.localDay(value) {
                    entry.updateInput { $0.date = day }
                }
            })
    }

    private func account(
        _ title: LocalizedStringKey, _ selection: Binding<ScopedReference<AccountUnit>?>,
        _ choices: [AccountUnit]
    ) -> some View {
        Picker(title, selection: selection) {
            Text("Choose an account").tag(Optional<ScopedReference<AccountUnit>>.none)
            ForEach(choices, id: \.id) { unit in
                let name = book.accounts.first { $0.id == unit.account.id }?.name ?? ""
                Text(verbatim: name + " · " + unit.currency.code)
                    .tag(Optional(ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)))
            }
        }
    }

    @ViewBuilder private func currency(_ draft: NativeEntryDraft, source: AccountUnit) -> some View {
        Picker(
            "Currency",
            selection: Binding(
                get: { (draft.foreignCurrency ?? source.currency).code },
                set: { code in
                    guard let currency = Currency(isoCode: code) else { return }
                    do {
                        let changed = try draft.selectingCurrency(currency, in: book)
                        entry.updateInput { $0 = changed }
                    } catch { NativeFailureLog.record("entry currency", error) }
                })
        ) {
            ForEach(Currency.supportedCodes, id: \.self) { Text(verbatim: $0).tag($0) }
        }
        if draft.foreignCurrency != nil { TextField("Exchange rate", text: field(\.rateText, draft)) }
    }

}

extension MacRecordForm {
    private func details(_ draft: NativeEntryDraft) -> some View {
        Section {
            if draft.kind != .transfer {
                if draft.purpose != .depositExposure {
                    Picker("Category", selection: field(\.category, draft)) {
                        Text("None").tag(Optional<ScopedReference<VeyrandiCore.Category>>.none)
                        ForEach(
                            book.catalog.categories.filter {
                                $0.metadata.state.isActive
                                    && $0.applicability.permits(
                                        draft.purpose, direction: draft.kind.isIncoming ? .incoming : .outgoing)
                            }, id: \.id
                        ) { category in
                            Text(verbatim: category.name)
                                .tag(
                                    Optional(
                                        ScopedReference<VeyrandiCore.Category>(spaceID: book.spaceID, id: category.id))
                                )
                        }
                    }
                }
                MacEntryPlace(
                    book: book, original: (draft.original ?? draft.repeatedEvent)?.content.annotations.place,
                    choice: field(\.place, draft))
                Picker("Payee", selection: field(\.counterparty, draft)) {
                    Text("None").tag(Optional<ScopedReference<Counterparty>>.none)
                    ForEach(book.catalog.counterparties.filter { $0.metadata.state.isActive }, id: \.id) { payee in
                        Text(verbatim: payee.name)
                            .tag(Optional(ScopedReference<Counterparty>(spaceID: book.spaceID, id: payee.id)))
                    }
                }
            }
            tags(draft)
            TextField("Note", text: field(\.note, draft)).accessibilityIdentifier("expenseNote")
            Toggle("Exclude from reports", isOn: field(\.excludedFromReports, draft))
        }
    }

    @ViewBuilder private func tags(_ draft: NativeEntryDraft) -> some View {
        if !book.catalog.tags.isEmpty {
            Menu("Tags") {
                ForEach(book.catalog.tags.filter { $0.metadata.state.isActive }, id: \.id) { tag in
                    let ref = ScopedReference<Tag>(spaceID: book.spaceID, id: tag.id)
                    Toggle(
                        tag.name,
                        isOn: Binding(
                            get: { draft.tags.contains(ref) },
                            set: { value in
                                entry.updateInput {
                                    if value { $0.tags.insert(ref) } else { $0.tags.remove(ref) }
                                }
                            }))
                }
            }
        }
    }

    private var amounts: NativeEntryAmounts? { entry.parsedAmounts(rates: ledger.currencies?.activeRates ?? []) }

    private func unresolved(_ draft: NativeEntryDraft) -> Bool {
        draft.prepared != nil && !entry.busy && !entry.saved
    }

    private func actions(_ draft: NativeEntryDraft) -> some View {
        let amounts = amounts
        let valid =
            units.contains { $0.id == draft.source?.id } && amounts != nil
            && (draft.kind != .transfer
                || (draft.source != draft.destination
                    && units.contains { $0.id == draft.destination?.id }
                    && amounts?.received?.isPositive != false && amounts?.fee?.isPositive != false))
        return HStack {
            Button("Cancel") {
                Task {
                    if await entry.canCloseWithoutConfirmation() { cancel() } else { discard = true }
                }
            }
            .keyboardShortcut(.cancelAction)
            Spacer()
            Group {
                if draft.original == nil && draft.planPayment == nil {
                    Button("Save and add another", systemImage: "plus.square.on.square") {
                        save(another: true)
                    }
                    .labelStyle(.iconOnly).keyboardShortcut(.return, modifiers: .command)
                }
                Button(unresolved(draft) ? LocalizedStringKey("Retry original save") : "Save") {
                    save(another: false)
                }
                .keyboardShortcut(.defaultAction).buttonStyle(.borderedProminent)
                .accessibilityIdentifier("saveEntry")
            }
            .disabled(hidden || !ledger.canSave || (!valid && draft.prepared == nil))
        }
    }

    private func cancel() {
        Task { if await entry.discard() { finish(entry.saved, nil) } }
    }

    private func save(another: Bool) {
        Task {
            guard !linking else { return }
            let amounts = amounts
            let next = another ? entry.draft?.kind : nil
            linking = entry.draft?.planPayment != nil
            defer { linking = false }
            await ledger.submit(entry, amounts: amounts)
            guard entry.saved else { return }
            if linking {
                guard await ledger.completePayment(entry, keepOnlyRecord: false) else { return }
            }
            finish(true, next)
        }
    }

    private func message(_ error: NativeEntrySession.Failure) -> LocalizedStringKey {
        switch error {
        case .invalidInput: "Check the amount, accounts and category."
        case .changedSource: "The record changed. Check the latest version."
        case .draftStorage, .storageFull: "Could not save the draft. Check free space and retry."
        case .unresolved: "Could not confirm the save. Check the book and try again."
        case .notSaved: "Could not save. Check the book and try again."
        }
    }
}
