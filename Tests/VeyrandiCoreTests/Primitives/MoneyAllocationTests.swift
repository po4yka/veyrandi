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

    private func allocate(_ amount: String, _ currency: Currency, ids: [Int], weights: [String]) throws -> [String] {
        let shares = try zip(ids, weights).map {
            try WeightedShare(recipientID: recipient($0), weight: ExactDecimal($1))
        }
        return try MoneyAllocator.allocate(Money(amount, currency: currency), shares: shares)
            .map(\.amount.amount.canonicalString)
    }

    @Test("A negative total allocates the absolute amount and keeps the sign")
    func negativeTotal() throws {
        // 1000 units over three equal weights: floors 333 each, one unit left for the lowest ID.
        #expect(try allocate("-10", .eur, ids: [3, 1, 2], weights: ["1", "1", "1"]) == ["-3.33", "-3.34", "-3.33"])
    }

    @Test("Zero decimals and three decimals split in whole minor units")
    func otherMinorUnits() throws {
        let yen = try Currency(code: "JPY")
        let dinar = try Currency(code: "KWD")
        #expect(try allocate("10", yen, ids: [1, 2, 3], weights: ["1", "1", "1"]) == ["4", "3", "3"])
        #expect(try allocate("1", dinar, ids: [1, 2, 3], weights: ["1", "1", "1"]) == ["0.334", "0.333", "0.333"])
        #expect(throws: DomainValidationError.precisionLoss) {
            try allocate("10.5", yen, ids: [1], weights: ["1"])
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try allocate("0.0001", dinar, ids: [1], weights: ["1"])
        }
    }

    @Test("Weighted shares use the largest remainder, then the lowest recipient ID")
    func weightedShares() throws {
        // 10 units at 1:2:3 are 1.67, 3.33 and 5: floors 1, 3, 5 and the spare unit goes to remainder 0.67.
        #expect(try allocate("0.10", .eur, ids: [1, 2, 3], weights: ["1", "2", "3"]) == ["0.02", "0.03", "0.05"])
        // 5 units at 1:1:2 are 1.25, 1.25 and 2.5: the spare unit goes to remainder 0.5.
        #expect(try allocate("0.05", .eur, ids: [1, 2, 3], weights: ["1", "1", "2"]) == ["0.01", "0.01", "0.03"])
        // 2 units at 1:1:2 are 0.5, 0.5 and 1: a tie between recipients 2 and 1, so recipient 1 wins.
        #expect(try allocate("0.02", .eur, ids: [2, 1, 3], weights: ["1", "1", "2"]) == ["0", "0.01", "0.01"])
        // Fractional weights scale the same way: 0.5 : 1.5 over 4 units is 1 : 3.
        #expect(try allocate("0.04", .eur, ids: [1, 2], weights: ["0.5", "1.5"]) == ["0.01", "0.03"])
    }

    @Test("A 37 digit total stays exact")
    func largeTotals() throws {
        let nines = String(repeating: "9", count: 35)
        #expect(
            try allocate(nines + ".99", .eur, ids: [1, 2, 3], weights: ["1", "1", "1"])
                == Array(repeating: String(repeating: "3", count: 35) + ".33", count: 3))
        // Units end in 98: each floor ends in ...332 with remainder 2/3, so recipients 1 and 2 get the spare units.
        let third = String(repeating: "3", count: 33)
        #expect(
            try allocate(nines + ".98", .eur, ids: [3, 2, 1], weights: ["1", "1", "1"])
                == [third + "33.32", third + "33.33", third + "33.33"])
    }

    @Test("An empty share list, a duplicate recipient and a zero weight fail")
    func invalidInput() throws {
        #expect(throws: DomainValidationError.invalidValue("empty allocation")) {
            try MoneyAllocator.allocate(Money("1", currency: .eur), shares: [])
        }
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try allocate("1", .eur, ids: [1, 1], weights: ["1", "1"])
        }
        #expect(throws: DomainValidationError.invalidValue("allocation weight")) {
            try WeightedShare(recipientID: recipient(1), weight: .zero)
        }
        #expect(throws: DomainValidationError.invalidValue("allocation weight")) {
            try WeightedShare(recipientID: recipient(1), weight: ExactDecimal("-1"))
        }
    }

    @Test("Seeded allocations conserve the total and stay within one unit of the exact share")
    func conservation() throws {
        var generator = SplitMix64(seed: 661)
        for _ in 0..<200 {
            let units = Int.random(in: 0...100_000, using: &generator)
            let weights = (0..<Int.random(in: 1...6, using: &generator)).map { _ in
                Int.random(in: 1...100, using: &generator)
            }
            let shares = try weights.enumerated().map {
                try WeightedShare(recipientID: recipient($0.offset), weight: ExactDecimal(integer: Int64($0.element)))
            }
            let total = try Money(ExactDecimal(integer: Int64(units)).divided(by: ExactDecimal("100")), currency: .eur)
            let result = try MoneyAllocator.allocate(total, shares: shares)
            #expect(try result.reduce(Money(.zero, currency: .eur)) { try $0.adding($1.amount) } == total)
            let weightTotal = weights.reduce(0, +)
            for (share, weight) in zip(result, weights) {
                let allocated = try #require(
                    Int(share.amount.amount.multiplied(by: ExactDecimal("100")).canonicalString))
                let floor = units * weight / weightTotal
                #expect(allocated == floor || allocated == floor + 1)
            }
        }
    }
}
