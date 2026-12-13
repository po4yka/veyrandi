import Foundation
import Testing
import VeyrandiCore

struct CardFundingReleaseTests {
    private struct Refunded {
        let read: CardFundingRead
        let allocation: FundingAllocation
        let destination: FundingTarget
        let fixture: CardFundingFixture
    }

    private func refunded(returnTo destinationUse: Bool) throws -> Refunded {
        let fixture = try CardFundingFixture()
        let space = fixture.base.metadata.spaceID
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: fixture.base.basis,
            at: Date(timeIntervalSince1970: 0))
        let allocation = try #require(accepted.funding.records.allocations.first { $0.target.id == fixture.reserve.id })
        let destination = try #require(accepted.funding.records.targets.first { $0.definition.purpose == .envelope })
        let component = try EventComponent(
            metadata: fixture.base.metadata, purpose: .refund, amount: Money("40", currency: .usd))
        let ref = ScopedReference<EventComponent>(spaceID: space, id: component.id)
        let movement = try AccountMovement(
            metadata: fixture.base.metadata, component: ref, unit: fixture.cardUnit, amount: component.amount)
        let event = try LedgerEvent(
            metadata: fixture.base.metadata,
            dates: .init(financialDate: fixture.base.day, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [component], movements: [movement]))
        var records = accepted.funding.records
        records.events.append(event)
        records.balances[.init(spaceID: space, id: fixture.cardUnit.id)] = .anchored(try Money("0", currency: .usd))
        let read = CardFundingRead(
            funding: try .init(
                basis: accepted.funding.basis, cutoff: accepted.funding.cutoff,
                reportingCurrency: accepted.funding.reportingCurrency, records: records),
            bindings: accepted.bindings, links: accepted.links)
        let target = ScopedReference<FundingTarget>(spaceID: space, id: destination.id)
        let request = CardFundingRequest(
            binding: fixture.request.binding, allocation: .init(spaceID: space, id: allocation.id), actual: ref,
            adjustment: try .init(amount: component.amount, action: .refund(returnTo: destinationUse ? target : nil)))
        let result = try CardFundingEngine.accept(
            request, read: read, currentReadBasis: read.funding.basis, at: Date(timeIntervalSince1970: 0))
        return Refunded(read: result, allocation: allocation, destination: destination, fixture: fixture)
    }

    @Test func refundWithoutADestinationReleasesTheReserve() throws {
        let done = try refunded(returnTo: false)
        #expect(done.read.links.count == 2)
        #expect(done.read.funding.records.uses.last?.kind == .released(confirmedProtectedRelease: false))
        let summary = try CardFundingEngine.summary(
            binding: done.fixture.request.binding, read: done.read, currentReadBasis: done.read.funding.basis)
        #expect(summary.value != nil)
    }
}
