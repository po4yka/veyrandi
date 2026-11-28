#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication

    private typealias Fixture = NativeSubscriptionCostPreviewFixture

    private struct RenewalCalendarPreviewHost: View {
        let plan: NativeSubscriptionPlan?
        @State var selected: String?

        var body: some View {
            if let plan,
                let calendar = Fixture.built("calendar", { try NativeSubscriptionCalendar.make(plan: plan) })
            {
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
