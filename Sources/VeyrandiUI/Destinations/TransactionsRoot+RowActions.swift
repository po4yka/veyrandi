#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension TransactionsRoot {
        var selecting: Bool { shell.transactions.selecting }
        var selected: Set<EntityID<LedgerEvent>> { shell.transactions.selected }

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
            .tint(ShellTint.solid(for: palette))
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
            .tint(ShellTint.solid(for: palette))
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
            .tint(ShellTint.solid(for: palette))
            .accessibilityIdentifier("native.transaction.row.select")
        }

        func trashAction(_ event: LedgerEvent) -> some View {
            Button(role: .destructive) {
                Task {
                    let record = ScopedReference(spaceID: ledger.spaceID, id: event.id)
                    let moved = await NativeRecordTrash.atOnce(
                        record, at: ledger.now(), ledger: ledger, undo: undoNotice)
                    if !moved { rowTrash = event }
                }
            } label: {
                Label {
                    Text.shell("Move to Trash")
                } icon: {
                    Image(systemName: "trash")
                }
            }
            .tint(ShellTint.destructive)
            .accessibilityIdentifier("native.transaction.row.trash")
        }

        var selectionEdit: some View {
            Button {
                batchEditing = true
            } label: {
                Text.shell("Edit")
            }
            .buttonStyle(.actionCapsule)
            .disabled(selected.isEmpty)
            .accessibilityLabel(Text.shell("Edit selected records"))
            .accessibilityIdentifier("native.transactions.editSelection")
        }

        var selectionTrash: some View {
            Button(role: .destructive) {
                reviewingSelection = true
            } label: {
                Text.shell("Move to Trash")
            }
            .buttonStyle(.actionCapsule)
            .disabled(selected.isEmpty)
            .accessibilityLabel(Text.shell("Move selected records to Trash"))
            .accessibilityInputLabels([Text.shell("Move to Trash")])
            .accessibilityIdentifier("native.transactions.trashSelection")
        }
    }
#endif
