import CostOfLifeCore
import Testing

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

}
