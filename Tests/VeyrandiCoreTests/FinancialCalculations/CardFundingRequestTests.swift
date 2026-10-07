import Testing
import VeyrandiCore

@Suite struct CardFundingRequestTests {
    private func request(_ fixture: CardFundingFixture, amount: String) throws -> CardFundingRequest {
        CardFundingRequest(
            binding: fixture.request.binding, allocation: fixture.request.allocation,
            actual: fixture.request.actual,
            adjustment: try .init(amount: Money(amount, currency: .usd), action: .purchase))
    }

    @Test func repeatedRequestsAreSeparatePartialReservesLimitedByTheActual() throws {
        let fixture = try CardFundingFixture()
        let part = try request(fixture, amount: "20")
        let first = try CardFundingEngine.accept(part, read: fixture.read, currentReadBasis: fixture.base.basis)
        // A retry against the stale read is rejected by the basis check.
        #expect(throws: DomainValidationError.conflict) {
            try CardFundingEngine.accept(part, read: fixture.read, currentReadBasis: first.funding.basis)
        }
        // An identical request on the fresh read is a second partial reserve while the actual has capacity.
        let second = try CardFundingEngine.accept(part, read: first, currentReadBasis: first.funding.basis)
        #expect(second.links.count == 2)
        // The actual is 40, so a third identical request would exceed it.
        #expect(throws: DomainValidationError.outOfRange("card actual reserve coverage")) {
            try CardFundingEngine.accept(part, read: second, currentReadBasis: second.funding.basis)
        }
    }
}
