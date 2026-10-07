import Testing
import VeyrandiCore

/// Card repayment evidence must tie the credited card part to the requested actual, not to any sibling payment.
@Suite struct CardPaymentEvidenceTests {
    private struct Setup {
        let fixture: CardFundingFixture
        let secondCard: AccountUnit
        let secondBinding: CardReserveBinding
        var records: FundingRecords
        var allocations: [FundingAllocation]

        func read(events: [LedgerEvent]) throws -> CardFundingRead {
            var records = records
            records.events = events
            return CardFundingRead(
                funding: try .init(
                    basis: fixture.base.basis, cutoff: fixture.base.day, reportingCurrency: .usd, records: records),
                bindings: fixture.read.bindings + [secondBinding])
        }

        func request(
            actual: EventComponent, card: Int, amount: String = "40"
        ) throws -> CardFundingRequest {
            let space = fixture.base.metadata.spaceID
            let binding = card == 1 ? fixture.read.bindings[0] : secondBinding
            return CardFundingRequest(
                binding: .init(spaceID: space, id: binding.id),
                allocation: .init(spaceID: space, id: allocations[card - 1].id),
                actual: .init(spaceID: space, id: actual.id),
                adjustment: try .init(amount: Money(amount, currency: .usd), action: .repayment))
        }
    }

    /// Two cards, each with a repayment reserve of 40 USD funded from the pool.
    private func makeSetup() throws -> Setup {
        let fixture = try CardFundingFixture()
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
        var records = fixture.read.funding.records
        records.accounts.append(account); records.units.append(unit); records.targets.append(target)
        records.balances[.init(spaceID: space, id: unit.id)] = .anchored(Money(.zero, currency: .usd))
        records.balances[.init(spaceID: space, id: fixture.cardUnit.id)] = .anchored(Money(.zero, currency: .usd))
        records.balances[fixture.base.reference] = .anchored(try Money("920", currency: .usd))
        let first = try FundingAllocation(
            metadata: metadata, target: fixture.read.bindings[0].target,
            assignment: .init(money: Money("40", currency: .usd), source: .pool))
        let second = try FundingAllocation(
            metadata: metadata, target: binding.target,
            assignment: .init(money: Money("40", currency: .usd), source: .pool))
        records.allocations = [first, second]
        return Setup(
            fixture: fixture, secondCard: unit, secondBinding: binding, records: records,
            allocations: [first, second])
    }

    private func payment(
        _ setup: Setup, card: AccountUnit, amount: String = "40"
    ) throws -> (EventComponent, [AccountMovement]) {
        let metadata = setup.fixture.base.metadata
        let component = try EventComponent(
            metadata: metadata, purpose: .debtPrincipal, amount: Money(amount, currency: .usd))
        let ref = ScopedReference(spaceID: metadata.spaceID, id: component.id)
        let outgoing = try AccountMovement(
            metadata: metadata, component: ref, unit: setup.fixture.base.unit, amount: component.amount.negated())
        let incoming = try AccountMovement(metadata: metadata, component: ref, unit: card, amount: component.amount)
        return (component, [outgoing, incoming])
    }

    private func event(_ setup: Setup, _ parts: [(EventComponent, [AccountMovement])]) throws -> LedgerEvent {
        try LedgerEvent(
            metadata: setup.fixture.base.metadata, dates: .init(financialDate: setup.fixture.base.day),
            content: .init(components: parts.map(\.0), movements: parts.flatMap(\.1)))
    }

    @Test func paymentOfAnotherCardWithEqualAmountCannotCreditTheBoundCard() throws {
        let setup = try makeSetup()
        let first = try payment(setup, card: setup.fixture.cardUnit)
        let second = try payment(setup, card: setup.secondCard)
        let read = try setup.read(events: [event(setup, [first, second])])
        // The first component pays card 1, so it cannot be used for the card 2 reserve.
        #expect(throws: DomainValidationError.invalidValue("card payment credit part")) {
            try CardFundingEngine.accept(
                setup.request(actual: first.0, card: 2), read: read, currentReadBasis: read.funding.basis)
        }
    }

    @Test func eachSameCurrencyPaymentInOneEventCreditsItsOwnCard() throws {
        let setup = try makeSetup()
        let first = try payment(setup, card: setup.fixture.cardUnit)
        let second = try payment(setup, card: setup.secondCard)
        let read = try setup.read(events: [event(setup, [first, second])])
        let accepted = try CardFundingEngine.accept(
            setup.request(actual: first.0, card: 1), read: read, currentReadBasis: read.funding.basis)
        #expect(accepted.links.count == 1)
        let both = try CardFundingEngine.accept(
            setup.request(actual: second.0, card: 2), read: accepted, currentReadBasis: accepted.funding.basis)
        #expect(both.links.count == 2)
    }

    @Test func eventWithTwoForeignPaymentsCannotBeTiedToOneCredit() throws {
        var setup = try makeSetup()
        let base = setup.fixture.base
        let metadata = base.metadata
        let euro = try AccountUnit(
            metadata: metadata, account: .init(spaceID: metadata.spaceID, id: base.account.id), currency: .eur)
        var paid: [(EventComponent, [AccountMovement])] = []
        for _ in 0..<2 {
            let component = try EventComponent(
                metadata: metadata, purpose: .debtPrincipal, amount: Money("32", currency: .eur))
            let ref = ScopedReference(spaceID: metadata.spaceID, id: component.id)
            paid.append(
                (
                    component,
                    [
                        try AccountMovement(
                            metadata: metadata, component: ref, unit: euro, amount: Money("-32", currency: .eur))
                    ]
                ))
        }
        let received = try EventComponent(
            metadata: metadata, purpose: .debtPrincipal, amount: Money("40", currency: .usd))
        let credit = try AccountMovement(
            metadata: metadata, component: .init(spaceID: metadata.spaceID, id: received.id),
            unit: setup.fixture.cardUnit, amount: Money("40", currency: .usd))
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.25"),
            provenance: .init(source: "Accepted synthetic conversion", date: base.day))
        let combined = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: base.day),
            content: .init(
                components: paid.map(\.0) + [received], movements: paid.flatMap(\.1) + [credit],
                annotations: .init(conversionRates: [rate])))
        setup.records.units.append(euro)
        setup.records.rates = [rate]
        setup.records.balances[.init(spaceID: metadata.spaceID, id: euro.id)] = .anchored(
            try Money("100", currency: .eur))
        let read = try setup.read(events: [combined])
        #expect(throws: DomainValidationError.invalidValue("card payment credit part")) {
            try CardFundingEngine.accept(
                setup.request(actual: paid[0].0, card: 1), read: read, currentReadBasis: read.funding.basis)
        }
    }
}
