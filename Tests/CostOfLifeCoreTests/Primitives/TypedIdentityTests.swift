import CostOfLifeCore
import Foundation
import Testing

struct TypedIdentityTests {
    @Test("Typed pointers distinguish target kinds and financial spaces")
    func scopedKinds() throws {
        let space = SpaceID()
        let rawID = UUID()
        let account = ScopedReference<Account>(spaceID: space, id: .init(rawID))
        let category = ScopedReference<CostOfLifeCore.Category>(spaceID: space, id: .init(rawID))
        let pointer = EntityPointer(account)
        #expect(pointer.matches(reference: account))
        #expect(pointer.isTarget(Account.self))
        #expect(!pointer.isTarget(CostOfLifeCore.Category.self))
        #expect(!pointer.matches(reference: category))
        #expect(throws: DomainValidationError.scopeMismatch) { try account.require(spaceID: SpaceID()) }
        #expect(throws: DomainValidationError.scopeMismatch) { try pointer.require(spaceID: SpaceID()) }
        #expect(throws: DomainValidationError.outOfRange("revision")) { try Revision(UInt64.max).advanced() }
        #expect(try Revision.initial.advanced() == Revision(1))
    }

    @Test("Money keeps decimal sums exact and rejects mixed denomination or entry precision")
    func exactMoney() throws {
        #expect(
            try Money("0.10", currency: .eur).adding(Money("0.20", currency: .eur)) == Money("0.30", currency: .eur))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try Money("10", currency: .eur).adding(Money("10", currency: .usd))
        }
        #expect(throws: DomainValidationError.precisionLoss) {
            try Money("1.001", currency: .eur).requireEntryPrecision()
        }
        #expect(throws: DomainValidationError.self) { try Money(.zero, currency: .eur).requireNonzero() }
    }
}
