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

    /// A second card with its own repayment reserve that already holds 40 USD.
    private func withSecondCardReserve(_ fixture: CardFundingFixture) throws -> (
        records: FundingRecords, bindings: [CardReserveBinding], reserve: FundingAllocation
    ) {
        let metadata = fixture.base.metadata
        let space = metadata.spaceID
        let account = try Account(metadata: metadata, name: "Second synthetic card", type: .credit)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .usd)
        let target = try FundingTarget(
            metadata: metadata, name: "Second card reserve", definition: .init(purpose: .debtRepayment))
        let binding = try CardReserveBinding(
            metadata: metadata, card: .init(spaceID: space, id: unit.id),
            target: .init(spaceID: space, id: target.id))
        let reserve = try FundingAllocation(
            metadata: metadata, target: binding.target,
            assignment: .init(money: Money("40", currency: .usd), source: .pool))
        var records = fixture.read.funding.records
        records.accounts.append(account); records.units.append(unit); records.targets.append(target)
        records.allocations.append(reserve)
        records.balances[.init(spaceID: space, id: unit.id)] = .anchored(Money(.zero, currency: .usd))
        return (records, fixture.read.bindings + [binding], reserve)
    }

    @Test func purchaseCannotDrawOnAnotherCardsReserve() throws {
        let fixture = try CardFundingFixture()
        let second = try withSecondCardReserve(fixture)
        let read = CardFundingRead(
            funding: try .init(
                basis: fixture.base.basis, cutoff: fixture.base.day, reportingCurrency: .usd,
                records: second.records), bindings: second.bindings)
        let request = CardFundingRequest(
            binding: fixture.request.binding,
            allocation: .init(spaceID: fixture.base.metadata.spaceID, id: second.reserve.id),
            actual: fixture.request.actual, adjustment: fixture.request.adjustment)
        #expect(throws: DomainValidationError.invalidValue("card purchase backing")) {
            try CardFundingEngine.accept(request, read: read, currentReadBasis: fixture.base.basis)
        }
    }

    @Test func existingPurchaseLinkWithAReserveSourceIsAConflict() throws {
        let fixture = try CardFundingFixture()
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: fixture.base.basis)
        let second = try withSecondCardReserve(fixture)
        var records = accepted.funding.records
        records.accounts = second.records.accounts; records.units = second.records.units
        records.targets = second.records.targets; records.balances = second.records.balances
        let source = try #require(records.allocations.first { $0.id == fixture.request.allocation.id })
        let secondTarget = try #require(second.bindings.last).target
        records.allocations = try records.allocations.map {
            $0.id == source.id
                ? try FundingAllocation(
                    id: source.id, metadata: source.metadata, target: secondTarget,
                    assignment: source.assignment, period: source.period) : $0
        }
        let read = CardFundingRead(
            funding: try .init(
                basis: accepted.funding.basis, cutoff: fixture.base.day, reportingCurrency: .usd,
                records: records), bindings: second.bindings, links: accepted.links)
        #expect(throws: DomainValidationError.conflict) {
            try CardFundingEngine.summary(
                binding: fixture.request.binding, read: read, currentReadBasis: read.funding.basis)
        }
    }
}
