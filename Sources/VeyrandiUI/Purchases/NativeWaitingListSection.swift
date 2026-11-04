#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The waiting list (F-261, F-262): waits, ready decisions, and the not-spent estimate of skipped waits.
    struct NativeWaitingListSection: View {
        let session: NativePurchaseSession
        /// The page presents the sheet: a sheet on a section of a list reaches its header, rows, and footer, and they
        /// compete.
        @Binding var deciding: NativePurchaseWait?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @State private var adding = false

        var body: some View {
            Section {
                Button {
                    adding = true
                } label: {
                    Text.shell("Add to waiting list")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.purchases.wait.add")
                // On the row, not the Section: a Section applies a modifier to its header, rows, and footer, and the
                // sheet then closes itself.
                .sheet(isPresented: $adding) { NativeWaitForm(session: session) }
                ForEach(open) { wait in row(wait) }
                if !hidden, let totals = try? NativeWaitDecisions.notSpent(session.book.waits), !totals.isEmpty {
                    LabeledContent {
                        Text(verbatim: totals.map(text.money).formatted(.list(type: .and))).monospacedDigit()
                    } label: {
                        Text.shell("Not spent (estimate)")
                    }
                }
                if let moved = movedToGoals {
                    LabeledContent {
                        Text(verbatim: moved.map(text.money).formatted(.list(type: .and))).monospacedDigit()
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

        /// Waits that are open or decided in the last 30 days, open ones first.
        private var movedToGoals: [Money]? {
            guard !hidden, let book = ledger.book,
                let moved = try? NativePurchaseReminders.moved(session.book.waits, ledger: book), !moved.isEmpty
            else { return nil }
            return moved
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
                deciding = wait
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    HStack {
                        Text(verbatim: wait.name)
                        Spacer()
                        Text(verbatim: text.money(wait.price)).monospacedDigit()
                    }
                    status(wait).font(.footnote).foregroundStyle(.secondary)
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
