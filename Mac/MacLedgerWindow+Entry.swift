import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension MacLedgerWindow {
    var editor: NativeEntrySession? { ledger.entries[windowID] }
    var hasDraft: Bool { editor != nil || !ledger.entries.retained.isEmpty }

    func recordDetail(_ selected: LedgerEvent, book: LedgerBook) -> some View {
        let row = MacTransaction(selected, book: book, names: MacJournalNames(book))
        return MacInspectorContent {
            Section {
                MacTransactionAmounts(row: row)
                LabeledContent("Record type", value: row.kind)
                LabeledContent("Account", value: row.account)
                if !amountsHidden && !row.category.isEmpty { LabeledContent("Category", value: row.category) }
                LabeledContent("Date") { MacFinancialDateText(day: row.date) }
                if !amountsHidden {
                    if let note = selected.content.note { LabeledContent("Note", value: note) }
                    if let reference = selected.content.annotations.place,
                        let place = book.catalog.places.first(where: { $0.id == reference.id })
                    {
                        LabeledContent("Place", value: place.name).accessibilityIdentifier("recordPlace")
                        if let address = place.address { LabeledContent("Address", value: address) }
                    }
                }
            }
            Button("Edit") { begin(.edit(selected)) }.disabled(!canEdit)
            Button("Duplicate") { begin(.duplicate(selected)) }.disabled(!canEdit)
            if selected.metadata.state.isActive {
                if let read = ledger.read {
                    MacRecordParts(event: selected, read: read, ledger: ledger, history: history)
                }
                MacAttachments(ledger: ledger, event: selected)
            }
        }.id(selected.id)
    }

    var selected: LedgerEvent? {
        guard page == .transactions, selection.count == 1, let id = selection.first else { return nil }
        return ledger.read?.ledger.event(id: id)
    }

    var entryUnits: [AccountUnit] {
        guard let book = ledger.read?.ledger else { return [] }
        return MacWindowEntries.activeUnits(in: book)
    }

    var canEdit: Bool { canEnter && editor == nil && selected?.isEditableInEntryForm == true }

    func begin(_ intent: MacWindowEntries.Intent? = nil) {
        guard canEnter else { return }
        let source = entryUnits.first { $0.id == selectedUnit } ?? entryUnits.first
        let action =
            intent ?? ledger.entries.retained.first.map(MacWindowEntries.Intent.resume) ?? .new(.expense, source)
        Task {
            if editor == nil { await ledger.entries.begin(action, in: windowID, locale: locale) }
            if editor != nil { entering = true; inspector = true }
        }
    }

    func finish(_ saved: Bool, next: NativeEntryKind?) {
        Task {
            if saved, let draft = editor?.draft { history.register(draft, ledger: ledger, manager: undoManager) }
            await ledger.entries.close(windowID)
            entering = false
            inspector = false
            if saved {
                query = .init()
                transactionsMonth = 0
                selection = []
                page = .transactions
            }
            if let next { begin(.new(next, entryUnits.first { $0.id == selectedUnit } ?? entryUnits.first)) }
        }
    }
}
