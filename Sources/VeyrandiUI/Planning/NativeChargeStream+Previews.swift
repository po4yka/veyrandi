#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication

    /// Synthetic plan of `NativeSubscriptionCostPreviewFixture`: Video streaming (EUR 188.88) goes up from EUR 12.99
    /// to EUR 15.99 on 22 November, and Music streaming (119.88), Cloud storage (35.88), and Domain renewal (23.91,
    /// one charge on 7 October) have no change. The streaming rows have 12 charges each.
    private struct ChargeStreamPreviewHost: View {
        let plan: NativeSubscriptionPlan?

        var body: some View {
            if let plan, let stream = try? NativeSubscriptionStream.make(plan: plan) {
                List {
                    Section {
                        NativeChargeStream(stream: stream)
                    } header: {
                        Text.shell("Charge stream")
                    }
                }
            } else {
                Text(verbatim: "Preview fixture unavailable")
            }
        }
    }

    #Preview("Loaded") {
        ChargeStreamPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded)
    }

    #Preview("Incomplete plan has no stream") {
        ChargeStreamPreviewHost(plan: NativeSubscriptionCostPreviewFixture.incomplete)
    }

    #Preview("Russian") {
        ChargeStreamPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded)
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        ChargeStreamPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 500)) {
        ChargeStreamPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded)
    }
#endif
