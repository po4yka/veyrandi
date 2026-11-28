#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    struct NativeFundingSourceLabel: View {
        let source: FundingSource
        let book: LedgerBook?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        var body: some View {
            switch source {
            case .pool: Text.shell("Unassigned pool")
            case .accountUnit(let reference):
                if let name = accountName(reference) { Text(verbatim: name) } else { Text.shell("Unavailable") }
            }
        }
        private func accountName(_ reference: ScopedReference<AccountUnit>) -> String? {
            guard let book else { return nil }
            return NativeRecordedRead.value("funding source label") {
                try NativeAccountUnitLabel.text(for: reference, in: book, hidden: hidden, locale: locale)
            }
        }
    }
#endif
