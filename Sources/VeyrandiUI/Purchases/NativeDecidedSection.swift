#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeDecidedSection: View {
        private typealias Figure = (shown: String, spoken: String, single: Bool)

        let session: NativePurchaseSession
        let shown: [NativePurchaseWait]
        let still: Bool
        let present: (NativePurchaseSheet) -> Void
        @Environment(NativeLedgerSession.self) private var ledger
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
            _ title: LocalizedStringKey, _ value: Figure, before: Figure?
        ) -> some View {
            let shown = before ?? value
            return VStack(alignment: .leading, spacing: 2) {
                Text.shell(title).font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                Text(verbatim: shown.shown)
                    .font(Font.allo(.title2, weight: .medium)).monospacedDigit()
                    .lineLimit(shown.single ? 1 : nil)
                    .minimumScaleFactor(shown.single ? 0.1 : 1)
                    .contentTransition(still ? .opacity : .numericText())
                    .accessibilityLabel(Text(verbatim: value.spoken))
                Text.shell("All time").font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }

        private func notSpent(_ waits: [NativePurchaseWait]) -> Figure? {
            guard !text.hidden else { return nil }
            let totals = NativeWaitDecisions.notSpentIfAvailable(waits)
            guard !totals.isEmpty else { return nil }
            guard let total = text.total(waits.filter { $0.outcome == .skipped }.map(\.price)) else {
                return list(totals)
            }
            return (total.shown, total.spoken, true)
        }

        private func moved(_ waits: [NativePurchaseWait]) -> Figure? {
            guard !text.hidden, let book = ledger.book else { return nil }
            let moved = NativePurchaseReminders.movedIfAvailable(waits, ledger: book)
            return moved.isEmpty ? nil : list(moved)
        }

        private func list(_ amounts: [Money]) -> Figure {
            let list = amounts.map(text.money).formatted(.list(type: .and).locale(text.locale))
            return (list, list, amounts.count == 1)
        }
    }
#endif
