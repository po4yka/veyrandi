import Foundation
import Testing
import VeyrandiCore

@Suite("Linked financial lifecycle")
struct FinancialLinkedLifecycleTests {
    @Test func futureActualDoesNotSettleTodayButStillValidatesGlobalCoverage() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100", on: fixture.day.adding(days: 1))
        let ledger = try book(fixture, event: event)
        var records = try planning(fixture, event: event)
        let today = try evaluate(fixture, ledger: ledger, records: records)
        #expect(today.calendar.first?.paid == (try Money("0", currency: .usd)))
        #expect(today.calendar.first?.remaining == (try Money("100", currency: .usd)))
        #expect(today.calendar.first?.status == .unpaid)
        let read = try fixture.read(ledger: ledger)
        let tomorrow = try FinancialPlanningEvaluation.evaluate(
            ledgerRead: read,
            read: .init(basis: read.basis, records: records), cutoff: fixture.day.adding(days: 1),
            reportingCurrency: .usd, currentReadBasis: read.basis)
        #expect(tomorrow.calendar.first?.status == .paid)
        let coverage = try #require(records.coverage.first)
        records.coverage.append(
            try PaidCoverage(
                metadata: fixture.metadata, obligation: coverage.obligation,
                actualComponent: coverage.actualComponent, amounts: coverage.amounts))
        #expect(throws: DomainValidationError.outOfRange("actual coverage")) {
            try evaluate(fixture, ledger: ledger, records: records)
        }
    }

    @Test func correctionCannotRetainCoverageAboveChangedActual() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let ledger = try book(fixture, event: event)
        let records = try planning(fixture, event: event)
        let original = try evaluate(fixture, ledger: ledger, records: records)
        #expect(original.calendar.first?.remaining == (try Money("0", currency: .usd)))
        #expect(original.funding.available == (try Money("900", currency: .usd)))
        let component = try #require(event.components.first)
        let movement = try #require(event.movements.first)
        let amount = try Money("50", currency: .usd)
        let correctedComponent = try EventComponent(
            id: component.id, metadata: fixture.metadata, purpose: .expense, amount: amount)
        let correctedMovement = try AccountMovement(
            id: movement.id, metadata: fixture.metadata, component: movement.component,
            unit: fixture.unit, amount: amount.negated())
        let corrected = try LedgerEvent(
            id: event.id, metadata: fixture.metadata, dates: event.dates,
            content: LedgerEventContent(components: [correctedComponent], movements: [correctedMovement]))
        let command = try command(
            fixture, event: event, operation: .event(corrected), digest: "synthetic-correction")
        let proposed = try ledger.applying(command, at: Date(timeIntervalSince1970: 10)).book
        #expect(throws: DomainValidationError.outOfRange("actual coverage")) {
            try evaluate(fixture, ledger: proposed, records: records)
        }
        #expect(
            try evaluate(fixture, ledger: ledger, records: records).funding.available == Money("900", currency: .usd))
    }

    @Test func reviewedTrashAndRestoreKeepObligationAndCashConsistent() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let ledger = try book(fixture, event: event)
        var records = try planning(fixture, event: event)
        let coverage = try #require(records.coverage.first)
        let trashInstant = Date(timeIntervalSince1970: 10)
        let trashCommand = try command(
            fixture, event: event, operation: .trashEvents([event.id]), digest: "synthetic-trash-linked")
        let removed = try ledger.applying(trashCommand, at: trashInstant).book
        let removedMetadata = try RecordMetadata(
            spaceID: fixture.metadata.spaceID, revision: Revision(1), createdAt: fixture.metadata.createdAt,
            updatedAt: trashInstant, state: .trashed(removedAt: trashInstant))
        records.coverage = [try replacingMetadata(coverage, with: removedMetadata)]
        let removedResult = try evaluate(fixture, ledger: removed, records: records)
        #expect(removedResult.calendar.first?.remaining == (try Money("100", currency: .usd)))
        #expect(removedResult.funding.available == (try Money("1000", currency: .usd)))
        #expect(removedResult.funding.unassigned == (try Money("1000", currency: .usd)))
        let entry = try #require(removed.trash.first)
        let removedEvent = try #require(removed.events.first)
        let restoreInstant = Date(timeIntervalSince1970: 20)
        let restoreCommand = try command(
            fixture, event: removedEvent, operation: .restore(entry.group.id), digest: "synthetic-restore-linked")
        let restored = try removed.applying(restoreCommand, at: restoreInstant).book
        let restoredMetadata = try RecordMetadata(
            spaceID: fixture.metadata.spaceID, revision: Revision(2), createdAt: fixture.metadata.createdAt,
            updatedAt: restoreInstant)
        records.coverage = [try replacingMetadata(coverage, with: restoredMetadata)]
        let restoredResult = try evaluate(fixture, ledger: restored, records: records)
        #expect(restoredResult.calendar.first?.remaining == (try Money("0", currency: .usd)))
        #expect(restoredResult.funding.available == (try Money("900", currency: .usd)))
        #expect(restored.events.first?.components.map(\.id) == event.components.map(\.id))
        #expect(restored.events.first?.movements.map(\.id) == event.movements.map(\.id))
        #expect(restored.events.first?.metadata.state == .active)
    }

    @Test func planningCannotUseBasisFromBeforeLedgerChange() throws {
        let fixture = try FinancialEngineFixture()
        let event = try fixture.expense("100")
        let insert = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "synthetic-insert-stale"),
            operations: [.event(event)], authorDeviceID: UUID())
        let updated = try fixture.book.applying(insert, at: Date(timeIntervalSince1970: 10)).book
        let read = try fixture.read(ledger: updated)
        let stale = FinancialPlanningRead(basis: fixture.basis, records: try planning(fixture, event: event))
        #expect(throws: DomainValidationError.conflict) {
            try FinancialPlanningEvaluation.evaluate(
                ledgerRead: read,
                read: stale, cutoff: fixture.day, reportingCurrency: .usd, currentReadBasis: read.basis)
        }
        let captured = FinancialPlanningRead(basis: read.basis, records: stale.records)
        #expect(throws: DomainValidationError.conflict) {
            try FinancialPlanningEvaluation.evaluate(
                ledgerRead: read,
                read: captured, cutoff: fixture.day, reportingCurrency: .usd, currentReadBasis: fixture.basis)
        }
    }

    private func book(_ fixture: FinancialEngineFixture, event: LedgerEvent) throws -> LedgerBook {
        try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
    }

    private func planning(_ fixture: FinancialEngineFixture, event: LedgerEvent) throws -> FinancialPlanningRecords {
        let money = try Money("100", currency: .usd)
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: .payable, due: money, dueDate: fixture.day))
        let component = try #require(event.components.first)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: .init(spaceID: fixture.metadata.spaceID, id: obligation.id),
            actualComponent: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            amounts: CoverageAmounts(obligationMoney: money, actualMoney: money))
        var records = FinancialPlanningRecords()
        records.obligations = [obligation]
        records.coverage = [coverage]
        return records
    }

    private func replacingMetadata(_ coverage: PaidCoverage, with metadata: RecordMetadata) throws -> PaidCoverage {
        try PaidCoverage(
            id: coverage.id, metadata: metadata, obligation: coverage.obligation,
            actualComponent: coverage.actualComponent, amounts: coverage.amounts)
    }

    private func command(
        _ fixture: FinancialEngineFixture, event: LedgerEvent, operation: LedgerCommandOperation, digest: String
    ) throws -> LedgerCommand {
        let expected = ExpectedLedgerRevision(
            target: .event(.init(spaceID: fixture.metadata.spaceID, id: event.id)),
            revision: event.metadata.revision)
        return try LedgerCommand(
            identity: CommandIdentity(payloadDigest: digest, expectedRevisions: [expected]),
            operations: [operation], authorDeviceID: UUID())
    }

    private func evaluate(
        _ fixture: FinancialEngineFixture, ledger: LedgerBook, records: FinancialPlanningRecords
    ) throws -> FinancialPlanningEvaluation {
        let read = try fixture.read(ledger: ledger)
        return try FinancialPlanningEvaluation.evaluate(
            ledgerRead: read,
            read: FinancialPlanningRead(basis: read.basis, records: records), cutoff: fixture.day,
            reportingCurrency: .usd, currentReadBasis: read.basis)
    }
}
