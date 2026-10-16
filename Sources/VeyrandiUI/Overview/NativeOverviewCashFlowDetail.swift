#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCashFlowDetail: View {
        let snapshot: NativeOverviewSnapshot
        @Environment(\.locale) private var locale
        @State private var motion = NativeOverviewChartMotion()

        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(
                        verbatim: OverviewPresentation.period(
                            OverviewPresentation.coveredPeriod(snapshot.query), locale: locale)
                            + " · " + snapshot.query.reportingCurrency.code
                    )
                    .font(.subheadline).foregroundStyle(OverviewColors.secondaryLabel)
                    NativeOverviewCashFlowTotals(snapshot: snapshot)
                    NativeOverviewCashFlow(snapshot: snapshot, lead: false, showSummary: false, motion: motion)
                }
                .padding(20).frame(maxWidth: 1100).frame(maxWidth: .infinity)
            }
            .accessibilityIdentifier("native.overview.cashFlow.report")
            .navigationTitle(Text.shell("Cash flow")).toolbarTitleDisplayMode(.inline)
        }
    }
#endif
