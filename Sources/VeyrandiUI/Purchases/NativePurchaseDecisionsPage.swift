#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Purchase decisions: the waiting list, Worth it? reviews and return windows, Wallet payments to review,
    /// commitments, challenges, and patterns. Nothing here moves money; only a confirmed Wallet payment adds a
    /// record, through the normal entry path.
    struct NativePurchaseDecisionsPage: View {
        @Environment(\.nativePurchases) private var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @State private var checking = false
        @State private var commitment: NativeCommitmentRoute?

        var body: some View {
            List {
                if let purchases, purchases.loaded {
                    Section {
                        Button {
                            checking = true
                        } label: {
                            Text.shell("Check a purchase")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.purchases.check")
                    }
                    NativeWalletReviewSection(session: purchases)
                    NativeWaitingListSection(session: purchases)
                    NativePurchaseReviewSection(session: purchases)
                    NativeCommitmentsSection(session: purchases, editing: $commitment)
                    NativeChallengesSection(session: purchases)
                    Section {
                        NavigationLink {
                            NativePurchasePatternsPage(session: purchases)
                        } label: {
                            Text.shell("Spending patterns")
                        }
                        .accessibilityIdentifier("native.purchases.patterns")
                    }
                    if purchases.failed {
                        Text.shell("Could not save. Your last change was not kept. Try again.")
                            .accessibilityIdentifier("native.purchases.failed")
                    }
                } else if purchases?.failed == true {
                    Text.shell("Purchase decisions are unavailable.")
                } else {
                    ProgressView()
                }
            }
            .accessibilityIdentifier("native.purchases")
            .navigationTitle(Text.shell("Purchase decisions"))
            .toolbarTitleDisplayMode(.inline)
            .task { await purchases?.receiveWalletPayments() }
            .sheet(isPresented: $checking) {
                if let purchases { NativePurchaseCheckForm(session: purchases) }
            }
            .sheet(item: $commitment) { route in
                if let purchases { NativeCommitmentForm(session: purchases, original: route.commitment) }
            }
        }
    }
#endif
