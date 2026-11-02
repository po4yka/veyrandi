#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic plan of `NativeSubscriptionCostPreviewFixture`: EUR 368.55 in 12 months. Every switch is on at first.
    /// Turning Video streaming (EUR 188.88) off leaves EUR 179.67 and saves EUR 15.74 a month; turning Music streaming
    /// (EUR 119.88) off leaves EUR 248.67 and saves EUR 9.99 a month.
    private struct WhatIfPreviewHost: View {
        let plan: NativeSubscriptionPlan?
        /// The subscriptions whose switch is off.
        @State var excluded: Set<EntityID<Subscription>>

        init(plan: NativeSubscriptionPlan?, off names: [String] = []) {
            self.plan = plan
            _excluded = State(
                initialValue: Set(plan?.rows.filter { names.contains($0.name) }.map(\.subscriptionID) ?? []))
        }

        var body: some View {
            if let plan, let result = try? NativeSubscriptionWhatIf.make(plan: plan, excluding: excluded) {
                List {
                    Section {
                        NativeSubscriptionWhatIfResult(result: result)
                    } header: {
                        Text.shell("What if")
                    }
                    Section {
                        NativeSubscriptionWhatIfToggles(rows: plan.rows, excluded: $excluded)
                    } header: {
                        Text.shell("Turn a subscription off to see the plan without it.").textCase(nil)
                    }
                }
            } else {
                Text(verbatim: "Preview fixture unavailable")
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
