#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeOverviewCashFlowList: View {
        @Environment(\.nativeOverviewRouteRoot) private var routeRoot
        let snapshot: NativeOverviewSnapshot
        @Environment(NativeLedgerSession.self) private var ledger
        @Figures private var figures

        var body: some View {
            LumenList {
                NativeOverviewCashFlowTotals(snapshot: snapshot)
                categoryRows
                NavigationLink(value: ledger.spaceID.overviewRoute(in: routeRoot, .periodRecords)) {
                    Text.shell("Show operations")
                }
            }
            .navigationTitle(Text.shell("Cash flow")).toolbarTitleDisplayMode(.inline)
        }

        private var categoryRows: some View {
            let life = figures.measure { NativeOverviewReadoutTime(snapshot, basis: $0) }?.categories()
            let ranked = life.flatMap { figures.breakdown(snapshot.categories, life: $0)?.groups }
            let groups =
                ranked?.map(\.category)
                ?? NativeOverviewProjection.chartCategoriesIfAvailable(snapshot.categories) ?? []
            return Section {
                ForEach(Array(groups.enumerated()), id: \.offset) { index, category in
                    NativeOverviewFlowSourceRow(
                        category: category,
                        time: ranked.flatMap {
                            figures.text(
                                FigureEntry(
                                    hours: $0[index].time.hours, money: category.amount.value, as: .level,
                                    estimated: category.isEstimated))
                        })
                }
            } header: {
                Text.shell("Categories").foregroundStyle(Lumen.secondaryInk)
            }
        }
    }
    struct NativeOverviewCashFlowTotals: View {
        let snapshot: NativeOverviewSnapshot
        @Figures private var figures
        private var complete: Bool { snapshot.report.value?.flowTotalsComplete == true }
        private var time: [(shown: String, spoken: String)]? { Self.time(snapshot, figures) }

        static func time(_ snapshot: NativeOverviewSnapshot, _ figures: FigureRenderer) -> [(
            shown: String, spoken: String
        )]? {
            guard snapshot.report.value?.flowTotalsComplete == true else { return nil }
            return figures.measure { NativeOverviewReadoutTime(snapshot, basis: $0) }?
                .month(figures, estimates: snapshot.readoutEstimates)
        }
        var body: some View {
            Group {
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                        estimated: snapshot.incomeEstimated, time: time?[1]
                    )
                } label: {
                    Text.shell("Income")
                }
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.netSpending) : nil,
                        estimated: snapshot.expenseEstimated, time: time?[0]
                    )
                } label: {
                    Text.shell("Expense")
                }
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.savings) : nil,
                        signed: true, estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.savings),
                        time: time?[3]
                    )
                } label: {
                    Text.shell("Difference")
                }
            }
        }
    }
#endif
