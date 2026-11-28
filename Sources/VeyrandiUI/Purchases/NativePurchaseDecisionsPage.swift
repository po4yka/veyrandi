#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePurchaseDecisionsPage: View {
        var focus: PurchaseFocus?
        @Environment(\.nativePurchases) private var purchases
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativeCurrencySession) private var currency
        @State private var sheet: NativePurchaseSheet?
        @State private var focused = false

        var body: some View {
            LumenList {
                if let purchases, purchases.loaded {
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
                        NavigationLink {
                            NativeShortcutsRecipePage()
                        } label: {
                            Text.shell("Shortcuts and Wallet")
                        }
                        .accessibilityIdentifier("native.purchases.shortcuts.open")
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
            .task(id: purchases?.loaded == true && ledger.book != nil) { openFocus() }
            .sheet(item: $sheet) { sheet in
                if let purchases { content(sheet, session: purchases) }
            }
        }

        private func openFocus() {
            guard let focus, !focused, let purchases, purchases.loaded, let book = ledger.book,
                let today = NativeFinancialDay.current(nil)
            else { return }
            focused = true
            switch focus {
            case .wait(let id):
                if let wait = purchases.book.waits.first(where: { $0.id == id }) { sheet = .decide(wait) }
            case .review(let event):
                do {
                    let eligible = try NativePurchaseReviews.eligible(
                        ledger: book, book: purchases.book, reportingCurrency: currency?.value?.reportingCurrency,
                        rates: currency?.value?.activeRates ?? [], today: today)
                    if let purchase = eligible.first(where: { $0.event.rawValue == event }) {
                        sheet = .review(purchase)
                    }
                } catch {
                    NativeFailureLog.record("purchase review focus", error)
                }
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
