#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCashFlowDetail: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Figures private var figures
        @State private var motion = NativeOverviewChartMotion()

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(
                        verbatim: OverviewPresentation.scope(
                            OverviewPresentation.coveredPeriod(snapshot.query),
                            currency: snapshot.query.reportingCurrency,
                            time: NativeOverviewCashFlowTotals.time(snapshot, figures) != nil, locale: locale)
                    )
                    .font(Font.allo(.subheadline)).foregroundStyle(OverviewColors.secondaryLabel)
                    VStack(spacing: 12) { NativeOverviewCashFlowTotals(snapshot: snapshot) }.lumenCard()
                    if let month = snapshot.month, !hidden {
                        NativeOverviewMonthChangeLine(snapshot: snapshot, month: month).lumenCard()
                    }
                    NativeOverviewCashFlow(snapshot: snapshot, lead: false, showSummary: false, motion: motion)
                }
                .padding(20).frame(maxWidth: 1100).frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("native.overview.cashFlow.report")
            .lumenPage()
            .navigationTitle(Text.shell("Cash flow")).toolbarTitleDisplayMode(.inline)
        }
    }
#endif
