#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeEntryBudgetLine: View {
        let entry: NativeEntrySession
        let amounts: NativeEntryAmounts
        let rates: [ExchangeRateBasis]
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.locale) private var locale
        @State private var shown: (key: Key, outcome: NativeEntryBudgetOutcome?)?

        private struct Key: Hashable {
            let draft: NativeEntryDraft?
            let amounts: NativeEntryAmounts
            let basis: CalculationReadBasis?
            let today: FinancialDate?
            let rates: [ExchangeRateBasis]
        }

        private var key: Key {
            var draft = entry.draft
            draft?.note = ""
            return Key(
                draft: draft, amounts: amounts, basis: entry.ledger.financialRead?.basis,
                today: entry.ledger.financialDay(referenceDate), rates: rates)
        }

        var body: some View {
            let key = key
            let current = shown?.key == key
            Group {
                if let outcome = shown?.outcome, shown?.key.basis == key.basis {
                    Text(verbatim: text(outcome))
                        .padding(.vertical, 4)
                        .accessibilityLabel(Text(verbatim: text(outcome, spoken: true)))
                        .accessibilityIdentifier("native.entry.budgetLeft")
                        .opacity(current ? 1 : 0.4)
                        .accessibilityHidden(!current)
                } else {
                    Color.clear.frame(height: 0).accessibilityHidden(true)
                }
            }
            .font(Font.allo(.footnote)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
            .fixedSize(horizontal: false, vertical: true)
            .task(id: key) { await update(key) }
        }

        private func update(_ key: Key) async {
            guard let draft = key.draft, let read = entry.ledger.financialRead, read.basis == key.basis,
                let today = key.today
            else { shown = (key, nil); return }
            do { try await Task.sleep(for: .milliseconds(80)) } catch { return }
            let device = entry.ledger.deviceID
            let now = entry.ledger.now()
            let outcome: NativeEntryBudgetOutcome? = await offMainActor {
                do {
                    return try NativeEntryBudgetProjection(
                        read: read, today: today, rates: key.rates, deviceID: device, instant: now
                    ).evaluate(draft, amounts: key.amounts)
                } catch { return nil }
            }
            guard !Task.isCancelled else { return }
            shown = (key, outcome)
        }

        private func text(_ outcome: NativeEntryBudgetOutcome, spoken: Bool = false) -> String {
            if let over = outcome.over { return NativeBudgetPaceText.overBudget(over, locale: locale, spoken: spoken) }
            return NativeBudgetPaceText.left(outcome.remaining, until: outcome.end, locale: locale, spoken: spoken)
        }
    }
#endif
