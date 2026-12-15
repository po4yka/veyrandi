#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private struct CostViewsPreviewHost: View {
        let plan: () throws -> NativeSubscriptionPlan
        var share: (() throws -> NativeSubscriptionMonthShare)?
        var selected: String?
        @State var excluded: Set<EntityID<Subscription>> = []

        private func makeFixture() throws -> NativeSubscriptionCostsData {
            try NativeSubscriptionCostsData(
                plan: plan(), share: share?(), today: NativeSubscriptionCostPreviewFixture.today())
        }

        var body: some View {
            NativePreviewFixture(makeFixture) { data in
                List {
                    NativeSubscriptionCostViews(
                        data: data, selectedMonth: selected, selectMonth: { _ in }, excluded: $excluded)
                }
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
