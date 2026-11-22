#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The row swipe actions and the row menu.
    extension TransactionsRoot {
        func editAction(_ event: LedgerEvent) -> some View {
            Button {
                rowAdd = .edit(event)
                rowEditing = true
            } label: {
                Label {
                    Text.shell("Edit")
                } icon: {
                    Image(systemName: "pencil")
                }
            }
            .tint(.accentColor)
            .accessibilityIdentifier("native.transaction.row.edit")
        }

        func duplicateAction(_ event: LedgerEvent) -> some View {
            Button {
                rowAdd = .duplicate(event)
                rowEditing = true
            } label: {
                Label {
                    Text.shell("Duplicate")
                } icon: {
                    Image(systemName: "doc.on.doc")
                }
            }
            .accessibilityIdentifier("native.transaction.row.duplicate")
        }

        func selectAction(_ event: LedgerEvent) -> some View {
            Button {
                shell.transactions.selecting = true
                shell.transactions.selected.insert(event.id)
            } label: {
                Label {
                    Text.shell("Select")
                } icon: {
                    Image(systemName: "checkmark.circle")
                }
            }
            .accessibilityIdentifier("native.transaction.row.select")
        }

        func trashAction(_ event: LedgerEvent) -> some View {
            Button(role: .destructive) {
                rowTrash = event
            } label: {
                Label {
                    Text.shell("Move to Trash")
                } icon: {
                    Image(systemName: "trash")
                }
            }
            .accessibilityIdentifier("native.transaction.row.trash")
        }
    }
#endif
