#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The sheets that the account page More menu opens.
    enum NativeAccountPageSheet: String, Identifiable {
        case edit, reconcile, unit
        var id: String { rawValue }
    }

    /// More on the account page (Edit keeps Rename and Opening balance): Reconcile, Include in totals, Add currency
    /// unit, Statement PDF, and Archive or Restore. Each change keeps the records of the account.
    struct NativeAccountMoreMenu: View {
        let account: Account
        let unit: AccountUnit
        let statement: NativePDFDocument?
        @Binding var sheet: NativeAccountPageSheet?
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var askArchive = false
        @State private var failed = false

        private var archived: Bool { account.metadata.state == .archived }

        var body: some View {
            Menu {
                if !archived { activeItems }
                if let statement {
                    ShareLink(item: statement, preview: SharePreview(statement.title)) {
                        Label {
                            Text.shell("Statement PDF")
                        } icon: {
                            Image(systemName: "doc.richtext")
                        }
                    }
                    .accessibilityIdentifier("native.account.statement")
                }
                lifecycleItems
            } label: {
                Label {
                    Text.shell("More")
                } icon: {
                    Image(systemName: "ellipsis")
                }
            }
            .accessibilityIdentifier("native.account.more")
            .disabled(ledger.isSaving || ledger.isLoading)
            .nativeWriteControl()
            .confirmationDialog(
                Text.shell("Archive this account?"), isPresented: $askArchive, titleVisibility: .visible
            ) {
                Button {
                    run { book, instant in
                        try NativeAccountManagement.archive(
                            account.id, book: book, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
                    }
                } label: {
                    Text.shell("Archive")
                }
                .accessibilityIdentifier("native.account.archive.confirm")
            } message: {
                Text.shell("Its records stay. New records cannot use it until you restore it.")
            }
            .alert(
                Text.shell(
                    ledger.failure == .unknownOutcome
                        ? "The outcome is not confirmed. Check the original receipt before retrying."
                        : "Changes were not saved"),
                isPresented: $failed
            ) {
                Button {
                } label: {
                    Text.shell("OK")
                }
            }
        }

        @ViewBuilder private var activeItems: some View {
            Section {
                Button {
                    sheet = .reconcile
                } label: {
                    Label {
                        Text.shell("Reconcile")
                    } icon: {
                        Image(systemName: "equal.circle")
                    }
                }
                .accessibilityIdentifier("native.account.reconcile")
            }
            Section {
                Toggle(
                    isOn: .init(
                        get: { account.inclusion.inTotals },
                        set: { value in
                            run { book, instant in
                                try NativeAccountManagement.setInTotals(
                                    value, account: account.id, book: book, deviceID: ledger.deviceID,
                                    operationID: UUID(), at: instant)
                            }
                        })
                ) {
                    Text.shell("Include in totals")
                }
                .accessibilityIdentifier("native.account.totals")
                Button {
                    sheet = .unit
                } label: {
                    Label {
                        Text.shell("Add currency unit")
                    } icon: {
                        Image(systemName: "plus.circle")
                    }
                }
                .accessibilityIdentifier("native.account.addUnit")
            }
        }

        private var lifecycleItems: some View {
            Section {
                if archived {
                    Button {
                        run { book, instant in
                            try NativeAccountManagement.restore(
                                account.id, book: book, deviceID: ledger.deviceID, operationID: UUID(),
                                at: instant)
                        }
                    } label: {
                        Label {
                            Text.shell("Restore")
                        } icon: {
                            Image(systemName: "arrow.counterclockwise")
                        }
                    }
                    .accessibilityIdentifier("native.account.restore")
                } else {
                    Button {
                        askArchive = true
                    } label: {
                        Label {
                            Text.shell("Archive")
                        } icon: {
                            Image(systemName: "archivebox")
                        }
                    }
                    .accessibilityIdentifier("native.account.archive")
                }
            }
        }

        private func run(_ make: @escaping (LedgerBook, Date) throws -> LedgerCommand) {
            Task {
                guard !ledger.isSaving else { return }
                guard let read = ledger.financialRead else { failed = true; return }
                let instant = NativeFinancialDay.instant(referenceDate)
                do {
                    let command = try make(read.ledger, instant)
                    failed = await !ledger.commitOnce(command, expectedBasis: read.basis, at: instant)
                } catch {
                    failed = true
                }
            }
        }
    }

    /// Compares the bank statement with the book balance on a day and records one adjustment for the difference.
    struct NativeAccountReconcileSheet: View {
        let unit: AccountUnit
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.dismiss) private var dismiss
        @State private var statementText = ""
        @State private var date = Date()
        @State private var failed = false

        private var reference: ScopedReference<AccountUnit> { .init(spaceID: unit.metadata.spaceID, id: unit.id) }

        private var check: NativeAccountManagement.Reconciliation? {
            guard let book = ledger.book, let day = NativeFinancialDay.from(date),
                let statement = try? LocalizedMoneyInput.parse(statementText, currency: unit.currency, locale: locale)
            else { return nil }
            return try? NativeAccountManagement.reconcile(
                reference, asOf: day, statement: statement, book: book, deviceID: ledger.deviceID,
                operationID: UUID(), at: NativeFinancialDay.instant(referenceDate))
        }

        var body: some View {
            NavigationStack {
                Form {
                    Section {
                        DatePicker(selection: $date, displayedComponents: .date) { Text.shell("Date") }
                        TextField(text: $statementText) { Text.shell("Statement balance") }
                            .keyboardType(.decimalPad).monospacedDigit()
                            .accessibilityIdentifier("native.account.reconcile.statement")
                    } footer: {
                        Text(verbatim: unit.currency.code)
                    }
                    if let check, !hidden { checkSection(check) }
                    if failed {
                        // An unknown outcome can be a saved change, so it does not say that nothing was saved.
                        Text.shell(
                            ledger.failure == .unknownOutcome
                                ? "The outcome is not confirmed. Check the original receipt before retrying."
                                : "Changes were not saved"
                        ).foregroundStyle(.secondary)
                    }
                }
                .navigationTitle(Text.shell("Reconcile")).toolbarTitleDisplayMode(.inline)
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
                            Task { await save() }
                        } label: {
                            if check?.command == nil { Text.shell("Done") } else { Text.shell("Record adjustment") }
                        }
                        .disabled(check == nil || ledger.isSaving)
                        .accessibilityIdentifier("native.account.reconcile.save")
                    }
                }
            }
            .onAppear { date = NativeFinancialDay.instant(referenceDate) }
        }

        private func checkSection(_ check: NativeAccountManagement.Reconciliation) -> some View {
            Section {
                LabeledContent {
                    Text(verbatim: Localizer(locale: locale).money(check.ledger)).monospacedDigit()
                } label: {
                    Text.shell("Book balance")
                }
                LabeledContent {
                    Text(verbatim: Localizer(locale: locale).money(check.difference)).monospacedDigit()
                        .accessibilityIdentifier("native.account.reconcile.difference")
                } label: {
                    Label {
                        Text.shell("Difference")
                    } icon: {
                        Image(systemName: check.difference.isZero ? "checkmark.circle" : "equal.circle")
                    }
                }
            } footer: {
                if check.difference.isZero {
                    Text.shell("The book matches the statement.")
                } else {
                    Text.shell("Record adjustment adds one record for the difference.")
                }
            }
        }

        private func save() async {
            guard !ledger.isSaving else { return }
            guard let check else { return }
            guard let command = check.command else { dismiss(); return }
            guard let read = ledger.financialRead else { failed = true; return }
            if await ledger.commitOnce(
                command, expectedBasis: read.basis, at: NativeFinancialDay.instant(referenceDate))
            {
                dismiss()
            } else {
                failed = true
            }
        }
    }

    /// Adds a currency to the account. The new unit starts at zero today.
    struct NativeAccountUnitSheet: View {
        let account: Account
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var search = ""
        @State private var failed = false

        private var codes: [String] {
            let used = Set(ledger.book?.units.filter { $0.account.id == account.id }.map(\.currency.code) ?? [])
            let common = ["EUR", "GEL", "RUB", "USD"]
            let all = (common + Currency.supportedCodes.filter { !common.contains($0) }).filter { !used.contains($0) }
            let query = search.trimmingCharacters(in: .whitespaces)
            return query.isEmpty ? all : all.filter { $0.localizedCaseInsensitiveContains(query) }
        }

        var body: some View {
            NavigationStack {
                List {
                    if failed {
                        // An unknown outcome can be a saved change, so it does not say that nothing was saved.
                        Text.shell(
                            ledger.failure == .unknownOutcome
                                ? "The outcome is not confirmed. Check the original receipt before retrying."
                                : "Changes were not saved"
                        ).foregroundStyle(.secondary)
                    }
                    ForEach(codes, id: \.self) { code in
                        Button {
                            Task { await add(code) }
                        } label: {
                            Text(verbatim: code).foregroundStyle(Color.primary)
                        }
                        .accessibilityIdentifier("native.account.unit." + code)
                    }
                }
                .searchable(text: $search)
                .navigationTitle(Text.shell("Add currency unit")).toolbarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button {
                            dismiss()
                        } label: {
                            Text.shell("Cancel")
                        }
                    }
                }
                .disabled(ledger.isSaving)
            }
        }

        private func add(_ code: String) async {
            guard !ledger.isSaving else { return }
            guard let read = ledger.financialRead, let currency = try? Currency(code: code),
                let today = NativeFinancialDay.current(referenceDate)
            else { failed = true; return }
            let instant = NativeFinancialDay.instant(referenceDate)
            do {
                let command = try NativeAccountManagement.addUnit(
                    currency, to: account.id, opened: today, unitID: .init(), book: read.ledger,
                    deviceID: ledger.deviceID, operationID: UUID(), at: instant)
                if await ledger.commitOnce(command, expectedBasis: read.basis, at: instant) {
                    dismiss()
                } else {
                    failed = true
                }
            } catch {
                failed = true
            }
        }
    }

#endif
