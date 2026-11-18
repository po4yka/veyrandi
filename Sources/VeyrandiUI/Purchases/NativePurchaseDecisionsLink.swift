#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The Planning block of Purchase decisions: up to three open waits, the Not spent and Moved to goals figures
    /// (two estimates that are never added to each other or to Remaining), and the row that opens the hub with the
    /// count of Wallet payments to review.
    struct NativePurchaseDecisionsLink: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var route: ShellRoute {
            .purchaseDecisions(root: .planning, spaceID: ledger.spaceID.rawValue)
        }

        var body: some View {
            if let purchases {
                Section {
                    let waits = NativeWaitDecisions.open(purchases.book.waits)
                    if waits.isEmpty {
                        Text.shell("Nothing is waiting. Check a purchase before you buy.")
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("native.purchases.waiting.empty")
                    }
                    ForEach(waits.prefix(3)) { wait in
                        NavigationLink(value: route) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: wait.name)
                                    status(wait).font(.footnote).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(verbatim: text.money(wait.price)).monospacedDigit()
                            }
                        }
                        .accessibilityIdentifier("native.purchases.waiting.\(wait.id.uuidString)")
                    }
                    figures(purchases)
                    NavigationLink(value: route) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text.shell("Purchase decisions")
                            if pending > 0 {
                                Text.shell("Wallet payments to review: \(pending)").font(.caption)
                            }
                        }
                    }
                    .accessibilityIdentifier("native.purchases.open")
                } header: {
                    Text.shell("Waiting").foregroundStyle(Lumen.secondaryInk)
                }
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        @ViewBuilder private func figures(_ purchases: NativePurchaseSession) -> some View {
            if !hidden {
                if let totals = try? NativeWaitDecisions.notSpent(purchases.book.waits), !totals.isEmpty {
                    LabeledContent {
                        Text(verbatim: totals.map(text.money).formatted(.list(type: .and))).monospacedDigit()
                    } label: {
                        Text.shell("Not spent (estimate)")
                    }
                    .accessibilityIdentifier("native.purchases.waiting.notSpent")
                }
                if let book = ledger.book,
                    let moved = try? NativePurchaseReminders.moved(purchases.book.waits, ledger: book),
                    !moved.isEmpty
                {
                    LabeledContent {
                        Text(verbatim: moved.map(text.money).formatted(.list(type: .and))).monospacedDigit()
                    } label: {
                        Text.shell("Moved to goals")
                    }
                    .accessibilityIdentifier("native.purchases.waiting.moved")
                }
            }
        }

        private func status(_ wait: NativePurchaseWait) -> Text {
            if wait.status(at: Date()) == .readyToDecide { return Text.shell("Ready to decide") }
            let days = max(1, Int((wait.endsAt.timeIntervalSinceNow / 86_400).rounded(.up)))
            return Text.shell("\(days) days left")
        }

        private var pending: Int { purchases?.book.captures.filter { $0.state == .pending }.count ?? 0 }
    }
#endif
