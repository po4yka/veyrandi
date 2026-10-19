#if os(iOS) && DEBUG
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// Synthetic price terms for previews only. Today is 24 September 2026. Video streaming charges EUR 12.99
    /// until 21 November 2026 and EUR 15.99 from 22 November 2026 (one planned step). The three-step plan charges
    /// EUR 9.99 until 28 February 2026, EUR 12.99 from 1 March until 21 November 2026, and EUR 15.99 from
    /// 22 November 2026 (one planned step). The one-term plan (EUR 12.99) and the plan with mixed currencies (EUR
    /// 12.99, then USD 14.99) draw no chart.
    private enum PriceHistoryPreview {
        static let space = SpaceID()

        static func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
            try FinancialDate(year: year, month: month, day: day)
        }

        static var today: FinancialDate? { try? day(2026, 9, 24) }

        struct Term {
            let first: FinancialDate
            let last: FinancialDate
            let amount: String
            var currency = Currency.eur
        }

        /// A term from its first day, its last day, and its amount; days are `[year, month, day]`.
        static func term(_ first: [Int], _ last: [Int], _ amount: String, currency: Currency = .eur) throws -> Term {
            Term(
                first: try day(first[0], first[1], first[2]), last: try day(last[0], last[1], last[2]),
                amount: amount, currency: currency)
        }

        static func plan(_ terms: [Term]) throws -> SubscriptionPlan {
            let start = try day(2025, 1, 1)
            let end = try day(2027, 9, 30)
            let metadata = try RecordMetadata(spaceID: space, createdAt: Date(timeIntervalSince1970: 1_790_208_000))
            let recurrence = try RecurrenceTerms(
                metadata: metadata, effective: .init(start: start, end: end),
                settings: .init(schedule: .monthly(every: 1, day: 12), clock: .init(timeZoneIdentifier: "UTC")))
            let rule = try RecurrenceRule(
                metadata: metadata, name: "Video streaming", terms: [.init(spaceID: space, id: recurrence.id)])
            let subscription = try Subscription(
                metadata: metadata, name: "Video streaming", recurrence: .init(spaceID: space, id: rule.id))
            let priced = try terms.map { term in
                try SubscriptionTerms(
                    metadata: metadata, subscription: .init(spaceID: space, id: subscription.id),
                    effective: .init(start: term.first, end: term.last), currency: term.currency,
                    charge: .init(target: Money(term.amount, currency: term.currency)))
            }
            return try SubscriptionPlan(
                subscription: subscription, rule: rule, recurrences: [.init(terms: recurrence, anchor: start)],
                terms: priced, access: [], reportingCurrency: .eur, horizon: .init(start: start, end: end))
        }

        static var announced: SubscriptionPlan? {
            try? plan([
                term([2025, 1, 1], [2026, 11, 21], "12.99"),
                term([2026, 11, 22], [2027, 9, 30], "15.99"),
            ])
        }

        static var threeSteps: SubscriptionPlan? {
            try? plan([
                term([2025, 1, 1], [2026, 2, 28], "9.99"),
                term([2026, 3, 1], [2026, 11, 21], "12.99"),
                term([2026, 11, 22], [2027, 9, 30], "15.99"),
            ])
        }

        static var oneTerm: SubscriptionPlan? { try? plan([term([2025, 1, 1], [2027, 9, 30], "12.99")]) }

        static var mixed: SubscriptionPlan? {
            try? plan([
                term([2025, 1, 1], [2026, 11, 21], "12.99"),
                term([2026, 11, 22], [2027, 9, 30], "14.99", currency: .usd),
            ])
        }
    }

    private struct PriceHistoryPreviewHost: View {
        let plan: SubscriptionPlan?

        var body: some View {
            List {
                if let plan, let today = PriceHistoryPreview.today {
                    NativeSubscriptionPriceHistorySection(plan: plan, today: today)
                    Section { Text(verbatim: "Section end") }
                }
            }
        }
    }

    #Preview("Announced price rise") {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.announced)
    }

    #Preview("Three steps") {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.threeSteps)
    }

    #Preview("One term, no chart") {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.oneTerm)
    }

    #Preview("Mixed currencies, no chart") {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.mixed)
    }

    #Preview("Amounts hidden, no chart") {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.announced).environment(\.amountsHidden, true)
    }

    #Preview("Russian") {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.threeSteps)
            .environment(\.locale, Locale(identifier: "ru_RU"))
    }

    #Preview("Accessibility size") {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.announced)
            .environment(\.dynamicTypeSize, .accessibility3)
    }

    #Preview("iPad width", traits: .fixedLayout(width: 834, height: 400)) {
        PriceHistoryPreviewHost(plan: PriceHistoryPreview.announced)
    }
#endif
