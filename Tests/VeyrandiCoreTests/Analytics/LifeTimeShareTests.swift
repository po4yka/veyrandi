import Testing
import VeyrandiCore

struct LifeTimeShareTests {
    private let fixture: AnalyticsFixture
    private let estimate: LongevityEstimate

    init() throws {
        fixture = try AnalyticsFixture()
        estimate = try LongevityFixture.rangeEstimate()
    }

    private func time(_ cost: String, rate: String = "20") throws -> Result<LifeTimeEquivalent, LifeTimeGap> {
        try LifeTimeEngine.equivalent(
            of: fixture.money(cost), basis: .rate(fixture.money(rate)), on: fixture.day, rates: [])
    }

    @Test func largeCostIsARangeOfTheRemainingLifeTime() throws {
        let share = try LifeTimeShare.share(of: time("87660"), estimate: .success(estimate)).get()
        #expect(share.hours == (try fixture.rational("4383")))
        #expect(share.percent == (try ExactDecimal("1.0"))...(try ExactDecimal("1.7")))
    }

    @Test func netCostAfterALinkedRefundSetsTheShare() throws {
        let share = try LifeTimeShare.share(of: time("87640"), estimate: .success(estimate)).get()
        #expect(share.hours == (try fixture.rational("4382")))
    }

    @Test func smallCostShowsWorkTimeWithNoPercent() throws {
        let share = try LifeTimeShare.share(of: time("120"), estimate: .success(estimate)).get()
        #expect(share.hours == (try fixture.rational("6")))
        #expect(share.percent == nil)
    }

    @Test func shareBelowOneTenthPercentKeepsTwoDecimals() throws {
        let share = try LifeTimeShare.share(of: time("2000"), estimate: .success(estimate)).get()
        #expect(share.percent == (try ExactDecimal("0.02"))...(try ExactDecimal("0.04")))
    }

    @Test func upperBoundAtTheFloorKeepsThePercent() throws {
        let hours = try fixture.rational("26.298")
        let share = try LifeTimeShare(hours: hours, estimate: estimate)
        #expect(share.percent?.upperBound == (try ExactDecimal("0.01")))
    }

    @Test(arguments: ["0", "-5"])
    func earningBasisWithoutPositivePayGivesNoShare(rate: String) throws {
        let share = try LifeTimeShare.share(of: time("120", rate: rate), estimate: .success(estimate))
        #expect(share == .failure(.earningBasis(.noNetPay)))
    }

    @Test func missingEarningBasisGivesNoShare() throws {
        let none = try LifeTimeEngine.equivalent(of: fixture.money("120"), basis: nil, on: fixture.day, rates: [])
        #expect(try LifeTimeShare.share(of: none, estimate: .success(estimate)) == .failure(.earningBasis(.noBasis)))
    }

    @Test func incompatibleEarningBasisGivesNoShare() throws {
        let other = try LifeTimeEngine.equivalent(
            of: fixture.money("120"), basis: .rate(Money("20", currency: .eur)), on: fixture.day, rates: [])
        guard
            case .failure(.earningBasis(.missingQuote)) = try LifeTimeShare.share(
                of: other, estimate: .success(estimate))
        else {
            Issue.record("a pay currency with no quote must give no share")
            return
        }
    }

    @Test(arguments: [LongevityGap.noProfile, .unsupportedCountry, .ageOutsideTable])
    func unavailableEstimateKeepsTheWorkTimeAndGivesNoShare(gap: LongevityGap) throws {
        let equivalent = try time("120")
        #expect(try LifeTimeShare.share(of: equivalent, estimate: .failure(gap)) == .failure(.estimate(gap)))
        #expect(try equivalent.get().hours == fixture.rational("6"))
    }
}
