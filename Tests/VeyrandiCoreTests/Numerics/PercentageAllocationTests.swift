import Testing
import VeyrandiCore

struct PercentageAllocationTests {
    @Test func equalSharesAssignTheRemainderInInputOrder() throws {
        let thirds = [ExactRational.one, .one, .one]
        let whole = try #require(try PercentageAllocation.allocate(thirds, scale: 0))
        let precise = try #require(try PercentageAllocation.allocate(thirds, scale: 2))
        #expect(whole.map(\.canonicalString) == ["34", "33", "33"])
        #expect(precise.map(\.canonicalString) == ["33.34", "33.33", "33.33"])
    }

    @Test(arguments: [-1, 1, 3])
    func unsupportedPrecisionDoesNotSilentlyUseHundredths(_ scale: Int) {
        #expect(throws: DomainValidationError.outOfRange("percentage scale")) {
            try PercentageAllocation.allocate([.one], scale: scale)
        }
    }
}
