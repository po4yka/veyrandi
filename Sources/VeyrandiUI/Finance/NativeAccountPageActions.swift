#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum NativeAccountPageSheet: String, Identifiable {
        case edit, reconcile, unit
        var id: String { rawValue }
    }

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
                        Text.shell("Add account currency")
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
                let instant = ledger.instant(referenceDate)
                do {
                    let command = try make(read.ledger, instant)
                    failed = await !ledger.commitOnce(command, expectedBasis: read.basis, at: instant)
                } catch {
                    failed = true
                }
            }
        }
    }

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
                LumenList {
                    if failed {
                        Text.shell(
                            ledger.failure == .unknownOutcome
                                ? "The outcome is not confirmed. Check the original receipt before retrying."
                                : "Changes were not saved"
                        ).foregroundStyle(Lumen.secondaryInk)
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
                .navigationTitle(Text.shell("Add account currency")).toolbarTitleDisplayMode(.inline)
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
            guard let read = ledger.financialRead, let currency = Currency(supportedCode: code),
                let today = ledger.financialDay(referenceDate)
            else { failed = true; return }
            let instant = ledger.instant(referenceDate)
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
