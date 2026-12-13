#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct WhatIfPreviewHost: View {
        let plan: () throws -> NativeSubscriptionPlan
        var off: [String] = []

        var body: some View {
            NativePreviewFixture(plan) { plan in
                WhatIfPreviewContent(plan: plan, off: off)
            }
        }
    }

    private struct WhatIfPreviewContent: View {
        let plan: NativeSubscriptionPlan
        @State var excluded: Set<EntityID<Subscription>>

        init(plan: NativeSubscriptionPlan, off names: [String]) {
            self.plan = plan
            _excluded = State(initialValue: Set(plan.rows.filter { names.contains($0.name) }.map(\.subscriptionID)))
        }

        private func makeFixture() throws -> NativeSubscriptionWhatIf? {
            try NativeSubscriptionWhatIf.make(plan: plan, excluding: excluded)
        }

        var body: some View {
            NativePreviewFixture(makeFixture) { result in
                if let result {
                    List {
                        Section {
                            NativeSubscriptionWhatIfResult(
                                result: result, today: FinancialDate.ifValid(year: 2026, month: 9, day: 24))
                        } header: {
                            Text.shell("What if")
                        }
                        Section {
                            NativeSubscriptionWhatIfToggles(
                                rows: plan.rows, today: FinancialDate.ifValid(year: 2026, month: 9, day: 24),
                                excluded: $excluded)
                        } header: {
                            Text.shell("Turn a subscription off to see the plan without it.").textCase(nil)
                        }
                    }
                } else {
                    Text(verbatim: "The plan has no what-if result.")
                }
            }
        }
    }

    #Preview("Every switch on") {
        WhatIfPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded)
    }

    #Preview("Video streaming off") {
        WhatIfPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded, off: ["Video streaming"])
    }

    #Preview("Every switch off") {
        WhatIfPreviewHost(
            plan: NativeSubscriptionCostPreviewFixture.loaded,
            off: ["Video streaming", "Music streaming", "Cloud storage", "Domain renewal"])
    }

    #Preview("Russian") {
        WhatIfPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded, off: ["Music streaming"])
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        WhatIfPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded, off: ["Music streaming"])
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 600)) {
        WhatIfPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded, off: ["Music streaming"])
    }
#endif
