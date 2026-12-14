#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    private enum SubscriptionCostsPreview {
        static let space = SpaceID()

        static func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
            try FinancialDate(year: year, month: month, day: day)
        }

        static func plan(
            _ name: String, _ schedule: RecurrenceSchedule, anchor: FinancialDate, amount: String?,
            currency: Currency = .eur
        ) throws -> SubscriptionPlan {
            let today = try day(2026, 9, 24)
            let end = try day(2027, 9, 30)
            let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 1_790_208_000))
            let terms = try RecurrenceTerms(
                metadata: metadata, effective: .init(start: anchor, end: end),
                settings: .init(schedule: schedule, clock: .init(timeZoneIdentifier: "UTC")))
            let rule = try RecurrenceRule(
                metadata: metadata, name: name, terms: [.init(spaceID: space, id: terms.id)])
            let subscription = try Subscription(
                metadata: metadata, name: name, recurrence: .init(spaceID: space, id: rule.id))
            let price = try SubscriptionTerms(
                metadata: metadata, subscription: .init(spaceID: space, id: subscription.id),
                effective: .init(start: today, end: end), currency: currency,
                charge: .init(target: amount.map { try Money($0, currency: currency) }))
            return try SubscriptionPlan(
                subscription: subscription, rule: rule, recurrences: [.init(terms: terms, anchor: anchor)],
                terms: [price], access: [], reportingCurrency: .eur, horizon: .init(start: today, end: end))
        }

        static func three(missingPrice: Bool = false) throws -> [SubscriptionPlan] {
            [
                try plan(
                    "Music streaming", .monthly(every: 1, day: 28), anchor: day(2026, 9, 28),
                    amount: missingPrice ? nil : "9.99"),
                try plan("Cloud storage", .monthly(every: 1, day: 3), anchor: day(2026, 10, 3), amount: "2.99"),
                try plan(
                    "Domain renewal", .yearly(every: 1, month: 10, day: 7), anchor: day(2026, 10, 7), amount: "23.91"),
            ]
        }

        static func make(_ plans: [SubscriptionPlan]) throws -> NativeSubscriptionPlan {
            try NativeSubscriptionPlan.make(plans: plans, today: day(2026, 9, 24), reportingCurrency: .eur)
        }

        static func hosting() throws -> SubscriptionPlan {
            try plan(
                "Hosting", .monthly(every: 1, day: 7), anchor: day(2026, 10, 7), amount: "5.00", currency: .usd)
        }

        static func loaded() throws -> NativeSubscriptionPlan { try make(three()) }
        static func twoSubscriptions() throws -> NativeSubscriptionPlan { try make(Array(three().prefix(2))) }
        static func otherCurrency() throws -> NativeSubscriptionPlan { try make(three() + [hosting()]) }
        static func onlyAnotherCurrency() throws -> NativeSubscriptionPlan { try make([hosting()]) }
        static func incomplete() throws -> NativeSubscriptionPlan { try make(three(missingPrice: true)) }
        static func empty() throws -> NativeSubscriptionPlan { try make([]) }
    }

    private struct SubscriptionCostsPreviewHost: View {
        let plan: () throws -> NativeSubscriptionPlan
        var mode = NativeSubscriptionPlanMode.month
        var month: String?
        var pickedRow: Int?

        private func subscription(in plan: NativeSubscriptionPlan) -> String? {
            pickedRow.flatMap { index in
                plan.rows.indices.contains(index) ? plan.rows[index].subscriptionID.rawValue.uuidString : nil
            }
        }

        private func makeFixture() throws -> (plan: NativeSubscriptionPlan, data: NativeSubscriptionCostsData) {
            let built = try plan()
            return (
                plan: built,
                data: try NativeSubscriptionCostsData(
                    plan: built, share: nil, today: NativeSubscriptionCostPreviewFixture.today())
            )
        }

        var body: some View {
            NativePreviewFixture(makeFixture) { fixture in
                NavigationStack {
                    NativeSubscriptionCostsContent(
                        data: fixture.data,
                        scope: .init(root: .planning, spaceID: SubscriptionCostsPreview.space.rawValue),
                        mode: mode, month: month, subscription: subscription(in: fixture.plan)
                    )
                    .navigationTitle(Text.shell("Subscription costs")).toolbarTitleDisplayMode(.inline)
                }
            }
        }
    }

    #Preview("Loaded, by month") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded)
    }

    #Preview("October selected") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded, month: "2026-10")
    }

    #Preview("By subscription") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded, mode: .subscription)
    }

    #Preview("Subscription selected") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded, mode: .subscription, pickedRow: 1)
    }

    #Preview("Two subscriptions") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.twoSubscriptions, mode: .subscription)
    }

    #Preview("Another currency") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.otherCurrency)
    }

    #Preview("Only another currency") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.onlyAnotherCurrency)
    }

    #Preview("Incomplete") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.incomplete)
    }

    #Preview("Empty") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.empty)
    }

    #Preview("Amounts hidden") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded).environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded, month: "2026-10")
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded, month: "2026-10")
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 1100)) {
        SubscriptionCostsPreviewHost(plan: SubscriptionCostsPreview.loaded, mode: .subscription)
    }
#endif
