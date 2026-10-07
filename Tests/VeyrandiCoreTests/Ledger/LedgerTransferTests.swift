import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger transfers")
struct LedgerTransferTests {
    @Test("Bilateral foreign transfer retains accepted conversion")
    func foreignBilateralNeedsBasis() throws {
        let source = try side(space: SpaceID(), amount: Money("-100", currency: .eur))
        let destination = try side(space: SpaceID(), amount: Money("90", currency: .usd))
        let disclosure = CrossSpaceDisclosure(permittedReaderSpaces: [source.event.spaceID, destination.event.spaceID])
        #expect(throws: (any Error).self) {
            try CrossSpaceTransfer(source: source, destination: destination, terms: .init(disclosure: disclosure))
        }
    }

    @Test("Foreign transfer and fee preserve exact side amounts and one fee expense")
    func transferAndFee() throws {
        let fixture = try LedgerFixture()
        let receivingAccount = try Account(metadata: fixture.metadata, name: "Synthetic dollars", type: .bank)
        let receivingUnit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: receivingAccount.id),
            currency: .usd
        )
        let principal = try EventComponent(
            metadata: fixture.metadata, purpose: .transferPrincipal, amount: Money("100", currency: .eur)
        )
        let fee = try EventComponent(metadata: fixture.metadata, purpose: .fee, amount: Money("2", currency: .eur))
        let principalRef = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: principal.id)
        let movements = [
            try AccountMovement(
                metadata: fixture.metadata, component: principalRef, unit: fixture.unit,
                amount: Money("-100", currency: .eur)),
            try AccountMovement(
                metadata: fixture.metadata, component: principalRef, unit: receivingUnit,
                amount: Money("90", currency: .usd)),
            try AccountMovement(
                metadata: fixture.metadata,
                component: .init(spaceID: fixture.metadata.spaceID, id: fee.id), unit: fixture.unit,
                amount: Money("-2", currency: .eur)),
        ]
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.9"),
            provenance: .init(source: "Synthetic accepted rate", date: date)
        )
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date),
            content: .init(
                components: [principal, fee], movements: movements, annotations: .init(conversionRates: [rate]))
        )
        try event.validateTransferPrincipal()
        let sourceOpening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: date
        )
        let destinationOpening = try AccountOpening(
            metadata: fixture.metadata, unit: receivingUnit, amount: Money("0", currency: .usd), date: date
        )
        #expect(
            try LedgerBalance.asOf(date, opening: sourceOpening, events: [event])
                == .anchored(Money("-2", currency: .eur)))
        #expect(
            try LedgerBalance.asOf(date, opening: destinationOpening, events: [event])
                == .anchored(Money("90", currency: .usd)))
        #expect(event.components.filter { $0.purpose == .fee }.map(\.amount) == [try Money("2", currency: .eur)])
    }

    @Test("Bilateral completion needs both acknowledgements and current authority")
    func bilateralCompletion() throws {
        let source = try side(space: SpaceID(), amount: Money("-100", currency: .eur), acknowledged: true)
        let destination = try side(space: SpaceID(), amount: Money("100", currency: .eur), acknowledged: true)
        let disclosure = CrossSpaceDisclosure(permittedReaderSpaces: [source.event.spaceID, destination.event.spaceID])
        let transfer = try CrossSpaceTransfer(
            source: source, destination: destination, terms: .init(disclosure: disclosure, state: .complete)
        )
        try transfer.requireAuthority([source.event.spaceID: .initial, destination.event.spaceID: .initial])
        #expect(throws: DomainValidationError.conflict) {
            try transfer.requireAuthority([source.event.spaceID: Revision(1), destination.event.spaceID: .initial])
        }
        let pendingSource = try side(space: source.event.spaceID, amount: source.amount)
        #expect(throws: DomainValidationError.invalidState("unacknowledged bilateral result")) {
            try CrossSpaceTransfer(
                source: pendingSource, destination: destination, terms: .init(disclosure: disclosure, state: .complete)
            )
        }
    }

    @Test("Default local transfer cannot omit its credit side")
    func localSideRequired() throws {
        let fixture = try LedgerFixture()
        let principal = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .transferPrincipal, amount: Money("100", currency: .eur)
        )
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        #expect(throws: (any Error).self) {
            try LedgerEvent(
                metadata: fixture.metadata, dates: .init(financialDate: date),
                content: .init(components: [principal], movements: [fixture.movement("-100")])
            )
        }
    }

    @Test("Explicit bilateral event has one scoped side with stated direction")
    func bilateralEventSide() throws {
        let fixture = try LedgerFixture()
        let principal = try EventComponent(
            id: fixture.componentReference.id, metadata: fixture.metadata,
            purpose: .transferPrincipal, amount: Money("100", currency: .eur)
        )
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let correlation = EntityID<CrossSpaceTransfer>()
        let annotations = LedgerEventAnnotations(
            transferTopology: .bilateralSide(correlation: correlation, direction: .outgoing))
        let content = LedgerEventContent(
            components: [principal], movements: [try fixture.movement("-100")], annotations: annotations
        )
        let event = try LedgerEvent(metadata: fixture.metadata, dates: .init(financialDate: date), content: content)
        #expect(event.movements.count == 1)
        #expect(event.movements[0].accountUnit.spaceID == fixture.metadata.spaceID)
        #expect(throws: DomainValidationError.invalidValue("bilateral event direction")) {
            try LedgerEvent(
                metadata: fixture.metadata, dates: .init(financialDate: date),
                content: .init(
                    components: [principal], movements: [fixture.movement("100")], annotations: annotations
                )
            )
        }
    }

    @Test("A foreign-currency debt principal reads in the movement currency and keeps the credit side rule")
    func foreignDebtPrincipal() throws {
        let fixture = try LedgerFixture()
        let cash = try usdUnit(fixture, type: .cash)
        let card = try usdUnit(fixture, type: .credit)
        let bank = try usdUnit(fixture, type: .bank)
        let event = try debtEvent(fixture, debit: cash.unit, credit: card.unit)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [cash.account, card.account], units: [cash.unit, card.unit],
            events: [event])
        #expect(book.events == [event])
        let withoutCard = try debtEvent(fixture, debit: cash.unit, credit: bank.unit)
        #expect(throws: DomainValidationError.invalidValue("balanced debt credit side")) {
            try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [cash.account, bank.account],
                units: [cash.unit, bank.unit], events: [withoutCard])
        }
    }

    private func usdUnit(_ fixture: LedgerFixture, type: AccountType) throws -> (account: Account, unit: AccountUnit) {
        let account = try Account(metadata: fixture.metadata, name: "Synthetic \(type)", type: type)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.metadata.spaceID, id: account.id),
            currency: .usd)
        return (account, unit)
    }

    /// A 100 EUR debt principal paid as 110 USD at an accepted 1.10 rate.
    private func debtEvent(_ fixture: LedgerFixture, debit: AccountUnit, credit: AccountUnit) throws -> LedgerEvent {
        let date = try FinancialDate(year: 2026, month: 10, day: 3)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .debtPrincipal, amount: Money("100", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: component.id)
        let movements = [
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: debit, amount: Money("-110", currency: .usd)),
            try AccountMovement(
                metadata: fixture.metadata, component: reference, unit: credit, amount: Money("110", currency: .usd)),
        ]
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.10"),
            provenance: .init(source: "Synthetic accepted rate", date: date))
        return try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: date),
            content: .init(components: [component], movements: movements, annotations: .init(conversionRates: [rate])))
    }

    private func side(space: SpaceID, amount: Money, acknowledged: Bool = false) throws -> TransferSide {
        try TransferSide(
            event: .init(spaceID: space, id: .init()), command: .init(spaceID: space, id: .init()),
            amount: amount, accessRevision: .initial, acknowledged: acknowledged
        )
    }
}
