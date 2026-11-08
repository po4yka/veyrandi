#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// Filters, Calendar, Trash and Import at the top of Transactions.
    struct NativeTransactionsActions: View {
        let isSearching: Bool
        let openFilters: () -> Void
        let openImport: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(ShellState.self) private var shell

        /// One or two lines, so that the actions leave room for the records. A large text size stacks them.
        /// Search keeps only Filters: the results come first.
        @ViewBuilder var body: some View {
            if isSearching {
                filtersButton()
            } else {
                allActions
            }
        }

        private var allActions: some View {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 12) {
                    filtersButton(inline: true)
                    calendarButton(inline: true)
                    trashButton(inline: true)
                    NativeTransactionsImportButton(inline: true, action: openImport)
                }
                .labelStyle(.titleAndIcon)
                .fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        filtersButton(inline: true)
                        calendarButton(inline: true)
                    }
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        trashButton(inline: true)
                        NativeTransactionsImportButton(inline: true, action: openImport)
                    }
                }
                .labelStyle(.titleAndIcon)
                .fixedSize(horizontal: true, vertical: false)
                VStack(alignment: .leading, spacing: 12) {
                    filtersButton()
                    calendarButton()
                    trashButton()
                    NativeTransactionsImportButton(action: openImport)
                }
            }
        }

        private func filtersButton(inline: Bool = false) -> some View {
            Button(action: openFilters) {
                Label {
                    Text.shell("Filters")
                        .fixedSize(horizontal: inline, vertical: false)
                } icon: {
                    Image(systemName: "line.3.horizontal.decrease")
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.filters")
        }

        private func calendarButton(inline: Bool = false) -> some View {
            Button {
                shell.open(.calendar(root: .transactions, spaceID: ledger.spaceID.rawValue))
            } label: {
                Label {
                    Text.shell("Calendar").fixedSize(horizontal: inline, vertical: false)
                } icon: {
                    Image(systemName: "calendar")
                }
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.calendar")
        }

        private func trashButton(inline: Bool = false) -> some View {
            Button {
                shell.open(.trash(root: .transactions, spaceID: ledger.spaceID.rawValue))
            } label: {
                Text.shell("Trash")
                    .fixedSize(horizontal: inline, vertical: false)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.transactions.trash")
        }
    }

    /// Opens the bank-file import of the current space (F-023). The root holds the sheet: the first import fills the
    /// list and rebuilds this row, which would close a sheet that the row held.
    private struct NativeTransactionsImportButton: View {
        var inline = false
        let action: () -> Void
        @Environment(NativeLedgerSession.self) private var ledger

        var body: some View {
            Button(action: action) {
                Text.shell("Import statement")
                    .fixedSize(horizontal: inline, vertical: false)
            }
            .buttonStyle(.actionCapsule)
            .disabled(ledger.book == nil)
            .accessibilityIdentifier("native.transactions.import").nativeWriteControl()
        }
    }
#endif
