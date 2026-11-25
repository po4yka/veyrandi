#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A purchase on its record page: a question for each matching decision, the confirmed decision with its
    /// difference, and the "Worth it?" answer with the return date. A match is never proof, so nothing links until the
    /// person confirms it.
    struct NativeRecordPurchaseSection: View {
        let event: LedgerEvent
        @Binding var reviewing: NativeReviewablePurchase?
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.nativePurchases) private var purchases
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(\.nativeCurrencySession) private var currency
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if let purchases, purchases.loaded {
                ForEach(matches(purchases)) { match(purchases, $0) }
                confirmed(purchases)
                review(purchases)
            }
        }

        private var text: NativePurchaseText { .init(locale: locale, hidden: hidden) }

        private func matches(_ session: NativePurchaseSession) -> [NativePurchaseWait] {
            guard let book = ledger.book else { return [] }
            return (try? NativeWaitDecisions.matches(for: event.id, book: session.book, ledger: book)) ?? []
        }

        private func match(_ session: NativePurchaseSession, _ wait: NativePurchaseWait) -> some View {
            Section {
                Text.shell("Matches waiting item \(wait.name)")
                    .accessibilityIdentifier("native.transaction.match.\(wait.id.uuidString)")
                Button {
                    Task {
                        _ = await session.change(wait.id, life: life, ledger: ledger, referenceDate: referenceDate) {
                            try $0.decide(.bought(event: event.id), desire: nil, at: Date())
                        }
                    }
                } label: {
                    Text.shell("Confirm")
                }
                .disabled(session.isSaving)
                .accessibilityIdentifier("native.transaction.match.confirm")
                Button {
                    Task {
                        await session.update { book in
                            guard let index = book.waits.firstIndex(where: { $0.id == wait.id }) else { return }
                            book.waits[index].rejected.insert(event.id)
                        }
                    }
                } label: {
                    Text.shell("Not this")
                }
                .disabled(session.isSaving)
                .accessibilityIdentifier("native.transaction.match.reject")
            }
        }

        @ViewBuilder private func confirmed(_ session: NativePurchaseSession) -> some View {
            if let wait = NativeWaitDecisions.confirmed(event.id, in: session.book) {
                Section {
                    LabeledContent {
                        if !hidden, let actual = event.components.first?.amount,
                            let variance = try? NativeWaitDecisions.variance(wait, actual: actual)
                        {
                            Text(verbatim: text.signed(variance)).monospacedDigit().foregroundStyle(Lumen.secondaryInk)
                        }
                    } label: {
                        Text(verbatim: wait.name)
                        Text.shell("Difference from the last price")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.transaction.match.confirmed")
                }
            }
        }

        @ViewBuilder private func review(_ session: NativePurchaseSession) -> some View {
            if let book = ledger.book, let today = NativeFinancialDay.current(referenceDate),
                let purchase = try? NativePurchaseReviews.eligible(
                    ledger: book, book: session.book, reportingCurrency: currency?.value?.reportingCurrency,
                    rates: currency?.value?.activeRates ?? [], today: today
                ).first(where: { $0.event == event.id })
            {
                let stored = session.book.review(for: event.id)
                Section {
                    Button {
                        reviewing = purchase
                    } label: {
                        LabeledContent {
                            Text.shell(stored.answer?.label ?? "Not answered").foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Was it worth it?")
                        }
                    }
                    .accessibilityIdentifier("native.transaction.worthIt")
                    if let returnBy = stored.returnBy {
                        LabeledContent {
                            Text(verbatim: text.day(returnBy)).foregroundStyle(Lumen.secondaryInk)
                        } label: {
                            Text.shell("Return by")
                        }
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("native.transaction.returnBy")
                    }
                }
            }
        }
    }
#endif
