import Foundation
import Testing
import VeyrandiCore

struct FinancialPlanningReadTests {
    @Test func receivedObligationCannotBeCoveredByAnExpense() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let read = try fixture.read(ledger: ledger)
        let money = try Money("100", currency: .usd)
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: .receivable, due: money, dueDate: fixture.day))
        let component = try #require(event.components.first)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: fixture.metadata.spaceID, id: obligation.id),
            actualComponent: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        var records = FinancialPlanningRecords()
        records.obligations = [obligation]
        records.coverage = [coverage]
        #expect(throws: DomainValidationError.invalidValue("coverage actual direction")) {
            try FinancialPlanningEvaluation.evaluate(
                ledgerRead: read,
                read: FinancialPlanningRead(basis: read.basis, records: records), cutoff: fixture.day,
                reportingCurrency: .usd, currentReadBasis: read.basis)
        }
    }

    @Test func linkedCoverageNeedsReviewWhenActualIsTrashed() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let expected = ExpectedLedgerRevision(
            target: .event(.init(spaceID: fixture.metadata.spaceID, id: event.id)), revision: .initial)
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "synthetic-trash", expectedRevisions: [expected]),
            operations: [.trashEvents([event.id])], authorDeviceID: UUID())
        let removed = try ledger.applying(command, at: Date()).book
        let read = try fixture.read(ledger: removed)
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: .payable, due: Money("100", currency: .usd), dueDate: fixture.day))
        let component = try #require(event.components.first)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: fixture.metadata.spaceID, id: obligation.id),
            actualComponent: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            amounts: CoverageAmounts(
                obligationMoney: Money("100", currency: .usd), actualMoney: Money("100", currency: .usd)))
        var records = FinancialPlanningRecords()
        records.obligations = [obligation]
        records.coverage = [coverage]
        let planning = FinancialPlanningRead(basis: read.basis, records: records)
        #expect(throws: DomainValidationError.invalidState("active coverage without active actual")) {
            try FinancialPlanningEvaluation.evaluate(
                ledgerRead: read,
                read: planning, cutoff: fixture.day, reportingCurrency: .usd, currentReadBasis: read.basis)
        }
    }
}
