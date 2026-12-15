import SwiftUI
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

extension MacLedgerWindow {
    var selected: LedgerEvent? {
        guard page == .transactions, selection.count == 1, let id = selection.first else { return nil }
        return ledger.read?.ledger.event(id: id)
    }

    var entryUnits: [AccountUnit] {
        guard let book = ledger.read?.ledger else { return [] }
        let accounts = Set(book.accounts.filter { $0.metadata.state.isActive }.map(\.id))
        return book.units.filter { $0.metadata.state.isActive && accounts.contains($0.account.id) }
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
}
