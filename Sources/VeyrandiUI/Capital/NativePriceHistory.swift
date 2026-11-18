#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Every manual price of the asset, newest first. The person chooses the price that values its holdings.
    struct NativePriceHistory: View {
        let asset: InvestmentAsset
        @Environment(\.nativeOverviewReferenceDate) private var referenceDate
        @Environment(NativeLedgerSession.self) private var ledger
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var failed = false

        private var quotes: [PriceObservation] {
            asset.quotes.filter(\.metadata.state.hasFinancialEffect).sorted {
                $0.basis.financialDate == $1.basis.financialDate
                    ? $0.basis.observedAt > $1.basis.observedAt : $0.basis.financialDate > $1.basis.financialDate
            }
        }

        @ViewBuilder var body: some View {
            if quotes.count > 1 {
                Section {
                    ForEach(quotes, id: \.id) { quote in
                        row(quote)
                        if quote.id != asset.selectedQuote?.id {
                            Button {
                                Task { await select(quote) }
                            } label: {
                                Text.shell("Use this price").frame(minHeight: 44)
                            }
                            .disabled(ledger.isSaving || ledger.isLoading || !asset.asset.metadata.state.isActive)
                            .accessibilityIdentifier("native.investment.price.use." + quote.id.rawValue.uuidString)
                        }
                    }
                    if failed {
                        Text.shell("Changes were not saved")
                            .accessibilityIdentifier("native.investment.price.useFailure")
                    }
                } header: {
                    Text.shell("Price history")
                }
            }
        }

        private func row(_ quote: PriceObservation) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    if let date = NativeFinancialDay.display(quote.basis.financialDate) {
                        Text(date, format: .dateTime.day().month().year().locale(locale))
                    }
                    Spacer(minLength: 8)
                    if hidden {
                        Text.shell("Amounts are hidden")
                    } else {
                        Text(verbatim: Localizer(locale: locale).capitalAmount(quote.basis.unitPrice)).monospacedDigit()
                    }
                }
                if quote.id == asset.selectedQuote?.id {
                    Text.shell("Selected unit price").font(.footnote.weight(.semibold))
                }
                if let day = NativeFinancialDay.current(referenceDate), asset.isStale(quote, asOf: day) {
                    Text.shell("This price is older than its freshness limit.").font(.footnote)
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.investment.price.row." + quote.id.rawValue.uuidString)
        }

        private func select(_ quote: PriceObservation) async {
            guard let read = ledger.financialRead else { failed = true; return }
            let instant = NativeFinancialDay.instant(referenceDate)
            do {
                let prepared = try NativeQuoteSelectionPreparation.prepare(
                    asset: asset.asset.id, quote: quote.id, read: read, deviceID: ledger.deviceID,
                    operationID: UUID(), at: instant)
                failed = await !ledger.commitOnce(prepared.command, expectedBasis: prepared.expectedBasis, at: instant)
            } catch {
                failed = true
            }
        }
    }
#endif
