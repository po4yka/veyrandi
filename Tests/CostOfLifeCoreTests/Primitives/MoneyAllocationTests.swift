import CostOfLifeCore
import Foundation
import Testing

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
}
