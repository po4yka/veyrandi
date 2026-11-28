#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeWaitingListSection: View {
        let session: NativePurchaseSession
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                Button {
                    present(.addWait)
                } label: {
                    Text.shell("Add to waiting list")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.purchases.wait.add").nativeWriteControl()
                ForEach(open) { wait in row(wait) }
                let totals = NativeWaitDecisions.notSpentIfAvailable(session.book.waits)
                if !hidden, !totals.isEmpty {
                    LabeledContent {
                        Text(verbatim: totals.map(text.money).formatted(.list(type: .and))).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Not spent (estimate)")
                    }
                }
                if let moved = movedToGoals {
                    LabeledContent {
                        Text(verbatim: moved.map(text.money).formatted(.list(type: .and))).monospacedDigit()
                            .foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Moved to goals")
                    }
                }
            } header: {
                Text.shell("Waiting list")
            } footer: {
                Text.shell("A wait asks you to decide later. Skipped prices are estimates, not savings.")
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private var movedToGoals: [Money]? {
            guard !hidden, let book = ledger.book else { return nil }
            let moved = NativePurchaseReminders.movedIfAvailable(session.book.waits, ledger: book)
            return moved.isEmpty ? nil : moved
        }

        private var open: [NativePurchaseWait] {
            let now = Date()
            return session.book.waits.filter { wait in
                wait.outcome == nil || (wait.decidedAt.map { now.timeIntervalSince($0) < 30 * 86_400 } ?? false)
            }
            .filter { $0.outcome != .removed }
            .sorted { ($0.outcome == nil ? 0 : 1, $0.endsAt) < ($1.outcome == nil ? 0 : 1, $1.endsAt) }
        }

        private func row(_ wait: NativePurchaseWait) -> some View {
            Button {
                present(.decide(wait))
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(verbatim: wait.name)
                        Spacer()
                        Text(verbatim: text.money(wait.price)).monospacedDigit()
                    }
                    status(wait).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
            }
            .accessibilityIdentifier("native.purchases.wait.\(wait.id.uuidString)")
        }

        private func status(_ wait: NativePurchaseWait) -> Text {
            switch wait.outcome {
            case .bought: Text.shell("Bought")
            case .skipped: Text.shell("Skipped")
            case .removed: Text.shell("Removed")
            case nil:
                if wait.status(at: Date()) == .readyToDecide {
                    Text.shell("Ready to decide")
                } else {
                    Text.shell("Waiting until \(text.instant(wait.endsAt))")
                }
            }
        }
    }
#endif
