#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The linked position account and the net worth choice of a new holding.
    struct NativeInvestmentLinkFields: View {
        @Binding var input: NativeInvestmentInput
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Picker(selection: linkedAccount) {
                Text.shell("Not linked to an account").tag(Optional<String>.none)
                ForEach(accounts, id: \.id) { account in
                    Text(verbatim: hidden ? Localizer(locale: locale)("Account") : account.name)
                        .tag(Optional(account.id.rawValue.uuidString))
                }
            } label: {
                Text.shell("Linked position account")
            }
            .accessibilityIdentifier("native.investment.account")
            Toggle(isOn: $input.included) { Text.shell("Include in net worth") }
                .accessibilityIdentifier("native.investment.included")
        }

        private var accounts: [Account] {
            guard let book = ledger.book, book.spaceID == input.spaceID else { return [] }
            return book.accounts.filter { $0.metadata.state.isActive }
        }
        /// Trade cash of a linked holding must use this account.
        private var linkedAccount: Binding<String?> {
            .init(
                get: { input.account?.id.rawValue.uuidString },
                set: { value in
                    input.account = value.flatMap { value in
                        accounts.first { $0.id.rawValue.uuidString == value }.map {
                            .init(spaceID: input.spaceID, id: $0.id)
                        }
                    }
                })
        }
    }
#endif
