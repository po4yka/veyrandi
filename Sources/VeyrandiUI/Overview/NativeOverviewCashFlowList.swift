#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewCashFlowList: View {
        let snapshot: NativeOverviewSnapshot

        var body: some View {
            List {
                NativeOverviewCashFlowTotals(snapshot: snapshot)
                categoryRows
                NavigationLink {
                    NativeOverviewSourceRecords(
                        eventIDs: Set(snapshot.report.value?.rows.map(\.event.id) ?? []), title: "Operations"
                    )
                } label: {
                    Text.shell("Show operations")
                }
            }
            .navigationTitle(Text.shell("Cash flow")).toolbarTitleDisplayMode(.inline)
        }

        private var categoryRows: some View {
            let groups = (try? NativeOverviewProjection.chartCategories(snapshot.categories)) ?? []
            return Section {
                ForEach(Array(groups.enumerated()), id: \.offset) { _, category in
                    NativeOverviewFlowSourceRow(category: category)
                }
            } header: {
                Text.shell("Categories")
            }
        }
    }
    struct NativeOverviewCashFlowTotals: View {
        let snapshot: NativeOverviewSnapshot
        private var complete: Bool { snapshot.report.value?.flowTotalsComplete == true }
        var body: some View {
            Group {
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.income) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.income)
                    )
                } label: {
                    Text.shell("Income")
                }
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.netSpending) : nil,
                        estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.netSpending)
                    )
                } label: {
                    Text.shell("Expense")
                }
                LabeledContent {
                    OverviewAmount(
                        money: complete ? OverviewPresentation.money(snapshot.report.value?.totals.savings) : nil,
                        signed: true, estimated: snapshot.overviewEstimate(snapshot.report.value?.totals.savings)
                    )
                } label: {
                    Text.shell("Difference")
                }
            }
        }
    }
#endif
