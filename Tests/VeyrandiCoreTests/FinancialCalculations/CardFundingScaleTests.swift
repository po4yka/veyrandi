import Testing
import VeyrandiCore

/// Card funding validation and the funding evaluation keep their exact results for a card with hundreds of purchases
/// and repayments. The `.timeLimit` trait only catches a hang: the code before the change also finishes within it. The
/// pinned results prove that the indexing keeps them, and the growth for doubled input is recorded in evidence.md and
/// not asserted.
@Suite struct CardFundingScaleTests {
    private let purchases = 300
    private let repayments = 100

    /// A card with `purchases` purchases that each moved 10 from an envelope to the card reserve, and `repayments`
    /// repayments that each consumed 10 of a reserve allocation. Every record is linked as the engine would link it.
    private func read() throws -> (fixture: CardFundingFixture, read: CardFundingRead) {
        let fixture = try CardFundingFixture()
        let base = fixture.base
        let metadata = base.metadata
        let space = metadata.spaceID
        let envelope = try #require(fixture.read.funding.records.targets.first { $0.id != fixture.reserve.id })
        let binding = try #require(fixture.read.bindings.first)
        var records = fixture.read.funding.records
        records.allocations = []
        records.events = []
        records.balances[base.reference] = .anchored(try Money("100000", currency: .usd))
        records.balances[.init(spaceID: space, id: fixture.cardUnit.id)] = .anchored(try Money("-5000", currency: .usd))
        var links: [CardReserveLink] = []
        let ten = try Money("10", currency: .usd)
        let cashSource = FundingSource.accountUnit(base.reference)
        for _ in 0..<purchases {
            let (event, reference) = try purchaseEvent(fixture, amount: ten)
            records.events.append(event)
            let source = try FundingAllocation(
                metadata: metadata, target: .init(spaceID: space, id: envelope.id),
                assignment: .init(money: Money("20", currency: .usd), source: cashSource))
            let use = try FundingUse(
                metadata: metadata, allocation: .init(spaceID: space, id: source.id), money: ten,
                kind: .reassigned(.init(spaceID: space, id: fixture.reserve.id), confirmedProtectedRelease: false))
            let destination = try FundingAllocation(
                metadata: metadata, target: .init(spaceID: space, id: fixture.reserve.id),
                assignment: .init(money: ten, source: cashSource))
            records.allocations += [source, destination]
            records.uses.append(use)
            records.reassignments.append(.init(use: use.id, destination: destination.id))
            links.append(
                CardReserveLink(
                    metadata: metadata,
                    request: .init(
                        binding: .init(spaceID: space, id: binding.id),
                        allocation: .init(spaceID: space, id: source.id), actual: reference,
                        adjustment: try .init(amount: ten, action: .purchase)), use: use.id))
        }
        for _ in 0..<repayments {
            let component = try EventComponent(metadata: metadata, purpose: .debtPrincipal, amount: ten)
            let reference = ScopedReference<EventComponent>(spaceID: space, id: component.id)
            records.events.append(
                try LedgerEvent(
                    metadata: metadata, dates: .init(financialDate: base.day, recordedAt: metadata.createdAt),
                    content: .init(
                        components: [component],
                        movements: [
                            try AccountMovement(
                                metadata: metadata, component: reference, unit: base.unit, amount: ten.negated()),
                            try AccountMovement(
                                metadata: metadata, component: reference, unit: fixture.cardUnit, amount: ten),
                        ])))
            let reserve = try FundingAllocation(
                metadata: metadata, target: .init(spaceID: space, id: fixture.reserve.id),
                assignment: .init(money: ten, source: cashSource))
            let use = try FundingUse(
                metadata: metadata, allocation: .init(spaceID: space, id: reserve.id), money: ten,
                kind: .consumed(reference))
            records.allocations.append(reserve)
            records.uses.append(use)
            links.append(
                CardReserveLink(
                    metadata: metadata,
                    request: .init(
                        binding: .init(spaceID: space, id: binding.id),
                        allocation: .init(spaceID: space, id: reserve.id), actual: reference,
                        adjustment: try .init(amount: ten, action: .repayment)), use: use.id))
        }
        let funding = try FundingRead(
            basis: base.basis, cutoff: base.day, reportingCurrency: .usd, records: records)
        return (fixture, CardFundingRead(funding: funding, bindings: fixture.read.bindings, links: links))
    }

    /// A card purchase event of one expense component that the card paid.
    private func purchaseEvent(
        _ fixture: CardFundingFixture, amount: Money
    ) throws -> (LedgerEvent, ScopedReference<EventComponent>) {
        let metadata = fixture.base.metadata
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: amount)
        let reference = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: component.id)
        let movement = try AccountMovement(
            metadata: metadata, component: reference, unit: fixture.cardUnit, amount: amount.negated())
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.base.day, recordedAt: metadata.createdAt),
            content: .init(components: [component], movements: [movement]))
        return (event, reference)
    }

    @Test(.timeLimit(.minutes(1))) func summaryOfACardWithManyLinksKeepsItsExactResults() throws {
        let (fixture, read) = try read()
        let reference = ScopedReference(
            spaceID: fixture.base.metadata.spaceID, id: try #require(read.bindings.first).id)
        let result = try CardFundingEngine.summary(binding: reference, read: read, currentReadBasis: read.funding.basis)
        let summary = try #require(result.value)
        #expect(result.gaps.isEmpty)
        #expect(summary.signedBalance == (try Money("-5000", currency: .usd)))
        #expect(summary.debt == (try Money("5000", currency: .usd)))
        #expect(summary.reserve == MoneyCalculations.quantity(try Money("3000", currency: .usd)))
        #expect(
            summary.unreservedDebt == MoneyCalculations.quantity(try Money("2000", currency: .usd)))
        #expect(summary.readFundingShortage == MoneyCalculations.quantity(try Money("0", currency: .usd)))
        let run = try FundingEngine.evaluate(read: read.funding, currentReadBasis: read.funding.basis)
        #expect(run.assigned == (try Money("6000", currency: .usd)))
        let ten = try Money("10", currency: .usd)
        let tenNative = MoneyCalculations.quantity(ten).value
        #expect(run.actualCoverage.count == repayments)
        #expect(run.actualCoverage.allSatisfy { $0.exactNative.value == tenNative })
        #expect(run.outstanding.values.filter(\.isZero).count == repayments)
        #expect(run.outstanding.values.filter { $0 == ten }.count == 2 * purchases)
    }

    @Test(.timeLimit(.minutes(1))) func acceptingAnotherPurchaseKeepsTheExistingLinks() throws {
        let (fixture, read) = try read()
        let space = fixture.base.metadata.spaceID
        let binding = try #require(read.bindings.first)
        let ten = try Money("10", currency: .usd)
        let (event, reference) = try purchaseEvent(fixture, amount: ten)
        let source = try #require(read.funding.records.allocations.first)
        var records = read.funding.records
        records.events.append(event)
        let widened = CardFundingRead(
            funding: try .init(
                basis: read.funding.basis, cutoff: read.funding.cutoff, reportingCurrency: .usd, records: records),
            bindings: read.bindings, links: read.links)
        let request = CardFundingRequest(
            binding: .init(spaceID: space, id: binding.id), allocation: .init(spaceID: space, id: source.id),
            actual: reference, adjustment: try .init(amount: ten, action: .purchase))
        let accepted = try CardFundingEngine.accept(request, read: widened, currentReadBasis: widened.funding.basis)
        #expect(accepted.links.count == purchases + repayments + 1)
        #expect(accepted.funding.records.uses.count == purchases + repayments + 1)
    }
}
