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
        @State private var sheet: NativePurchaseSheet?
        /// Settings opens only the commitments of the space.
        var commitmentsOnly = false

        var body: some View {
            List {
                if let purchases, purchases.loaded, commitmentsOnly {
                    NativeCommitmentsSection(session: purchases) { sheet = $0 }
                } else if let purchases, purchases.loaded {
                    Section {
                        Button {
                            sheet = .check
                        } label: {
                            Text.shell("Check a purchase")
                        }
                        .buttonStyle(.actionCapsule)
                        .accessibilityIdentifier("native.purchases.check")
                    }
                    NativeWalletReviewSection(session: purchases) { sheet = $0 }
                    NativeWaitingListSection(session: purchases) { sheet = $0 }
                    NativePurchaseReviewSection(session: purchases) { sheet = $0 }
                    NativeCommitmentsSection(session: purchases) { sheet = $0 }
                    NativeChallengesSection(session: purchases) { sheet = $0 }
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
            .navigationTitle(Text.shell(commitmentsOnly ? "Spending commitments" : "Purchase decisions"))
            .toolbarTitleDisplayMode(.inline)
            .task { await purchases?.receiveWalletPayments() }
            .sheet(item: $sheet) { sheet in
                if let purchases { content(sheet, session: purchases) }
            }
        }

        @ViewBuilder private func content(_ sheet: NativePurchaseSheet, session: NativePurchaseSession) -> some View {
            switch sheet {
            case .check: NativePurchaseCheckForm(session: session)
            case .addWait: NativeWaitForm(session: session)
            case .decide(let wait): NativeWaitDecisionSheet(session: session, wait: wait)
            case .review(let purchase): NativePurchaseReviewSheet(session: session, purchase: purchase)
            case .commitment(let commitment): NativeCommitmentForm(session: session, original: commitment)
            case .addChallenge: NativeChallengeForm(session: session)
            case .confirmWallet(let capture): NativeWalletConfirmSheet(session: session, capture: capture)
            }
        }
    }

    /// A sheet of the purchase decisions page. The List hosts all of them: on a Section a modifier applies to its
    /// header, rows, and footer, and the sheet closes itself; a row of a List can leave the visible range.
    enum NativePurchaseSheet: Identifiable {
        case check
        case addWait
        case decide(NativePurchaseWait)
        case review(NativeReviewablePurchase)
        case commitment(NativeSpendingCommitment?)
        case addChallenge
        case confirmWallet(NativeWalletCapture)

        var id: String {
            switch self {
            case .check: "check"
            case .addWait: "addWait"
            case .decide(let wait): "decide.\(wait.id)"
            case .review(let purchase): "review.\(purchase.id)"
            case .commitment(let commitment): "commitment.\(commitment.map { "\($0.id)" } ?? "new")"
            case .addChallenge: "addChallenge"
            case .confirmWallet(let capture): "confirmWallet.\(capture.id)"
            }
        }
    }
#endif
