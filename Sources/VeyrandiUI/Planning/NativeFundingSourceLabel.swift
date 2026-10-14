#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeFundingSourceLabel: View {
        let source: FundingSource
        let book: LedgerBook?
        var body: some View {
            switch source {
            case .pool: Text.shell("Unassigned pool")
            case .accountUnit(let reference):
                if let name = accountName(reference) { Text(verbatim: name) } else { Text.shell("Unavailable") }
            }
        }
        private func accountName(_ reference: ScopedReference<AccountUnit>) -> String? {
            guard let book, reference.spaceID == book.spaceID,
                let unit = book.units.first(where: { $0.id == reference.id }),
                let account = book.accounts.first(where: { $0.id == unit.account.id })
            else { return nil }
            return account.name + " · " + unit.currency.code
        }
    }
#endif
