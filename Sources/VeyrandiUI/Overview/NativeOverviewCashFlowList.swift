#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
            let groups = NativeOverviewProjection.chartCategoriesIfAvailable(snapshot.categories) ?? []
            let life = NativeOverviewReadoutTime(snapshot, basis: figures.basis)?.categories()
            return Section {
                ForEach(Array(groups.enumerated()), id: \.offset) { _, category in
                    NativeOverviewFlowSourceRow(
                        category: category,
                        time: life.flatMap {
                            figures.text(NativeFigure(.hours(category.hours(in: $0, among: groups)), as: .level))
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
            return NativeOverviewReadoutTime(snapshot, basis: figures.basis)?.month(figures)
        }
        var body: some View {
            Group {
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.income), time: time?[1]
                    )
                } label: {
                    Text.shell("Income")
                }
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.netSpending) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.netSpending), time: time?[0]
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
