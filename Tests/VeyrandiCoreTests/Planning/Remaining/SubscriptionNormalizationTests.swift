import Testing
import VeyrandiCore

struct SubscriptionNormalizationTests {
    @Test func skippedSlotsAreNotCharges() throws {
        let ten = try Money("10.00", currency: .eur)
        let day31 = RecurrenceSchedule.monthly(every: 1, day: 31)
        #expect(
            try SubscriptionNormalization.yearly(ten, schedule: day31, missingDay: .skip)
                == Money("70.00", currency: .eur))
        #expect(try SubscriptionNormalization.yearly(ten, schedule: day31) == Money("120.00", currency: .eur))
        let leapDay = RecurrenceSchedule.yearly(every: 1, month: 2, day: 29)
        #expect(
            try SubscriptionNormalization.yearly(Money("400.00", currency: .eur), schedule: leapDay, missingDay: .skip)
                == Money("97.00", currency: .eur))
    }

    @Test func skippedSlotsFollowTheStrideFromTheAnchor() throws {
        let hundred = try Money("100.00", currency: .eur)
        let january = try FinancialDate(year: 2026, month: 1, day: 31)
        #expect(
            try SubscriptionNormalization.yearly(
                hundred, schedule: .monthly(every: 3, day: 31), missingDay: .skip, anchor: january)
                == Money("300.00", currency: .eur))
        #expect(
            try SubscriptionNormalization.monthly(
                hundred, schedule: .monthly(every: 3, day: 31), missingDay: .skip, anchor: january)
                == Money("25.00", currency: .eur))
        #expect(
            try SubscriptionNormalization.yearly(
                hundred, schedule: .monthly(every: 12, day: 31), missingDay: .skip, anchor: january)
                == Money("100.00", currency: .eur))
        #expect(
            try SubscriptionNormalization.yearly(
                hundred, schedule: .monthly(every: 12, day: 31), missingDay: .skip,
                anchor: FinancialDate(year: 2026, month: 4, day: 30))
                == Money("0.00", currency: .eur))
        #expect(
            try SubscriptionNormalization.yearly(
                Money("400.00", currency: .eur), schedule: .yearly(every: 4, month: 2, day: 29), missingDay: .skip,
                anchor: FinancialDate(year: 2028, month: 2, day: 29))
                == Money("97.00", currency: .eur))
        #expect(
            try SubscriptionNormalization.yearly(
                Money("400.00", currency: .eur), schedule: .yearly(every: 4, month: 2, day: 29), missingDay: .skip,
                anchor: FinancialDate(year: 2027, month: 3, day: 1))
                == Money("0.00", currency: .eur))
        #expect(
            try SubscriptionNormalization.yearly(hundred, schedule: .monthly(every: 3, day: 31), anchor: january)
                == Money("400.00", currency: .eur))
    }

    @Test func costEngineNormalizesASkippingQuarterlyScheduleFromItsAnchor() throws {
        let scenario = try Scenario(schedule: .monthly(every: 3, day: 31), missingDay: .skip)
        let expected = ExactRational(try ExactDecimal("30"))
        #expect(try scenario.evaluate()?.normalizedMonthly.target?.value == expected)
    }

    struct Row: Sendable, CustomTestStringConvertible {
        let name: String
        let schedule: RecurrenceSchedule
        let expected: String
        var testDescription: String { name }
    }

    static let rows: [Row] = [
        Row(name: "monthly every 1", schedule: .monthly(every: 1, day: 1), expected: "120"),
        Row(name: "monthly every 3", schedule: .monthly(every: 3, day: 1), expected: "40"),
        Row(name: "yearly every 1", schedule: .yearly(every: 1, month: 1, day: 1), expected: "10"),
        Row(name: "yearly every 2", schedule: .yearly(every: 2, month: 1, day: 1), expected: "5"),
        Row(name: "daily every 1", schedule: .daily(every: 1), expected: "3652.425"),
        Row(name: "daily every 4", schedule: .daily(every: 4), expected: "913.10625"),
        Row(name: "interval of 10 days", schedule: .interval(days: 10), expected: "365.2425"),
        Row(name: "weekly three weekdays", schedule: .weekly(every: 1, weekdays: [1, 3, 5]), expected: "1565.325"),
        Row(name: "weekly two weekdays every 2", schedule: .weekly(every: 2, weekdays: [1, 5]), expected: "521.775"),
        Row(
            name: "weekly all weekdays equals daily", schedule: .weekly(every: 1, weekdays: [1, 2, 3, 4, 5, 6, 7]),
            expected: "3652.425"),
    ]

    private struct Scenario {
        let finance: FinancialEngineFixture
        let subscription: Subscription
        let rule: RecurrenceRule
        let records: SubscriptionCostRecords
        let period: FinancialDateRange

        init(schedule: RecurrenceSchedule, missingDay: MissingDayPolicy = .lastValidDay) throws {
            finance = try FinancialEngineFixture()
            let space = finance.metadata.spaceID
            period = try FinancialDateRange(
                start: FinancialDate(year: 2026, month: 1, day: 1), end: FinancialDate(year: 2026, month: 12, day: 31))
            let terms = try RecurrenceTerms(
                metadata: finance.metadata, effective: period,
                settings: .init(
                    schedule: schedule, clock: .init(timeZoneIdentifier: "UTC"), missingDay: missingDay))
            rule = try RecurrenceRule(
                metadata: finance.metadata, name: "Rule", terms: [.init(spaceID: space, id: terms.id)])
            subscription = try Subscription(
                metadata: finance.metadata, name: "Service", recurrence: .init(spaceID: space, id: rule.id))
            let charge = try Money("120", currency: .usd)
            var records = SubscriptionCostRecords()
            records.recurrenceTerms = [.init(terms: terms, anchor: terms.effective.start)]
            records.terms.append(
                try SubscriptionTerms(
                    metadata: finance.metadata, subscription: .init(spaceID: space, id: subscription.id),
                    effective: period, currency: .usd, charge: EstimateRange(low: charge, target: charge, high: charge))
            )
            self.records = records
        }

        func evaluate(
            ledger: LedgerBook? = nil, records override: SubscriptionCostRecords? = nil
        ) throws -> SubscriptionCostCalculation? {
            let input = SubscriptionCostInput(
                subscription: subscription, rule: rule, period: period, ledger: ledger ?? finance.book,
                records: override ?? records)
            let context = try FinancialCalculationContext(
                basis: finance.basis, cutoff: finance.day, reportingCurrency: .usd)
            return try SubscriptionCostEngine.evaluate(input, context: context, current: finance.basis).value
        }
    }

    @Test(arguments: rows)
    func normalizesAChargeOf120ToTheMonthlyRateOfItsSchedule(row: Row) throws {
        let scenario = try Scenario(schedule: row.schedule)
        let calculation = try scenario.evaluate()
        let expected = ExactRational(try ExactDecimal(row.expected))
        #expect(calculation?.normalizedMonthly.low?.value == expected)
        #expect(calculation?.normalizedMonthly.target?.value == expected)
        #expect(calculation?.normalizedMonthly.high?.value == expected)
    }

    @Test func linkedChargeIsPositiveActualAndLinkedRefundReducesIt() throws {
        let scenario = try Scenario(schedule: .monthly(every: 1, day: 1))
        let finance = scenario.finance
        let space = finance.metadata.spaceID
        let refund = try EventComponent(
            metadata: finance.metadata, purpose: .refund, amount: Money("30", currency: .usd))
        let refundMovement = try AccountMovement(
            metadata: finance.metadata, component: .init(spaceID: space, id: refund.id), unit: finance.unit,
            amount: refund.amount)
        let refundEvent = try LedgerEvent(
            metadata: finance.metadata,
            dates: DateRoles(financialDate: finance.day, recordedAt: finance.metadata.createdAt),
            content: LedgerEventContent(components: [refund], movements: [refundMovement]))
        let charge = try finance.expense("100")
        let chargePart = try #require(charge.components.first)
        let ledger = try LedgerBook(
            spaceID: space, accounts: [finance.account], units: [finance.unit], openings: [finance.opening],
            events: [charge, refundEvent])
        func link(_ part: EventComponent, share: String) throws -> SubscriptionActualLink {
            try SubscriptionActualLink(
                metadata: finance.metadata, subscription: .init(spaceID: space, id: scenario.subscription.id),
                actual: .init(spaceID: space, id: part.id), share: Money(share, currency: .usd))
        }
        var records = scenario.records
        records.actualLinks = [try link(chargePart, share: "100")]
        let paid = try scenario.evaluate(ledger: ledger, records: records)
        #expect(paid?.actual.value == ExactRational(try ExactDecimal("100")))
        records.actualLinks.append(try link(refund, share: "30"))
        let net = try scenario.evaluate(ledger: ledger, records: records)
        #expect(net?.actual.value == ExactRational(try ExactDecimal("70")))
    }
}
