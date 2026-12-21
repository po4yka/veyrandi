#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalyticsReportNotice: View {
        let report: NativeAnalyticsReport
        var category: NativeOverviewCategory?
        var showsShares = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale
        @State private var addingRate = false

        private var missingRates: DifferenceTotals.MissingRates? {
            guard let category else { return NativeDifferenceProjection.missingRates(report.missingRateRows) }
            return NativeDifferenceProjection.missingRates(
                report.missingRateRows.filter { ($0.expense || $0.refund) && $0.category?.id == category.categoryID })
        }

        var body: some View {
            if !hidden {
                if let missingRates {
                    VStack(alignment: .leading, spacing: 8) {
                        let sentence = DifferenceSentence.incomplete(missingRates)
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
                        NativeOverviewCurrencySheet(addRate: true, sources: missingRates.currencyCodes)
                    }
                }
                if category == nil, report.hasUndatedRecords {
                    caption("Some records have no date.")
                }
                if let category {
                    if category.complete && category.amount.value.isNegative {
                        caption("A category has more refunds than spending.")
                    }
                } else if showsShares {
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
