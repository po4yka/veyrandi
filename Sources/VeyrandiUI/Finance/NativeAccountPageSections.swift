#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The records of one account unit, newest first, with Add a record and, for a balance below zero, Cover.
    struct NativeAccountRecordsSection: View {
        let book: LedgerBook
        let unit: AccountUnit
        let deficit: Money?
        @Binding var add: AddSheet.InitialSource?
        @Environment(ShellState.self) private var shell
        @State private var showsAll = false

        private var records: [LedgerEvent] {
            book.events.filter { event in
                event.metadata.state.isActive && event.movements.contains { $0.accountUnit.id == unit.id }
            }
            .sorted { ($0.dates.financialDate, $0.dates.recordedAt) > ($1.dates.financialDate, $1.dates.recordedAt) }
        }

        @ViewBuilder private var addButtons: some View {
            let reference = ScopedReference<AccountUnit>(spaceID: book.spaceID, id: unit.id)
            Button {
                add = .account(reference, cover: nil)
            } label: {
                Label {
                    Text.shell("Add a record")
                } icon: {
                    Image(systemName: "plus")
                }
            }
            .accessibilityIdentifier("native.account.addRecord").nativeWriteControl()
            if let deficit {
                Button {
                    add = .account(reference, cover: deficit)
                } label: {
                    Label {
                        Text.shell("Cover with a transfer")
                    } icon: {
                        Image(systemName: "arrow.left.arrow.right")
                    }
                }
                .accessibilityIdentifier("native.account.cover").nativeWriteControl()
            }
        }

        var body: some View {
            // One pass over the ledger for each render.
            let records = records
            Section {
                addButtons
                ForEach(showsAll ? records : Array(records.prefix(10)), id: \.id) { event in
                    Button {
                        shell.open(
                            .transactionEvent(
                                root: shell.selection, spaceID: book.spaceID.rawValue, eventID: event.id.rawValue))
                    } label: {
                        NativeTransactionRow(event: event, showsAccount: false).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("native.account.record.\(event.id.rawValue.uuidString)")
                }
                if records.count > 10, !showsAll {
                    Button {
                        showsAll = true
                    } label: {
                        Text.shell("Show all records")
                    }
                }
            } header: {
                Text.shell("Records").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }

    /// Reorder accounts: the order of the account lists, kept in the book.
    struct NativeAccountOrderSheet: View {
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.dismiss) private var dismiss
        @State private var order: [Account] = []
        @State private var failed = false

        /// Active units in the order of their accounts.
        static func orderedUnits(_ book: LedgerBook) -> [AccountUnit] {
            let rank = Dictionary(uniqueKeysWithValues: book.accounts.enumerated().map { ($1.id, $0) })
            return book.units.filter { $0.metadata.state.isActive }.enumerated()
                .sorted {
                    (rank[$0.element.account.id] ?? 0, $0.offset) < (rank[$1.element.account.id] ?? 0, $1.offset)
                }
                .map(\.element)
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
                    ForEach(order.filter { $0.metadata.state.isActive }, id: \.id) { account in
                        Text(verbatim: account.name).accessibilityIdentifier("native.accounts.order.\(account.name)")
                    }
                    .onMove { source, destination in
                        var active = order.filter { $0.metadata.state.isActive }
                        active.move(fromOffsets: source, toOffset: destination)
                        order = active + order.filter { !$0.metadata.state.isActive }
                    }
                }
                .environment(\.editMode, .constant(.active))
                .navigationTitle(Text.shell("Reorder accounts")).toolbarTitleDisplayMode(.inline)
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
                            Text.shell("Save")
                        }
                        .disabled(ledger.isSaving || order.map(\.id) == ledger.book?.accounts.map(\.id))
                        .accessibilityIdentifier("native.accounts.order.save")
                    }
                }
            }
            .onAppear { order = ledger.book?.accounts ?? [] }
        }

        private func save() async {
            guard !ledger.isSaving else { return }
            guard let read = ledger.financialRead else { failed = true; return }
            let instant = NativeFinancialDay.instant(referenceDate)
            do {
                let command = try NativeAccountManagement.reorder(
                    order.map(\.id), book: read.ledger, deviceID: ledger.deviceID, operationID: UUID(), at: instant)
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

    struct NativeAccountReorderButton: View {
        @State private var reordering = false

        var body: some View {
            Button {
                reordering = true
            } label: {
                Text.shell("Reorder accounts")
            }
            .accessibilityIdentifier("native.accounts.reorder").nativeWriteControl()
            .sheet(isPresented: $reordering) { NativeAccountOrderSheet() }
        }
    }
#endif
