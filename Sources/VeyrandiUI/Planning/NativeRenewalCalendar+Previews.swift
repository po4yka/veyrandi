#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication

    /// Synthetic plan of `NativeSubscriptionCostPreviewFixture`: October is EUR 49.88 with four charges, every other
    /// month EUR 28.97 with three, and the average month is EUR 30.7125, so only October is bold. The largest charge
    /// is EUR 23.91, so a charge of at least EUR 14.346 has a large dot: the 23.91 charge and the 15.99 charges of
    /// Video streaming, while 12.99, 9.99, and 2.99 do not.
    private struct RenewalCalendarPreviewHost: View {
        let plan: NativeSubscriptionPlan?
        @State var selected: String?

        var body: some View {
            if let plan, let calendar = try? NativeSubscriptionCalendar.make(plan: plan) {
                List {
                    Section {
                        NativeRenewalCalendar(calendar: calendar, selected: selected) { key in
                            selected = key == selected ? nil : key
                        }
                    } header: {
                        Text.shell("Renewal calendar")
                    }
                }
            } else {
                Text(verbatim: "Preview fixture unavailable")
            }
        }
    }

    #Preview("Loaded") {
        RenewalCalendarPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded)
    }

    #Preview("October selected") {
        RenewalCalendarPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded, selected: "2026-10")
    }

    #Preview("Incomplete plan has no calendar") {
        RenewalCalendarPreviewHost(plan: NativeSubscriptionCostPreviewFixture.incomplete)
    }

    #Preview("Russian") {
        RenewalCalendarPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded, selected: "2026-10")
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        RenewalCalendarPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded, selected: "2026-10")
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 500)) {
        RenewalCalendarPreviewHost(plan: NativeSubscriptionCostPreviewFixture.loaded)
    }
#endif
