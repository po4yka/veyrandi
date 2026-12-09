import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger book projections")
struct LedgerBookProjectionTests {
    @Test("Empty financial activity is complete")
    func emptyActivity() throws {
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let result = try LedgerBook(spaceID: SpaceID()).grossActivity(in: .init(start: day, end: day))
        #expect(result.isComplete)
        #expect(result.totals.isEmpty)
    }

    @Test("Consumption uses components once and missing bank dates remain visible")
    func periodConsumption() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let event = try fixture.expense("20", date: day)
        let refundPart = try EventComponent(
            metadata: fixture.metadata, purpose: .refund, amount: Money("5", currency: .eur))
        let refundMove = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.metadata.spaceID, id: refundPart.id),
            unit: fixture.unit, amount: Money("5", currency: .eur))
        let refund = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(financialDate: day, bank: .init(booking: day), recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(components: [refundPart], movements: [refundMove]))
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], events: [event, refund])
        let financial = try book.grossActivity(in: .init(start: day, end: day))
        let total = try #require(financial.totals.first)
        #expect(total.expenses == (try Money("20", currency: .eur)))
        #expect(total.refunds == (try Money("5", currency: .eur)))
        #expect(total.netSpending == (try Money("15", currency: .eur)))
        let bank = try book.grossActivity(in: .init(start: day, end: day), dateBasis: .bankBooking)
        #expect(!bank.isComplete)
        #expect(bank.missingDateEvents.map(\.id) == [event.id])
        #expect(bank.totals.first?.netSpending == (try Money("-5", currency: .eur)))
    }
}

extension LedgerBookProjectionTests {
    @Test("Reconciliation is an explicit adjustment proposal over a matching financial read")
    func reconciliationProposal() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], openings: [opening])
        let unit = opening.accountUnit
        let comparison = try book.reconcile(
            unit: unit, asOf: day, statement: Money("80", currency: .eur), at: Date(timeIntervalSince1970: 100))
        #expect(try comparison.difference == Money("-20", currency: .eur))
        let proposal = try book.reconciliationAdjustment(comparison, at: Date(timeIntervalSince1970: 100))
        let adjustment = try #require(proposal)
        #expect(adjustment.movements[0].amount == (try Money("-20", currency: .eur)))
        #expect(try book.balance(for: unit, asOf: day).basis == .anchored(Money("100", currency: .eur)))
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "adjustment"), operations: [.event(adjustment)],
            authorDeviceID: UUID())
        let accepted = try book.applying(command, at: Date(timeIntervalSince1970: 100)).book
        #expect(try accepted.balance(for: unit, asOf: day).basis == .anchored(Money("80", currency: .eur)))
    }

    @Test("A reconciliation keeps the book generation in its basis and goes stale when the book changes")
    func reconciliationFreshness() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], openings: [opening])
        let comparison = try book.reconcile(
            unit: opening.accountUnit, asOf: day, statement: Money("80", currency: .eur),
            at: Date(timeIntervalSince1970: 0))
        #expect(comparison.basis.ledgerGeneration == book.generation)
        #expect(comparison.metadata.revision == .initial)
        let expense = try fixture.expense("5", date: day)
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "expense"), operations: [.event(expense)],
            authorDeviceID: UUID())
        let changed = try book.applying(command, at: Date(timeIntervalSince1970: 100)).book
        #expect(throws: DomainValidationError.conflict) {
            try changed.reconciliationAdjustment(comparison, at: Date(timeIntervalSince1970: 100))
        }
    }
}
