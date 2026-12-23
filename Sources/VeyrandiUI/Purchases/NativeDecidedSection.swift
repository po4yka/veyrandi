#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDecidedSection: View {
        let session: NativePurchaseSession
        let shown: [NativePurchaseWait]
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @PurchaseText private var text

        var body: some View {
            let decided = NativeWaitThreads.decided(session.book.waits, now: ledger.now())
            let notSpent = notSpent(session.book.waits)
            let moved = moved(session.book.waits)
            if !decided.isEmpty || notSpent != nil || moved != nil {
                Section {
                    if notSpent != nil || moved != nil {
                        NativeDecisionRow(spacing: 16) {
                            if let notSpent {
                                figure("Not spent (estimate)", notSpent, before: self.notSpent(shown))
                            }
                            if let moved { figure("Moved to goals", moved, before: self.moved(shown)) }
                        }
                        .padding(.vertical, 4)
                    }
                    ForEach(decided) { NativeWaitRow(wait: $0, now: ledger.now(), present: present) }
                } header: {
                    Text.shell("Decided")
                }
            }
        }

        private func figure(
            _ title: LocalizedStringKey, _ value: (shown: String, spoken: String),
            before: (shown: String, spoken: String)?
        ) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text.shell(title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: (before ?? value).shown)
                    .font(Font.allo(.title2, weight: .medium)).monospacedDigit()
                    .contentTransition(reduceMotion ? .opacity : .numericText())
                    .accessibilityLabel(Text(verbatim: value.spoken))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }

        private func notSpent(_ waits: [NativePurchaseWait]) -> (shown: String, spoken: String)? {
            guard !text.hidden else { return nil }
            let totals = NativeWaitDecisions.notSpentIfAvailable(waits)
            guard !totals.isEmpty else { return nil }
            return text.total(waits.filter { $0.outcome == .skipped }.map(\.price)) ?? list(totals)
        }

        private func moved(_ waits: [NativePurchaseWait]) -> (shown: String, spoken: String)? {
            guard !text.hidden, let book = ledger.book else { return nil }
            let moved = NativePurchaseReminders.movedIfAvailable(waits, ledger: book)
            return moved.isEmpty ? nil : list(moved)
        }

        private func list(_ amounts: [Money]) -> (shown: String, spoken: String) {
            let list = amounts.map(text.money).formatted(.list(type: .and).locale(text.locale))
            return (list, list)
        }
    }
#endif
