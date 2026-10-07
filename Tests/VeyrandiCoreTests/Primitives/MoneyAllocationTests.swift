import Foundation
import Testing
import VeyrandiCore

struct MoneyAllocationTests {
    @Test("Three proportional shares preserve every minor unit with stable ties")
    func allocatesResidualUnits() throws {
        let first = try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000001"))
        let second = try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000002"))
        let third = try #require(UUID(uuidString: "00000000-0000-0000-0000-000000000003"))
        let shares = try [third, first, second].map { try WeightedShare(recipientID: $0, weight: .one) }
        let allocation = try MoneyAllocator.allocate(Money("10", currency: .eur), shares: shares)
        #expect(allocation.map(\.amount) == (try ["3.33", "3.34", "3.33"].map { try Money($0, currency: .eur) }))
    }

    private func recipient(_ index: Int) throws -> UUID {
        let hex = String(index, radix: 16, uppercase: true)
        return try #require(
            UUID(uuidString: "00000000-0000-0000-0000-" + String(repeating: "0", count: 12 - hex.count) + hex))
    }

    @Test("Extreme weights allocate exactly instead of failing with precision loss")
    func extremeWeights() throws {
        // Weights 1 : 10^-21 : 10^18. Floors of 1000 units are 0, 0 and 999; the last unit has the largest remainder.
        let weights = ["1", "0.000000000000000000001", "1000000000000000000"]
        let shares = try weights.enumerated().map {
            try WeightedShare(recipientID: recipient($0.offset + 1), weight: ExactDecimal($0.element))
        }
        let allocation = try MoneyAllocator.allocate(Money("10", currency: .eur), shares: shares)
        #expect(allocation.map(\.recipientID) == shares.map(\.recipientID))
        #expect(allocation.map(\.amount) == (try ["0", "0", "10"].map { try Money($0, currency: .eur) }))
    }

    @Test("Equal remainders go to the lowest recipient IDs regardless of input order")
    func tiesFollowRecipientOrder() throws {
        var generator = SplitMix64(seed: 13)
        let recipients = try (0..<20).map { try recipient($0) }.shuffled(using: &generator)
        let shares = try recipients.map { try WeightedShare(recipientID: $0, weight: .one) }
        // 7 minor units over 20 equal weights: every floor is 0, and the 7 lowest IDs receive 0.01.
        let allocation = try MoneyAllocator.allocate(Money("0.07", currency: .eur), shares: shares)
        let rewarded = Set(allocation.filter { !$0.amount.isZero }.map(\.recipientID))
        #expect(rewarded == Set(try (0..<7).map { try recipient($0) }))
        let total = try allocation.reduce(ExactDecimal.zero) { try $0.adding($1.amount.amount) }
        #expect(total == (try ExactDecimal("0.07")))
    }
}
