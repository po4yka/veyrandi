#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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

        static func make(_ plans: [SubscriptionPlan]) -> NativeSubscriptionPlan? {
            guard let today = try? day(2026, 9, 24) else { return nil }
            return try? NativeSubscriptionPlan.make(plans: plans, today: today, reportingCurrency: .eur)
        }

        static var loaded: NativeSubscriptionPlan? { (try? three()).flatMap(make) }

        static var twoSubscriptions: NativeSubscriptionPlan? {
            (try? Array(three().prefix(2))).flatMap(make)
        }

        static var otherCurrency: NativeSubscriptionPlan? {
            guard
                let hosting = try? plan(
                    "Hosting", .monthly(every: 1, day: 7), anchor: day(2026, 10, 7), amount: "5.00", currency: .usd),
                let plans = try? three()
            else { return nil }
            return make(plans + [hosting])
        }

        static var onlyAnotherCurrency: NativeSubscriptionPlan? {
            guard
                let hosting = try? plan(
                    "Hosting", .monthly(every: 1, day: 7), anchor: day(2026, 10, 7), amount: "5.00", currency: .usd)
            else { return nil }
            return make([hosting])
        }

        static var incomplete: NativeSubscriptionPlan? { (try? three(missingPrice: true)).flatMap(make) }
        static var empty: NativeSubscriptionPlan? { make([]) }
    }

    private struct SubscriptionCostsPreviewHost: View {
        let plan: NativeSubscriptionPlan?
        var mode = NativeSubscriptionPlanMode.month
        var month: String?
        var pickedRow: Int?

        private var subscription: String? {
            pickedRow.flatMap { index in
                plan?.rows.indices.contains(index) == true ? plan?.rows[index].subscriptionID.rawValue.uuidString : nil
            }
        }

        var body: some View {
            NavigationStack {
                if let plan, let data = try? NativeSubscriptionCostsData(plan: plan, share: nil) {
                    NativeSubscriptionCostsContent(
                        data: data, scope: .init(root: .planning, spaceID: SubscriptionCostsPreview.space.rawValue),
                        mode: mode, month: month, subscription: subscription
                    )
                    .navigationTitle(Text.shell("Subscription costs")).toolbarTitleDisplayMode(.inline)
                } else {
                    Text(verbatim: "Preview fixture unavailable")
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
