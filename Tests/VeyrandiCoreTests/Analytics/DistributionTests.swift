import Testing
import VeyrandiCore

struct DistributionTests {
    @Test func weightedTiesRemainSeparateFromStrictBelow() throws {
        let fixture = try AnalyticsFixture()
        let observations = try ["10", "20", "20", "30"].map {
            try WeightedDistributionValue(value: fixture.rational($0), weight: .one)
        }
        let result = try EmpiricalDistribution(observations: observations).position(of: fixture.rational("20"))
        #expect(try result.below.lower == fixture.rational("0.25"))
        #expect(try result.equal?.lower == fixture.rational("0.5"))
        #expect(try result.above?.lower == fixture.rational("0.25"))
    }
    @Test func thresholdsRetainBandsWithoutInterpolationOrTails() throws {
        let fixture = try AnalyticsFixture()
        let distribution = try ThresholdDistribution(thresholds: [
            DistributionThreshold(
                value: fixture.rational("20000"),
                below: RationalInterval(
                    lower: fixture.rational("0.25"), upper: fixture.rational("0.25"))),
            DistributionThreshold(
                value: fixture.rational("100000"),
                below: RationalInterval(
                    lower: fixture.rational("0.5"), upper: fixture.rational("0.5"))),
        ])
        let result = try distribution.position(of: fixture.rational("60000"))
        #expect(try result?.below.lower == fixture.rational("0.25"))
        #expect(try result?.below.upper == fixture.rational("0.5"))
        #expect(result?.equal == nil)
        #expect(try distribution.position(of: fixture.rational("100001")) == nil)
    }

    @Test func repeatedThresholdsAndNegativeWealthRemainConservative() throws {
        let fixture = try AnalyticsFixture()
        let thresholds = try ["0.25", "0.5"].map {
            try DistributionThreshold(
                value: .zero,
                below: RationalInterval(lower: fixture.rational($0), upper: fixture.rational($0)))
        }
        let position = try ThresholdDistribution(thresholds: thresholds).position(of: .zero)
        #expect(try position?.below.lower == fixture.rational("0.25"))
        #expect(try position?.below.upper == fixture.rational("0.5"))
        let empirical = try EmpiricalDistribution(
            observations: ["-10", "0", "10"].map {
                try WeightedDistributionValue(value: fixture.rational($0), weight: .one)
            })
        let rank = try empirical.position(of: .zero)
        let total = try rank.below.lower.adding(#require(rank.equal).lower).adding(#require(rank.above).lower)
        #expect(total == .one)
    }

    @Test func negativeWeightsAndZeroTotalCannotBeAccepted() throws {
        let fixture = try AnalyticsFixture()
        #expect(throws: DomainValidationError.self) {
            try WeightedDistributionValue(value: .zero, weight: fixture.rational("-1"))
        }
        #expect(throws: DomainValidationError.self) {
            try EmpiricalDistribution(observations: [WeightedDistributionValue(value: .zero, weight: .zero)])
        }
    }

    func thresholds(
        _ fixture: AnalyticsFixture, _ points: [(String, String)], policy: DistributionTailPolicy
    ) throws -> ThresholdDistribution {
        try ThresholdDistribution(
            thresholds: points.map {
                try DistributionThreshold(
                    value: fixture.rational($0.0),
                    below: RationalInterval(lower: fixture.rational($0.1), upper: fixture.rational($0.1)))
            }, tailPolicy: policy)
    }

    @Test func oneSidedTailsAreBoundedOnlyWhenTheSourcePermitsThem() throws {
        let fixture = try AnalyticsFixture()
        let points = [("20000", "0.25"), ("100000", "0.5")]
        let permitted = try thresholds(fixture, points, policy: .sourcePermitsOneSidedBounds)
        let low = try #require(try permitted.position(of: fixture.rational("10000")))
        #expect(try low.below.lower == fixture.rational("0"))
        #expect(try low.below.upper == fixture.rational("0.25"))
        let high = try #require(try permitted.position(of: fixture.rational("150000")))
        #expect(try high.below.lower == fixture.rational("0.5"))
        #expect(try high.below.upper == fixture.rational("1"))
        let unavailable = try thresholds(fixture, points, policy: .unavailable)
        #expect(try unavailable.position(of: fixture.rational("10000")) == nil)
        #expect(try unavailable.position(of: fixture.rational("150000")) == nil)
    }

    @Test func aValueOnRepeatedThresholdsGetsTheWholeBand() throws {
        let fixture = try AnalyticsFixture()
        let distribution = try thresholds(
            fixture, [("10", "0.2"), ("20", "0.4"), ("20", "0.5"), ("30", "0.7")], policy: .unavailable)
        let position = try #require(try distribution.position(of: fixture.rational("20")))
        #expect(try position.below.lower == fixture.rational("0.4"))
        #expect(try position.below.upper == fixture.rational("0.5"))
        let between = try #require(try distribution.position(of: fixture.rational("25")))
        #expect(try between.below.lower == fixture.rational("0.5"))
        #expect(try between.below.upper == fixture.rational("0.7"))
    }
}
