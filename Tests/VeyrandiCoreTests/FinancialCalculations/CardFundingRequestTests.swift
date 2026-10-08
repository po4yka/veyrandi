import Foundation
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

    private static let trashed = LifecycleState.trashed(removedAt: Date(timeIntervalSince1970: 100))

    private func trashedMetadata(_ fixture: CardFundingFixture) throws -> RecordMetadata {
        try RecordMetadata.fixture(
            spaceID: fixture.base.metadata.spaceID, createdAt: fixture.base.metadata.createdAt, state: Self.trashed)
    }

    @Test func trashedBindingOfAnotherCardDoesNotFailAcceptOrSummary() throws {
        let fixture = try CardFundingFixture()
        let second = try withSecondCardReserve(fixture)
        let other = try #require(second.bindings.last)
        let trashed = try CardReserveBinding(
            metadata: trashedMetadata(fixture), card: other.card, target: other.target)
        let read = CardFundingRead(funding: fixture.read.funding, bindings: fixture.read.bindings + [trashed])
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: read, currentReadBasis: fixture.base.basis)
        #expect(accepted.links.count == 1)
        let result = try CardFundingEngine.summary(
            binding: fixture.request.binding, read: read, currentReadBasis: fixture.base.basis)
        #expect(result.value != nil)
    }

    @Test func cardCanBeReboundAfterItsBindingIsTrashed() throws {
        let fixture = try CardFundingFixture()
        let active = try #require(fixture.read.bindings.first)
        let trashed = try CardReserveBinding(
            metadata: trashedMetadata(fixture), card: active.card, target: active.target)
        let read = CardFundingRead(funding: fixture.read.funding, bindings: [trashed, active])
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: read, currentReadBasis: fixture.base.basis)
        #expect(accepted.links.count == 1)
    }

    @Test func trashedLinkNeitherCountsNorFails() throws {
        let fixture = try CardFundingFixture()
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: fixture.base.basis)
        let link = try #require(accepted.links.first)
        let trashed = CardReserveLink(
            metadata: try trashedMetadata(fixture), request: link.request, use: link.use)
        let read = CardFundingRead(
            funding: accepted.funding, bindings: accepted.bindings, links: accepted.links + [trashed])
        let result = try CardFundingEngine.summary(
            binding: fixture.request.binding, read: read, currentReadBasis: read.funding.basis)
        #expect(result.value != nil)
        // The actual (40) is already fully reserved by the active link, so one more request still fails.
        #expect(throws: DomainValidationError.outOfRange("card actual reserve coverage")) {
            try CardFundingEngine.accept(fixture.request, read: read, currentReadBasis: read.funding.basis)
        }
    }

    @Test func existingLinkDatedAfterAnEarlierCutoffStillSummarizes() throws {
        let fixture = try CardFundingFixture()
        let accepted = try CardFundingEngine.accept(
            fixture.request, read: fixture.read, currentReadBasis: fixture.base.basis)
        // Reading the same records as of the day before the purchase keeps the link and its use.
        let earlier = try CardFundingRead(
            funding: .init(
                basis: accepted.funding.basis, cutoff: fixture.base.day.adding(days: -1),
                reportingCurrency: .usd, records: accepted.funding.records),
            bindings: accepted.bindings, links: accepted.links)
        let result = try CardFundingEngine.summary(
            binding: fixture.request.binding, read: earlier, currentReadBasis: earlier.funding.basis)
        #expect(result.value != nil)
        // A new request for an actual dated after the cutoff is still rejected.
        #expect(throws: DomainValidationError.missingReference("card actual")) {
            try CardFundingEngine.accept(fixture.request, read: earlier, currentReadBasis: earlier.funding.basis)
        }
    }

    @Test func reserveAndDirectConsumptionOfOnePurchaseShareOneCap() throws {
        let fixture = try CardFundingFixture()
        // The 40 USD card purchase is already backed by 30 USD consumed directly from the envelope.
        let consumption = try FundingUse(
            metadata: fixture.base.metadata, allocation: fixture.request.allocation,
            money: Money("30", currency: .usd), kind: .consumed(fixture.request.actual))
        var records = fixture.read.funding.records
        records.uses = [consumption]
        let read = CardFundingRead(
            funding: try .init(
                basis: fixture.base.basis, cutoff: fixture.base.day, reportingCurrency: .usd, records: records),
            bindings: fixture.read.bindings)
        #expect(throws: DomainValidationError.outOfRange("card actual reserve coverage")) {
            try CardFundingEngine.accept(
                request(fixture, amount: "20"), read: read, currentReadBasis: fixture.base.basis)
        }
        let accepted = try CardFundingEngine.accept(
            request(fixture, amount: "10"), read: read, currentReadBasis: fixture.base.basis)
        #expect(accepted.links.count == 1)
        // The remaining 0 USD of the actual cannot take another cent.
        #expect(throws: DomainValidationError.outOfRange("card actual reserve coverage")) {
            try CardFundingEngine.accept(
                request(fixture, amount: "0.01"), read: accepted, currentReadBasis: accepted.funding.basis)
        }
    }

    @Test func manyLinksAreAcceptedAndSummarizedInOneRun() throws {
        let fixture = try CardFundingFixture()
        let metadata = fixture.base.metadata
        let space = metadata.spaceID
        let count = 2000
        let source = try #require(fixture.read.funding.records.allocations.first)
        let binding = try #require(fixture.read.bindings.first)
        let cent = try Money("0.01", currency: .usd)
        var records = fixture.read.funding.records
        records.events = []
        var links: [CardReserveLink] = []
        for _ in 0...count {
            let component = try EventComponent(
                metadata: metadata, purpose: .expense, amount: Money("1", currency: .usd))
            let ref = ScopedReference(spaceID: space, id: component.id)
            let movement = try AccountMovement(
                metadata: metadata, component: ref, unit: fixture.cardUnit, amount: Money("-1", currency: .usd))
            records.events.append(
                try LedgerEvent(
                    metadata: metadata, dates: .init(financialDate: fixture.base.day),
                    content: .init(components: [component], movements: [movement])))
            guard links.count < count else { continue }
            let request = CardFundingRequest(
                binding: fixture.request.binding, allocation: fixture.request.allocation, actual: ref,
                adjustment: try .init(amount: cent, action: .purchase))
            let destination = try FundingAllocation(
                metadata: metadata, target: binding.target,
                assignment: .init(money: cent, source: source.assignment.source))
            let use = try FundingUse(
                metadata: metadata, allocation: request.allocation, money: cent,
                kind: .reassigned(binding.target, confirmedProtectedRelease: false))
            records.allocations.append(destination); records.uses.append(use)
            records.reassignments.append(.init(use: use.id, destination: destination.id))
            links.append(CardReserveLink(metadata: metadata, request: request, use: use.id))
        }
        let read = CardFundingRead(
            funding: try .init(
                basis: fixture.base.basis, cutoff: fixture.base.day, reportingCurrency: .usd, records: records),
            bindings: fixture.read.bindings, links: links)
        let last = try #require(records.events.last?.components.first)
        let request = CardFundingRequest(
            binding: fixture.request.binding, allocation: fixture.request.allocation,
            actual: .init(spaceID: space, id: last.id), adjustment: try .init(amount: cent, action: .purchase))
        let accepted = try CardFundingEngine.accept(request, read: read, currentReadBasis: fixture.base.basis)
        #expect(accepted.links.count == count + 1)
        let result = try CardFundingEngine.summary(
            binding: fixture.request.binding, read: accepted, currentReadBasis: accepted.funding.basis)
        #expect(result.value?.reserve.value == (try ExactRational(ExactDecimal("20.01"))))
    }
}
