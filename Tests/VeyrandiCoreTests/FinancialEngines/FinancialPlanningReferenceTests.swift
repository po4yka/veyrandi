import Foundation
import Testing
import VeyrandiCore

struct FinancialPlanningReferenceTests {
    private func planning(_ fixture: FinancialEngineFixture, _ records: FinancialPlanningRecords) throws
        -> FinancialPlanningEvaluation
    {
        let read = try fixture.read()
        return try FinancialPlanningEvaluation.evaluate(
            ledgerRead: read,
            read: FinancialPlanningRead(basis: read.basis, records: records), cutoff: fixture.day,
            reportingCurrency: .usd, currentReadBasis: read.basis)
    }

    private func obligation(_ fixture: FinancialEngineFixture, metadata: RecordMetadata) throws -> Obligation {
        try Obligation(
            metadata: metadata,
            terms: ObligationTerms(direction: .payable, due: Money("100", currency: .usd), dueDate: fixture.day))
    }

    @Test func evaluationIsCurrentOnlyForItsOwnReadBasis() throws {
        let fixture = try FinancialEngineFixture()
        let evaluation = try planning(fixture, FinancialPlanningRecords())
        try evaluation.requireCurrent(evaluation.ledgerRead.basis)
        let other = try CalculationReadBasis(
            spaceID: fixture.basis.spaceID, principal: fixture.basis.principal, storeID: UUID(),
            storeGeneration: fixture.basis.storeGeneration, accessRevision: fixture.basis.accessRevision)
        #expect(throws: DomainValidationError.conflict) { try evaluation.requireCurrent(other) }
    }

    @Test func coverageNeedsItsObligationRecord() throws {
        let fixture = try FinancialEngineFixture()
        let space = fixture.metadata.spaceID
        let money = try Money("100", currency: .usd)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: space, id: EntityID<Obligation>()),
            actualComponent: .init(spaceID: space, id: EntityID<EventComponent>()),
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        var records = FinancialPlanningRecords()
        records.coverage = [coverage]
        #expect(throws: DomainValidationError.missingReference("coverage obligation")) {
            try planning(fixture, records)
        }
    }

    @Test func settlementNeedsItsObligationRecordInTheSameSpace() throws {
        let fixture = try FinancialEngineFixture()
        var missing = FinancialPlanningRecords()
        missing.settlements = [
            .init(spaceID: fixture.metadata.spaceID, id: EntityID<Obligation>()): ObligationSettlement()
        ]
        #expect(throws: DomainValidationError.missingReference("settlement obligation")) {
            try planning(fixture, missing)
        }
        var foreign = FinancialPlanningRecords()
        foreign.settlements = [.init(spaceID: SpaceID(), id: EntityID<Obligation>()): ObligationSettlement()]
        #expect(throws: DomainValidationError.scopeMismatch) { try planning(fixture, foreign) }
    }

    @Test func activeCoverageNeedsAnActiveObligation() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let read = try fixture.read(ledger: ledger)
        let removed = try RecordMetadata(
            spaceID: fixture.metadata.spaceID, createdAt: fixture.metadata.createdAt,
            updatedAt: Date(timeIntervalSince1970: 1), state: .trashed(removedAt: Date(timeIntervalSince1970: 1)))
        let trashed = try obligation(fixture, metadata: removed)
        let money = try Money("100", currency: .usd)
        let component = try #require(event.components.first)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: fixture.metadata.spaceID, id: trashed.id),
            actualComponent: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        var records = FinancialPlanningRecords()
        records.obligations = [trashed]
        records.coverage = [coverage]
        #expect(throws: DomainValidationError.invalidState("active coverage without active obligation")) {
            try FinancialPlanningEvaluation.evaluate(
                ledgerRead: read,
                read: FinancialPlanningRead(basis: read.basis, records: records), cutoff: fixture.day,
                reportingCurrency: .usd, currentReadBasis: read.basis)
        }
    }
}
