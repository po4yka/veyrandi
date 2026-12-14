import Foundation
import Testing
import VeyrandiCore

struct SplitBillTests {
    func fixture(amounts: [String]) throws -> (SplitBill, [BillShare]) {
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        let bill = try SplitBill(
            metadata: metadata, name: "Dinner", actual: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            total: Money("100", currency: .eur))
        let shares = try amounts.map { value in
            try BillShare(
                metadata: metadata, bill: ScopedReference(spaceID: metadata.spaceID, id: bill.id),
                definition: BillShareDefinition(
                    participant: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
                    amount: Money(value, currency: .eur), personal: false))
        }
        return (bill, shares)
    }

    @Test func sharesReconcileWithoutCashEffect() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        #expect(try bill.reconciledShares(shares) == Money("100", currency: .eur))
    }

    @Test func excessiveSharesAreRejected() throws {
        let (bill, shares) = try fixture(amounts: ["60", "41"])
        #expect(throws: DomainValidationError.self) { try bill.reconciledShares(shares) }
    }
}

extension SplitBillTests {
    @Test func trashedShareCannotCompleteAnIncompletePartition() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        let removedMetadata = try RecordMetadata.fixture(
            spaceID: bill.metadata.spaceID, createdAt: bill.metadata.createdAt,
            state: .trashed(removedAt: bill.metadata.updatedAt))
        let removed = try BillShare(metadata: removedMetadata, bill: shares[1].bill, definition: shares[1].definition)
        #expect(throws: DomainValidationError.self) { try bill.reconciledShares([shares[0], removed]) }
    }
}

extension SplitBillTests {
    @Test func sharesBelowTheTotalAreRejected() throws {
        let (bill, shares) = try fixture(amounts: ["60", "39"])
        #expect(throws: DomainValidationError.invalidValue("bill shares total")) { try bill.reconciledShares(shares) }
    }

    @Test func noSharesAreRejectedAsUnderAllocation() throws {
        let (bill, _) = try fixture(amounts: [])
        #expect(throws: DomainValidationError.invalidValue("bill shares total")) { try bill.reconciledShares([]) }
    }

    @Test func twoEffectiveSharesOfOneParticipantAreRejected() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        let duplicate = try BillShare(
            metadata: shares[1].metadata, bill: shares[1].bill,
            definition: BillShareDefinition(
                participant: shares[0].participant, amount: shares[1].amount, personal: false))
        #expect(throws: DomainValidationError.duplicateIdentity) { try bill.reconciledShares([shares[0], duplicate]) }
    }

    @Test func removedShareOfTheSameParticipantDoesNotBlockAReplacement() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        let removedMetadata = try RecordMetadata.fixture(
            spaceID: bill.metadata.spaceID, createdAt: bill.metadata.createdAt,
            state: .trashed(removedAt: bill.metadata.updatedAt))
        let removed = try BillShare(
            metadata: removedMetadata, bill: shares[1].bill,
            definition: BillShareDefinition(
                participant: shares[0].participant, amount: shares[1].amount, personal: false))
        #expect(try bill.reconciledShares([shares[0], shares[1], removed]) == Money("100", currency: .eur))
    }

    @Test func shareOfAnotherBillIsRejected() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        let foreign = try BillShare(
            metadata: shares[1].metadata,
            bill: ScopedReference(spaceID: bill.metadata.spaceID, id: EntityID()),
            definition: shares[1].definition)
        #expect(throws: DomainValidationError.missingReference("split bill")) {
            try bill.reconciledShares([shares[0], foreign])
        }
    }

    @Test func shareOfAnotherSpaceIsRejected() throws {
        let (bill, shares) = try fixture(amounts: ["60"])
        let (_, foreign) = try fixture(amounts: ["40"])
        #expect(throws: DomainValidationError.scopeMismatch) { try bill.reconciledShares([shares[0], foreign[0]]) }
    }

    @Test func sameShareTwiceIsRejected() throws {
        let (bill, shares) = try fixture(amounts: ["60", "40"])
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try bill.reconciledShares([shares[0], shares[0], shares[1]])
        }
    }
}
