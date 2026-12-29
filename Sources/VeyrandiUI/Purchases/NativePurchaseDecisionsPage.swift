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
        @State private var weave: NativeWaitThreads?
        @Environment(\.nativeBookWritable) private var writable
        @Environment(\.scenePhase) private var scenePhase
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            LumenList {
                if let purchases, purchases.loaded {
                    if purchases.failed {
                        Text.shell("Could not save. Your last change was not kept. Try again.")
                            .accessibilityIdentifier("native.purchases.failed")
                    }
                    let weave = weave ?? NativeWaitThreads(waits: purchases.book.waits, now: ledger.now())
                    NativeWaitingListSection(session: purchases, weave: weave, still: still) { sheet = $0 }
                    NativeWalletReviewSection(session: purchases) { sheet = $0 }
                    NativePurchaseReviewSection(session: purchases) { sheet = $0 }
                    NativeDecidedSection(session: purchases, shown: weave.waits, still: still) { sheet = $0 }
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
                } else if purchases?.failed == true {
                    Text.shell("Purchase decisions are unavailable.")
                    Button {
                        Task {
                            await purchases?.load()
                            await purchases?.receiveWalletPayments()
                        }
                    } label: {
                        Text.shell("Retry")
                    }
                    .buttonStyle(.actionCapsule)
                } else {
                    LumenWaitRows()
                }
            }
            .accessibilityIdentifier("native.purchases")
            .navigationTitle(Text.shell("Purchase decisions"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                if purchases?.loaded == true, writable {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            sheet = .addWait
                        } label: {
                            Label {
                                Text.shell("Add to waiting list")
                            } icon: {
                                Image(systemName: "plus")
                            }
                        }
                        .accessibilityIdentifier("native.purchases.wait.add")
                    }
                }
            }
            .task(id: cue) { await settle() }
            .task { await purchases?.receiveWalletPayments() }
            .task(id: purchases?.loaded == true && ledger.book != nil) { openFocus() }
            .sheet(item: $sheet) { sheet in
                if let purchases { content(sheet, session: purchases) }
            }
        }

        private struct Cue: Equatable {
            let waits: [NativePurchaseWait]?
            let covered: Bool
        }

        private var cue: Cue {
            .init(
                waits: purchases?.loaded == true ? purchases?.book.waits : nil,
                covered: sheet != nil || scenePhase != .active)
        }

        private var still: Bool { reduceMotion || ProcessInfo.processInfo.isLowPowerModeEnabled }

        private func settle() async {
            let cue = cue
            guard let waits = cue.waits else { return }
            guard let shown = weave else {
                weave = NativeWaitThreads(waits: waits, now: ledger.now())
                return
            }
            guard !cue.covered, (try? await Task.sleep(for: Motion.long)) != nil else { return }
            let next = NativeWaitThreads(waits: waits, now: ledger.now(), after: shown)
            guard next != shown else { return }
            let quiet = next.waits == shown.waits || still && next.threads.isEmpty
            withAnimation(quiet ? nil : still ? Motion.settle(Motion.reduced) : Motion.lumen) {
                weave = next
            }
        }

        private func openFocus() {
            guard let focus, !focused, let purchases, purchases.loaded, let book = ledger.book,
                let today = ledger.financialDay(nil)
            else { return }
            focused = true
            switch focus {
            case .wait(let id):
                if let wait = purchases.book.waits.first(where: { $0.id == id }) { sheet = .decide(wait) }
            case .review(let event):
                let eligible = NativePurchaseReviews.eligibleIfAvailable(
                    ledger: book, book: purchases.book, reportingCurrency: currency?.value?.reportingCurrency,
                    rates: currency?.value?.activeRates ?? [], today: today)
                let purchase = eligible?.first { $0.event.rawValue == event }
                if let purchase { sheet = .review(purchase) }
            }
        }

        @ViewBuilder private func content(_ sheet: NativePurchaseSheet, session: NativePurchaseSession) -> some View {
            switch sheet {
            case .check: NativePurchaseCheckForm(session: session)
            case .addWait: NativeWaitForm(session: session)
            case .decide(let wait): NativeWaitDecisionSheet(session: session, wait: wait)
            case .review(let purchase): NativePurchaseReviewSheet(session: session, purchase: purchase)
            case .commitment(let commitment): NativeCommitmentForm(session: session, original: commitment)
            case .addChallenge: NativeChallengeForm(session: session, now: ledger.now())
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
