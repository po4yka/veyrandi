import CostOfLifeCore
import Foundation
import Testing

@Suite("Ledger transfer execution")
struct LedgerBookTransferExecutionTests {
    @Test("Foreign transfer principal and fee leave and return as one recoverable effect")
    func transferRecovery() throws {
        let fixture = try LedgerExecutionFixture()
        let usd = try AccountUnit(
            metadata: fixture.ledger.metadata, account: fixture.ledger.unit.account, currency: .usd)
        let zero = try AccountOpening(
            metadata: fixture.ledger.metadata, unit: usd, amount: Money("0", currency: .usd), date: fixture.day)
        let event = try transfer(fixture, receiving: usd)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts,
            units: [fixture.ledger.unit, usd], openings: [fixture.opening, zero], events: [event])
        #expect(
            try book.balance(for: fixture.opening.accountUnit, asOf: fixture.day).deficit == Money("2", currency: .eur))
        #expect(
            try book.balance(for: zero.accountUnit, asOf: fixture.day).basis == .anchored(Money("90", currency: .usd)))
        let total = try book.activity(in: .init(start: fixture.day, end: fixture.day)).totals.first
        #expect(total?.netSpending == (try Money("2", currency: .eur)))
        let ref = LedgerEntityReference.event(.init(spaceID: book.spaceID, id: event.id))
        let removeID = try CommandIdentity(
            payloadDigest: "remove-transfer", expectedRevisions: [.init(target: ref, revision: .initial)])
        let remove = try LedgerCommand(
            identity: removeID, operations: [.trashEvents([event.id])], authorDeviceID: UUID())
        let removed = try book.applying(remove, at: fixture.instant).book
        #expect(
            try removed.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("100", currency: .eur)))
        #expect(
            try removed.balance(for: zero.accountUnit, asOf: fixture.day).basis == .anchored(Money("0", currency: .usd))
        )
        #expect(removed.trash[0].group.members.count == 6)
        let restoreID = try CommandIdentity(
            payloadDigest: "restore-transfer", expectedRevisions: [.init(target: ref, revision: Revision(1))])
        let restore = try LedgerCommand(
            identity: restoreID, operations: [.restore(removed.trash[0].group.id)], authorDeviceID: UUID())
        let restored = try removed.applying(restore, at: fixture.instant).book
        #expect(restored.events[0].movements.count == 3)
        #expect(
            try restored.balance(for: zero.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("90", currency: .usd)))
        #expect(try restored.applying(restore, at: fixture.instant).book == restored)
    }

    private func transfer(_ fixture: LedgerExecutionFixture, receiving: AccountUnit) throws -> LedgerEvent {
        let metadata = fixture.ledger.metadata
        let principal = try EventComponent(
            metadata: metadata, purpose: .transferPrincipal, amount: Money("100", currency: .eur))
        let fee = try EventComponent(metadata: metadata, purpose: .fee, amount: Money("2", currency: .eur))
        let principalRef = ScopedReference<EventComponent>(spaceID: fixture.book.spaceID, id: principal.id)
        let feeRef = ScopedReference<EventComponent>(spaceID: fixture.book.spaceID, id: fee.id)
        let movements = [
            try AccountMovement(
                metadata: metadata, component: principalRef, unit: fixture.ledger.unit,
                amount: Money("-100", currency: .eur)),
            try AccountMovement(
                metadata: metadata, component: principalRef, unit: receiving, amount: Money("90", currency: .usd)),
            try AccountMovement(
                metadata: metadata, component: feeRef, unit: fixture.ledger.unit, amount: Money("-2", currency: .eur)),
        ]
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("0.9"),
            provenance: .init(source: "Synthetic", date: fixture.day))
        return try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day),
            content: .init(
                components: [principal, fee], movements: movements, annotations: .init(conversionRates: [rate])))
    }
}
