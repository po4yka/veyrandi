#if os(iOS) && DEBUG
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore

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

        static func built<T>(_ what: String, _ make: () throws -> T) -> T {
            do {
                return try make()
            } catch {
                preconditionFailure("\(what) fixture: \(error)")
            }
        }

        static var today: FinancialDate { built("today") { try day(2026, 9, 24) } }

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

        static func plan(_ plans: [SubscriptionPlan]) -> NativeSubscriptionPlan {
            built("subscription plan") {
                try NativeSubscriptionPlan.make(plans: plans, today: today, reportingCurrency: .eur)
            }
        }

        static var loaded: NativeSubscriptionPlan { plan(built("plans") { try plans() }) }
        static var incomplete: NativeSubscriptionPlan { plan(built("plans") { try plans(missingPrice: true) }) }

        static var share: NativeSubscriptionMonthShare? {
            guard let average = loaded.averageMonth else { preconditionFailure("average month fixture") }
            func quantity(_ amount: String) -> ExactQuantity? {
                (Money(exactly: amount, currency: .eur)).map { MoneyCalculations.quantity($0) }
            }
            return built("month share") {
                try NativeSubscriptionMonthShare.make(
                    averageMonth: average, spending: quantity("1378.22"), income: quantity("3410.00"),
                    month: day(2026, 9, 1))
            }
        }
    }
#endif
