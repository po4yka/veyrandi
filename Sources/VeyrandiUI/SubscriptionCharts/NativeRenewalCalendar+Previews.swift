#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    private typealias Fixture = NativeSubscriptionCostPreviewFixture

    private struct RenewalCalendarPreviewHost: View {
        let plan: () throws -> NativeSubscriptionPlan
        @State var selected: String?
        var focused = false
        var turnedOff = false

        private struct Loaded {
            let data: NativeSubscriptionCostsData
            let calendar: NativeSubscriptionCalendar?
        }

        private func makeFixture() throws -> Loaded {
            let data = try NativeSubscriptionCostsData(plan: plan(), share: nil, today: Fixture.today())
            return Loaded(
                data: data, calendar: try NativeSubscriptionCalendar.make(plan: data.plan.without(excluded(data.plan))))
        }

        private func excluded(_ plan: NativeSubscriptionPlan) -> Set<EntityID<Subscription>> {
            turnedOff ? Set(plan.rows.prefix(1).map(\.id)) : []
        }

        var body: some View {
            NativePreviewFixture(makeFixture) { fixture in
                if let calendar = fixture.calendar {
                    List {
                        Section {
                            NativeRenewalCalendar(
                                calendar: calendar, clusters: fixture.data.clusters, selected: selected,
                                focus: focused ? fixture.data.plan.rows.first : nil,
                                excluded: excluded(fixture.data.plan), today: fixture.data.today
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
        RenewalCalendarPreviewHost(plan: Fixture.loaded)
    }

    #Preview("October selected") {
        RenewalCalendarPreviewHost(plan: Fixture.loaded, selected: "2026-10")
    }

    #Preview("One subscription in focus") {
        RenewalCalendarPreviewHost(plan: Fixture.loaded, focused: true)
    }

    #Preview("One subscription off") {
        RenewalCalendarPreviewHost(plan: Fixture.loaded, turnedOff: true)
    }

    #Preview("One subscription") {
        RenewalCalendarPreviewHost(plan: Fixture.single)
    }

    #Preview("Many subscriptions") {
        RenewalCalendarPreviewHost(plan: Fixture.many)
    }

    #Preview("Large yearly charge") {
        RenewalCalendarPreviewHost(plan: Fixture.largeYearly)
    }

    #Preview("Incomplete plan has no calendar") {
        RenewalCalendarPreviewHost(plan: Fixture.incomplete)
    }

    #Preview("Russian") {
        RenewalCalendarPreviewHost(plan: Fixture.loaded, selected: "2026-10")
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        RenewalCalendarPreviewHost(plan: Fixture.loaded, selected: "2026-10")
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 500)) {
        RenewalCalendarPreviewHost(plan: Fixture.loaded)
    }
#endif
