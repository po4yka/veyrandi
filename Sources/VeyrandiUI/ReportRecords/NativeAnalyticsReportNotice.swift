#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeMissingRatesNotice: View {
        let rates: DifferenceTotals.MissingRates
        @Environment(\.locale) private var locale
        @State private var addingRate = false

        var body: some View {
            VStack(alignment: .leading, spacing: 8) {
                let sentence = DifferenceSentence.incomplete(rates)
                Text(verbatim: sentence.string(Localizer(locale: locale)))
                    .font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("native.analytics.missingRates")
                Button {
                    addingRate = true
                } label: {
                    Text.shell("Add rate")
                }
                .buttonStyle(.actionCapsule).accessibilityIdentifier("native.analytics.addRate")
                .nativeWriteControl()
            }
            .sheet(isPresented: $addingRate) {
                NativeOverviewCurrencySheet(addRate: true, sources: rates.currencyCodes)
            }
        }
    }

    struct NativeAnalyticsReportNotice: View {
        let report: NativeAnalyticsReport
        var showsShares = false
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden {
                if let missingRates = NativeDifferenceProjection.missingRates(report.missingRateRows) {
                    NativeMissingRatesNotice(rates: missingRates)
                }
                if report.hasUndatedRecords {
                    caption("Some records have no date.")
                }
                if showsShares {
                    if report.categories.contains(where: { $0.complete && $0.amount.value.isNegative }) {
                        caption("A category has more refunds than spending.")
                    } else if report.categories.count > 1, report.categories.allSatisfy(\.complete),
                        report.categories.contains(where: { $0.compactPercent == nil })
                    {
                        caption("Category shares are unavailable.")
                    }
                }
            }
        }

        private func caption(_ key: LocalizedStringKey) -> some View {
            Text.shell(key).font(Font.allo(.subheadline)).foregroundStyle(Lumen.secondaryInk)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("native.analytics.spectrum.caption")
        }
    }
#endif
