#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePurchaseDecisionsLink: View {
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePurchases) private var purchases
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
                            .foregroundStyle(Lumen.secondaryInk)
                            .accessibilityIdentifier("native.purchases.waiting.empty")
                    }
                    ForEach(waits.prefix(3)) { wait in
                        NavigationLink(value: route) {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(verbatim: wait.name)
                                    status(wait).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                                }
                                Spacer()
                                amount(wait.price)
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

        @PurchaseText private var text

        @ViewBuilder private func figures(_ purchases: NativePurchaseSession) -> some View {
            if !hidden {
                let totals = NativeWaitDecisions.notSpentIfAvailable(purchases.book.waits)
                if !totals.isEmpty {
                    LabeledContent {
                        notSpent(totals, purchases)
                    } label: {
                        Text.shell("Not spent (estimate)")
                    }
                    .accessibilityIdentifier("native.purchases.waiting.notSpent")
                }
                let moved = ledger.book.map {
                    NativePurchaseReminders.movedIfAvailable(purchases.book.waits, ledger: $0)
                }
                if let moved, !moved.isEmpty {
                    LabeledContent {
                        Text(verbatim: moved.map(text.money).formatted(.list(type: .and))).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Moved to goals")
                    }
                    .accessibilityIdentifier("native.purchases.waiting.moved")
                }
            }
        }

        @ViewBuilder private func notSpent(_ totals: [Money], _ purchases: NativePurchaseSession) -> some View {
            if let time = text.total(purchases.book.waits.filter { $0.outcome == .skipped }.map(\.price)) {
                Text(verbatim: time.shown).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                    .accessibilityLabel(Text(verbatim: time.spoken))
            } else {
                Text(verbatim: totals.map(text.money).formatted(.list(type: .and))).monospacedDigit()
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func amount(_ price: Money) -> some View {
            let value = text.amount(price)
            return Text(verbatim: value.shown).monospacedDigit().accessibilityLabel(Text(verbatim: value.spoken))
        }

        private func status(_ wait: NativePurchaseWait) -> Text {
            let now = ledger.now()
            if wait.status(at: now) == .readyToDecide { return Text.shell("Ready to decide") }
            return Text.shell("\(wait.daysLeft(at: now)) days left")
        }

        private var pending: Int { purchases?.book.captures.filter { $0.state == .pending }.count ?? 0 }
    }
#endif
