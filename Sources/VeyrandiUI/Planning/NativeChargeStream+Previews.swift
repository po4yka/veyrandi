#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct ChargeStreamPreviewHost: View {
        let plan: () throws -> NativeSubscriptionPlan

        private func makeFixture() throws -> NativeSubscriptionStream? {
            try NativeSubscriptionStream.make(plan: plan())
        }

        var body: some View {
            NativePreviewFixture(makeFixture) { stream in
                if let stream {
                    List {
                        Section {
                            NativeChargeStream(
                                stream: stream, today: FinancialDate.ifValid(year: 2026, month: 9, day: 24))
                        } header: {
                            Text.shell("Charge stream")
                        }
                    }
                } else {
                    Text(verbatim: "The plan has no charge stream.")
                }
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
