#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private struct RenewalCalendarPreviewHost: View {
        let plan: () throws -> NativeSubscriptionPlan
        @State var selected: String?

        private func makeFixture() throws -> NativeSubscriptionCalendar? {
            try NativeSubscriptionCalendar.make(plan: plan())
        }

        var body: some View {
            NativePreviewFixture(makeFixture) { calendar in
                if let calendar {
                    List {
                        Section {
                            NativeRenewalCalendar(
                                calendar: calendar, selected: selected,
                                today: FinancialDate.ifValid(year: 2026, month: 9, day: 24)
                            ) { key in
                                selected = key == selected ? nil : key
                            }
                        } header: {
                            Text.shell("Renewal calendar")
                        }
                    }
                } else {
                    Text(verbatim: "The plan has no renewal calendar.")
                }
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
