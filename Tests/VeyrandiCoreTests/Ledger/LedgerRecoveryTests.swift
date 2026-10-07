import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger recovery and review")
struct LedgerRecoveryTests {
    @Test("Reviewed draft uses positive magnitude rather than a signed entry")
    func negativeDraftRejected() throws {
        let fixture = try LedgerFixture()
        let candidate = DraftCandidate(
            purpose: .expense, accountUnit: .init(spaceID: fixture.metadata.spaceID, id: fixture.unit.id),
            amount: try Money("-10", currency: .eur),
            dates: try DateRoles(financialDate: try FinancialDate(year: 2026, month: 10, day: 3))
        )
        let draft = try Draft(metadata: fixture.metadata, candidate: candidate)
        #expect(throws: (any Error).self) { try draft.requireComplete() }
    }
}

extension LedgerRecoveryTests {
    @Test("Draft review links cannot disclose another space")
    func reviewScope() throws {
        let fixture = try LedgerFixture()
        let details = DraftReviewDetails(
            note: "Synthetic note", associations: .init(tags: [.init(spaceID: SpaceID(), id: .init())])
        )
        #expect(throws: DomainValidationError.scopeMismatch) {
            try Draft(metadata: fixture.metadata, candidate: .init(), review: .init(details: details))
        }
    }

    @Test("Replay returns the prior result and rejects changed payload")
    func replayBinding() throws {
        let fixture = try LedgerFixture()
        let identity = try CommandIdentity(payloadDigest: "synthetic-A")
        let target = LedgerEntityReference.event(.init(spaceID: fixture.metadata.spaceID, id: .init()))
        let result = try CommandResult(metadata: fixture.metadata, identity: identity, outcome: .committed([target]))
        #expect(try result.replay(identity, spaceID: fixture.metadata.spaceID) == .committed([target]))
        let changed = try CommandIdentity(operationID: identity.operationID, payloadDigest: "synthetic-B")
        #expect(throws: DomainValidationError.conflict) {
            try result.replay(changed, spaceID: fixture.metadata.spaceID)
        }
        #expect(
            try result.replay(CommandIdentity(payloadDigest: "synthetic-A"), spaceID: fixture.metadata.spaceID) == nil)
    }

    @Test("Trash expiry is exactly thirty UTC days and missing members prevent restore")
    func trashWindow() throws {
        let fixture = try LedgerFixture()
        let member = LedgerEntityReference.event(.init(spaceID: fixture.metadata.spaceID, id: .init()))
        let removedAt = Date(timeIntervalSince1970: 1_700_000_000)
        let group = try TrashGroup(
            metadata: fixture.metadata, members: [member], removedAt: removedAt,
            removalCommand: .init(spaceID: fixture.metadata.spaceID, id: .init())
        )
        #expect(group.purgeAfter.timeIntervalSince(removedAt) == 2_592_000)
        try group.requireRestorable(at: group.purgeAfter.addingTimeInterval(-1), availableMembers: [member])
        #expect(throws: DomainValidationError.expired) {
            try group.requireRestorable(at: group.purgeAfter, availableMembers: [member])
        }
        #expect(throws: DomainValidationError.missingReference("trash group member")) {
            try group.requireRestorable(at: removedAt, availableMembers: [])
        }
    }

    @Test("Reviewed import admits a valid subset and rejects failed or duplicate selections")
    func validImportSubset() throws {
        let fixture = try LedgerFixture()
        let candidate = DraftCandidate(
            purpose: .expense, accountUnit: .init(spaceID: fixture.metadata.spaceID, id: fixture.unit.id),
            amount: try Money("10", currency: .eur),
            dates: try DateRoles(financialDate: try FinancialDate(year: 2026, month: 10, day: 3))
        )
        let valid = try ImportRow(metadata: fixture.metadata, stableSourceRowID: "row1", candidate: candidate)
        let failed = try ImportRow(
            metadata: fixture.metadata, stableSourceRowID: "row2", candidate: .init(),
            state: .failed([.init(field: "date", code: "invalid")])
        )
        let duplicate = try ImportRow(
            metadata: fixture.metadata, stableSourceRowID: "row3", candidate: candidate,
            state: .duplicate(.init(spaceID: fixture.metadata.spaceID, id: .init()))
        )
        let mapping = try ImportMapping(
            dateFormat: "yyyy-MM-dd", decimalSeparator: ".", expenseSign: .negative,
            fieldColumns: [.date: "D", .amount: "A"]
        )
        let source = try ImportSourceIdentity(sourceName: "Synthetic file", contentDigest: "synthetic-source")
        let batch = try ImportBatch(
            metadata: fixture.metadata, configuration: .init(source: source, mapping: mapping),
            rows: [valid, failed, duplicate]
        )
        #expect(try batch.selectedRows([valid.id], prior: []) == [valid])
        #expect(throws: DomainValidationError.invalidState("import selection")) {
            try batch.selectedRows([valid.id, failed.id], prior: [])
        }
        #expect(throws: DomainValidationError.invalidState("import selection")) {
            try batch.selectedRows([duplicate.id], prior: [])
        }
    }

    @Test("Many-to-many refund coverage cannot allocate more than received money")
    func aggregateRefundLimit() throws {
        let fixture = try LedgerFixture()
        let received = try Money("100", currency: .eur)
        let links = try ["60", "60"].map { value in
            try RefundLink(
                metadata: fixture.metadata,
                allocation: .init(refund: fixture.componentReference, amount: Money(value, currency: .eur)),
                received: received
            )
        }
        #expect(throws: DomainValidationError.outOfRange("refund allocations")) {
            try RefundLink.validateAllocations(links, refund: fixture.componentReference, received: received)
        }
    }

    @Test("Over-refund keeps all received cash and flags the purchase discrepancy")
    func overRefund() throws {
        let fixture = try LedgerFixture()
        let purchase = ScopedReference<EventComponent>(spaceID: fixture.metadata.spaceID, id: .init())
        let link = try RefundLink(
            metadata: fixture.metadata,
            allocation: .init(
                refund: fixture.componentReference, purchase: purchase, amount: Money("120", currency: .eur),
                coverageBasis: .init(purchaseMoney: Money("120", currency: .eur))),
            received: Money("120", currency: .eur)
        )
        #expect(
            try RefundLink.excess(of: [link], purchase: purchase, cost: Money("100", currency: .eur))
                == Money("20", currency: .eur))
        #expect(link.amount == (try Money("120", currency: .eur)))
        #expect(throws: DomainValidationError.outOfRange("refund allocation")) {
            try RefundLink(
                metadata: fixture.metadata,
                allocation: .init(refund: fixture.componentReference, amount: Money("121", currency: .eur)),
                received: Money("120", currency: .eur))
        }
    }
}
