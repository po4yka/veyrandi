#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Planning row that opens Purchase decisions, with the count of Wallet payments to review.
    struct NativePurchaseDecisionsLink: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePurchases) private var purchases

        private var route: ShellRoute {
            .purchaseDecisions(root: .planning, spaceID: ledger.spaceID.rawValue)
        }

        var body: some View {
            if purchases != nil {
                Section {
                    NavigationLink(value: route) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell("Purchase decisions")
                            if pending > 0 {
                                Text.shell("Wallet payments to review: \(pending)").font(.caption)
                            }
                        }
                    }
                    .accessibilityIdentifier("native.purchases.open")
                }
            }
        }

        private var pending: Int { purchases?.book.captures.filter { $0.state == .pending }.count ?? 0 }
    }
#endif
