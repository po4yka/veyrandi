#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication

    private typealias Fixture = NativeSubscriptionCostPreviewFixture

    private struct ChargeStreamPreviewHost: View {
        let plan: NativeSubscriptionPlan?

        var body: some View {
            if let plan,
                let stream = Fixture.built("stream", { try NativeSubscriptionStream.make(plan: plan) })
            {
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
