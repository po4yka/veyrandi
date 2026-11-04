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
        @State private var deciding: NativePurchaseWait?
        @State private var reviewing: NativeReviewablePurchase?
        @State private var confirming: NativeWalletCapture?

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
                    NativeWalletReviewSection(session: purchases, confirming: $confirming)
                    NativeWaitingListSection(session: purchases, deciding: $deciding)
                    NativePurchaseReviewSection(session: purchases, editing: $reviewing)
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
            .sheet(item: $deciding) { wait in
                if let purchases { NativeWaitDecisionSheet(session: purchases, wait: wait) }
            }
            .sheet(item: $reviewing) { purchase in
                if let purchases { NativePurchaseReviewSheet(session: purchases, purchase: purchase) }
            }
            .sheet(item: $confirming) { capture in
                if let purchases { NativeWalletConfirmSheet(session: purchases, capture: capture) }
            }
        }
    }
#endif
