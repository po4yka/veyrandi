#if os(iOS) && DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic subscriptions and records for the previews of the cost views. Today is 24 September 2026, so the plan
    /// window is October 2026 to September 2027. Music streaming charges EUR 9.99 on the 28th (119.88 in 12 months),
    /// Cloud storage EUR 2.99 on the 3rd (35.88), Domain renewal EUR 23.91 once, on 7 October, and Video streaming
    /// EUR 12.99 on the 22nd until 21 November and EUR 15.99 from 22 November (188.88). The plan is EUR 368.55 with 37
    /// charges: October is EUR 49.88 and every other month EUR 28.97, so the average month is EUR 30.7125. The share
    /// rows use EUR 1378.22 of spending and EUR 3410.00 of income.
    enum NativeSubscriptionCostPreviewFixture {
        static let space = SpaceID()
        private static let created = Date(timeIntervalSince1970: 1_790_208_000)

        struct Step {
            let first: FinancialDate
            let last: FinancialDate
            let amount: String?
        }

        static func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
            try FinancialDate(year: year, month: month, day: day)
        }

        static var today: FinancialDate? { try? day(2026, 9, 24) }

        private static func subscription(
            _ name: String, _ schedule: RecurrenceSchedule, anchor: FinancialDate, steps: [Step]
        ) throws -> SubscriptionPlan {
            let start = try day(2026, 9, 24)
            let end = try day(2027, 9, 30)
            let metadata = try RecordMetadata(spaceID: space, createdAt: created)
            let terms = try RecurrenceTerms(
                metadata: metadata, effective: .init(start: anchor, end: end),
                settings: .init(schedule: schedule, clock: .init(timeZoneIdentifier: "UTC")))
            let rule = try RecurrenceRule(
                metadata: metadata, name: name, terms: [.init(spaceID: space, id: terms.id)])
            let owner = try Subscription(metadata: metadata, name: name, recurrence: .init(spaceID: space, id: rule.id))
            let prices = try steps.map { step in
                try SubscriptionTerms(
                    metadata: metadata, subscription: .init(spaceID: space, id: owner.id),
                    effective: .init(start: step.first, end: step.last), currency: .eur,
                    charge: .init(target: step.amount.map { try Money($0, currency: .eur) }))
            }
            return try SubscriptionPlan(
                subscription: owner, rule: rule, recurrences: [.init(terms: terms, anchor: anchor)], terms: prices,
                access: [], reportingCurrency: .eur, horizon: .init(start: start, end: end))
        }

        private static func steady(_ amount: String?) throws -> [Step] {
            [Step(first: try day(2026, 9, 24), last: try day(2027, 9, 30), amount: amount)]
        }

        static func plans(missingPrice: Bool = false) throws -> [SubscriptionPlan] {
            [
                try subscription(
                    "Music streaming", .monthly(every: 1, day: 28), anchor: day(2026, 9, 28),
                    steps: steady(missingPrice ? nil : "9.99")),
                try subscription(
                    "Cloud storage", .monthly(every: 1, day: 3), anchor: day(2026, 10, 3), steps: steady("2.99")),
                try subscription(
                    "Domain renewal", .yearly(every: 1, month: 10, day: 7), anchor: day(2026, 10, 7),
                    steps: steady("23.91")),
                try subscription(
                    "Video streaming", .monthly(every: 1, day: 22), anchor: day(2026, 9, 24),
                    steps: [
                        Step(first: day(2026, 9, 24), last: day(2026, 11, 21), amount: "12.99"),
                        Step(first: day(2026, 11, 22), last: day(2027, 9, 30), amount: "15.99"),
                    ]),
            ]
        }

        static func plan(_ plans: [SubscriptionPlan]) -> NativeSubscriptionPlan? {
            guard let today else { return nil }
            return try? NativeSubscriptionPlan.make(plans: plans, today: today, reportingCurrency: .eur)
        }

        static var loaded: NativeSubscriptionPlan? { (try? plans()).flatMap(plan) }
        static var incomplete: NativeSubscriptionPlan? { (try? plans(missingPrice: true)).flatMap(plan) }

        /// The shares of the average month in EUR 1378.22 of spending and EUR 3410.00 of income. The average month is
        /// the exact EUR 30.7125 of `loaded`.
        static var share: NativeSubscriptionMonthShare? {
            guard let average = loaded?.averageMonth, let month = try? day(2026, 9, 1) else { return nil }
            func quantity(_ amount: String) -> ExactQuantity? {
                (try? Money(amount, currency: .eur)).map { MoneyCalculations.quantity($0) }
            }
            return try? NativeSubscriptionMonthShare.make(
                averageMonth: average, spending: quantity("1378.22"), income: quantity("3410.00"), month: month)
        }
    }
#endif
