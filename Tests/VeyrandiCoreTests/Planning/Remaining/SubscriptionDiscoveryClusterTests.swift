import Testing
import VeyrandiCore

/// Discovery review F431, G-planning-plans-subs-9, F699, F457 and F448: amount clusters, distinct dates,
/// month-end series and the edge cases of the cadence and the threshold.
struct SubscriptionDiscoveryClusterTests {
    @Test func oneLargeOneOffPurchaseDoesNotHideAMonthlySubscription() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        var monthly: Set<EntityID<EventComponent>> = []
        for month in 1...3 { monthly.insert(try scenario.charge("9.99", 2026, month, 5).id) }
        try scenario.charge("49.99", 2026, 2, 17)
        let candidates = try scenario.evaluate()
        let candidate = try #require(candidates.first)
        #expect(candidates.count == 1)
        #expect(candidate.pattern.cadence == .months(1))
        #expect(candidate.charges == monthly)
    }

    // F431: a one-off purchase of a similar size sits in the amount cluster; the cadence ignores it.
    @Test func midSizeOneOffPurchaseDoesNotHideAMonthlySubscription() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        var monthly: Set<EntityID<EventComponent>> = []
        for month in 1...4 { monthly.insert(try scenario.charge("9.99", 2026, month, 5).id) }
        try scenario.charge("25", 2026, 2, 17)
        let candidates = try scenario.evaluate()
        let candidate = try #require(candidates.first)
        #expect(candidates.count == 1)
        #expect(candidate.pattern.cadence == .months(1))
        #expect(candidate.charges == monthly)
    }

    @Test func oneOffPurchaseInTheMonthOfAChargeDoesNotHideTheSubscription() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        var monthly: Set<EntityID<EventComponent>> = []
        for month in 1...4 { monthly.insert(try scenario.charge("9.99", 2026, month, 5).id) }
        try scenario.charge("12", 2026, 3, 2)
        let candidate = try #require(try scenario.evaluate().first)
        #expect(candidate.pattern.cadence == .months(1))
        #expect(candidate.charges == monthly)
    }

    @Test func midSizeOneOffPurchaseDoesNotHideADailyStepSubscription() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        var weekly: Set<EntityID<EventComponent>> = []
        for day in [1, 8, 15, 22] { weekly.insert(try scenario.charge("5", 2026, 1, day).id) }
        try scenario.charge("9", 2026, 1, 10)
        let candidate = try #require(try scenario.evaluate().first)
        #expect(candidate.pattern.cadence == .days(7))
        #expect(candidate.charges == weekly)
    }

    @Test func irregularPurchasesWithACoincidentalTripleAreNoSubscription() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        for (month, day) in [(1, 1), (1, 8), (1, 15), (1, 20), (2, 3), (2, 27), (3, 10)] {
            try scenario.charge("4.5", 2026, month, day)
        }
        #expect(try scenario.evaluate().isEmpty)
    }

    @Test func unrelatedAmountsSevenDaysApartAreNoSubscription() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        try scenario.charge("5", 2026, 1, 1)
        try scenario.charge("50", 2026, 1, 8)
        try scenario.charge("500", 2026, 1, 15)
        #expect(try scenario.evaluate().isEmpty)
    }

    @Test func twoPricesOfOneMerchantWithTheSameCadenceKeepOnePattern() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        for month in 1...3 {
            try scenario.charge("9.99", 2026, month, 5)
            try scenario.charge("49.99", 2026, month, 20)
        }
        let candidates = try scenario.evaluate()
        let candidate = try #require(candidates.first)
        #expect(candidates.count == 1)
        #expect(candidate.charges.count == 6)
        #expect(candidate.chargeRange.low?.amount == (try ExactDecimal("9.99")))
        #expect(candidate.chargeRange.high?.amount == (try ExactDecimal("49.99")))
    }

    @Test func extraChargeOnTheSameDayStaysInTheMonthlyCandidate() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        for month in 1...4 { try scenario.charge("9.99", 2026, month, 5) }
        try scenario.charge("9.99", 2026, 3, 5)
        let candidate = try #require(try scenario.evaluate().first)
        #expect(candidate.pattern.cadence == .months(1))
        #expect(candidate.charges.count == 5)
    }

    @Test func threeChargesOnTwoDatesAreNoCadence() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        try scenario.charge("9.99", 2026, 1, 5)
        try scenario.charge("9.99", 2026, 1, 5)
        try scenario.charge("9.99", 2026, 2, 5)
        #expect(try scenario.evaluate().isEmpty)
    }

    @Test func monthEndSeriesStartingInAShortMonthIsMonthly() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        try scenario.charge("9.99", 2026, 2, 28)
        try scenario.charge("9.99", 2026, 3, 31)
        try scenario.charge("9.99", 2026, 4, 30)
        try scenario.charge("9.99", 2026, 5, 31)
        let candidate = try #require(try scenario.evaluate().first)
        #expect(candidate.pattern.cadence == .months(1))
    }

    @Test func monthEndSeriesStartingInALongMonthStaysMonthly() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        try scenario.charge("9.99", 2026, 1, 31)
        try scenario.charge("9.99", 2026, 2, 28)
        try scenario.charge("9.99", 2026, 3, 31)
        let candidate = try #require(try scenario.evaluate().first)
        #expect(candidate.pattern.cadence == .months(1))
    }

    @Test func aChargeOnAnotherShortDayBreaksTheMonthEndSeries() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        try scenario.charge("9.99", 2026, 1, 31)
        try scenario.charge("9.99", 2026, 2, 28)
        try scenario.charge("9.99", 2026, 3, 29)
        #expect(try scenario.evaluate().isEmpty)
    }

    @Test func evenCountMedianKeepsTheExactMidpointOfAnOddMinorDigitPair() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        for (month, amount) in ["9.99", "10.00", "10.01", "10.02"].enumerated() {
            try scenario.charge(amount, 2026, month + 1, 1)
        }
        let candidate = try #require(try scenario.evaluate().first)
        #expect(candidate.chargeRange.target?.amount == (try ExactDecimal("10.005")))
        #expect(candidate.uncertain)
    }

    @Test func yearlyDailyAndTwoMonthCadencesAreRecognized() throws {
        var yearly = try SubscriptionDiscoveryScenario()
        for year in 2024...2026 { try yearly.charge("99", year, 3, 1) }
        #expect(try yearly.evaluate().first?.pattern.cadence == .years(1))
        var biweekly = try SubscriptionDiscoveryScenario()
        try biweekly.charge("20", 2026, 1, 1)
        try biweekly.charge("20", 2026, 1, 15)
        try biweekly.charge("20", 2026, 1, 29)
        #expect(try biweekly.evaluate().first?.pattern.cadence == .days(14))
        var quarterly = try SubscriptionDiscoveryScenario()
        for month in [1, 4, 7] { try quarterly.charge("30", 2026, month, 10) }
        #expect(try quarterly.evaluate().first?.pattern.cadence == .months(3))
    }

    @Test func twoChargesAreNoCandidateAndThreeAre() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        try scenario.charge("9.99", 2026, 1, 5)
        try scenario.charge("9.99", 2026, 2, 5)
        #expect(try scenario.evaluate().isEmpty)
        try scenario.charge("9.99", 2026, 3, 5)
        #expect(try scenario.evaluate().count == 1)
    }

    @Test func chargesInTwoCurrenciesAreCountedPerCurrency() throws {
        var scenario = try SubscriptionDiscoveryScenario()
        try scenario.charge("9.99", 2026, 1, 5)
        try scenario.charge("9.99", 2026, 2, 5, currency: .eur)
        try scenario.charge("9.99", 2026, 3, 5)
        #expect(try scenario.evaluate().isEmpty)
        try scenario.charge("9.99", 2026, 2, 5)
        let candidate = try #require(try scenario.evaluate().first)
        #expect(candidate.pattern.currency == .usd)
        #expect(candidate.charges.count == 3)
    }
}
