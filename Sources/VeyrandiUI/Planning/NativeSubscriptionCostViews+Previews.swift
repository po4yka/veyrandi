#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The sections of the cost views on the page, from `NativeSubscriptionCostPreviewFixture`: the plan is EUR 368.55,
    /// the average month EUR 30.7125, and the share of the month is 2 percent of EUR 1378.22 of spending and 1 percent
    /// of EUR 3410.00 of income. The incomplete plan leaves one price out and shows none of the views.
    private struct CostViewsPreviewHost: View {
        let plan: NativeSubscriptionPlan?
        var share: NativeSubscriptionMonthShare?
        var selected: String?
        @State var excluded: Set<EntityID<Subscription>> = []

        var body: some View {
            if let plan, let data = try? NativeSubscriptionCostsData(plan: plan, share: share) {
                List {
                    NativeSubscriptionCostViews(
                        data: data, selectedMonth: selected, selectMonth: { _ in }, excluded: $excluded)
                }
            } else {
                Text(verbatim: "Preview fixture unavailable")
            }
        }
    }

    private typealias Fixture = NativeSubscriptionCostPreviewFixture

    #Preview("Loaded") {
        CostViewsPreviewHost(plan: Fixture.loaded, share: Fixture.share)
    }

    #Preview("Without the share") {
        CostViewsPreviewHost(plan: Fixture.loaded)
    }

    #Preview("Incomplete plan") {
        CostViewsPreviewHost(plan: Fixture.incomplete)
    }

    #Preview("Amounts hidden") {
        CostViewsPreviewHost(plan: Fixture.loaded, share: Fixture.share).environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        CostViewsPreviewHost(plan: Fixture.loaded, share: Fixture.share, selected: "2026-10")
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        CostViewsPreviewHost(plan: Fixture.loaded, share: Fixture.share)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 1400)) {
        CostViewsPreviewHost(plan: Fixture.loaded, share: Fixture.share)
    }
#endif
