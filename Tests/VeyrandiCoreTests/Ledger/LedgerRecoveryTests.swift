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
            dates: try DateRoles(
                financialDate: try FinancialDate(year: 2026, month: 10, day: 3),
                recordedAt: Date(timeIntervalSince1970: 0))
        )
        let draft = try Draft(metadata: fixture.metadata, candidate: candidate)
        #expect(throws: DomainValidationError.invalidValue("positive money required")) { try draft.requireComplete() }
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

    @Test("A blank payload digest is rejected")
    func blankDigestRejected() {
        for digest in ["", " ", "\n", " \t\n "] {
            #expect(throws: DomainValidationError.invalidValue("payload digest")) {
                try CommandIdentity(payloadDigest: digest)
            }
        }
    }

    @Test("Replay ignores the order of expected revisions and conflicts on a changed set")
    func replayIgnoresRevisionOrder() throws {
        let fixture = try LedgerFixture()
        let space = fixture.metadata.spaceID
        let first = ExpectedLedgerRevision(target: .event(.init(spaceID: space, id: .init())), revision: .initial)
        let second = ExpectedLedgerRevision(target: .unit(.init(spaceID: space, id: .init())), revision: Revision(2))
        let identity = try CommandIdentity(payloadDigest: "synthetic-A", expectedRevisions: [first, second])
        let target = LedgerEntityReference.event(.init(spaceID: space, id: .init()))
        let result = try CommandResult(metadata: fixture.metadata, identity: identity, outcome: .committed([target]))
        let reordered = try CommandIdentity(
            operationID: identity.operationID, payloadDigest: "synthetic-A", expectedRevisions: [second, first])
        #expect(reordered == identity)
        #expect(reordered.hashValue == identity.hashValue)
        #expect(try result.replay(reordered, spaceID: space) == .committed([target]))
        let changed = try CommandIdentity(
            operationID: identity.operationID, payloadDigest: "synthetic-A", expectedRevisions: [first])
        #expect(throws: DomainValidationError.conflict) { try result.replay(changed, spaceID: space) }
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
            dates: try DateRoles(
                financialDate: try FinancialDate(year: 2026, month: 10, day: 3),
                recordedAt: Date(timeIntervalSince1970: 0))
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

extension LedgerRecoveryTests {
    private func command(
        _ label: String, _ operations: [LedgerCommandOperation], revisions: [ExpectedLedgerRevision] = []
    ) throws -> LedgerCommand {
        try LedgerCommand(
            identity: CommandIdentity(payloadDigest: label, expectedRevisions: revisions),
            operations: operations, authorDeviceID: UUID())
    }

    private func references(of event: LedgerEvent) -> Set<LedgerEntityReference> {
        let space = event.metadata.spaceID
        return Set(
            [.event(.init(spaceID: space, id: event.id))]
                + event.components.map { .component(.init(spaceID: space, id: $0.id)) }
                + event.movements.map { .movement(.init(spaceID: space, id: $0.id)) }
                + event.content.classifications.map { .classification(.init(spaceID: space, id: $0.id)) })
    }

    @Test("An adapter rebuilds replay, trash and revision state from independently built records")
    func rebuildFromIndependentRecords() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let target = LedgerEntityReference.event(.init(spaceID: fixture.book.spaceID, id: event.id))
        let created = try fixture.book.applying(command("create", [.event(event)]), at: fixture.instant).book
        let removal = try command(
            "remove", [.trashEvents([event.id])], revisions: [.init(target: target, revision: .initial)])
        let removed = try created.applying(removal, at: fixture.instant).book
        let stored = removed.execution
        let journal = try stored.journal.map { record in
            let result = try CommandResult(
                id: .init(record.result.id.rawValue), metadata: record.result.metadata,
                identity: record.command.identity, outcome: record.result.outcome)
            return try LedgerCommandRecord(command: record.command, result: result)
        }
        let trash = try stored.trash.map { try LedgerTrashEntry(group: $0.group, priorEvents: $0.priorEvents) }
        let rebuilt = try LedgerBook(
            spaceID: removed.spaceID, generation: removed.generation, accounts: removed.accounts,
            units: removed.units, openings: removed.openings, events: removed.events, catalog: removed.catalog,
            execution: .init(journal: journal, trash: trash, revisions: stored.revisions))
        #expect(rebuilt == removed)
        let replay = try rebuilt.applying(removal, at: fixture.instant.addingTimeInterval(5))
        #expect(replay.replayed)
        #expect(replay.result == journal[1].result)
        let group = try #require(rebuilt.trash.first)
        let restoration = try command(
            "restore", [.restore(group.group.id)], revisions: [.init(target: target, revision: Revision(1))])
        let restored = try rebuilt.applying(restoration, at: fixture.instant.addingTimeInterval(5)).book
        #expect(restored.events[0].metadata.state == .active)
        #expect(restored.trash.isEmpty)
    }

    @Test("A command record rejects a result with another identity or another ID than the operation")
    func commandRecordPairChecks() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let original = try command("create", [.event(event)])
        let applied = try fixture.book.applying(original, at: fixture.instant)
        #expect(try LedgerCommandRecord(command: original, result: applied.result).result == applied.result)
        let otherIdentity = try CommandIdentity(operationID: original.identity.operationID, payloadDigest: "other")
        let otherResult = try CommandResult(
            id: applied.result.id, metadata: applied.result.metadata, identity: otherIdentity,
            outcome: applied.result.outcome)
        #expect(throws: DomainValidationError.conflict) {
            try LedgerCommandRecord(command: original, result: otherResult)
        }
        let strayResult = try CommandResult(
            metadata: applied.result.metadata, identity: original.identity, outcome: applied.result.outcome)
        #expect(throws: DomainValidationError.invalidState("command result identity")) {
            try LedgerCommandRecord(command: original, result: strayResult)
        }
    }

    @Test("A trash entry rejects mismatched members, duplicate prior events and a removed prior event")
    func trashEntryPairChecks() throws {
        let fixture = try LedgerExecutionFixture()
        let day = fixture.day
        let first = try fixture.ledger.expense("20", date: day)
        let second = try fixture.ledger.expense("5", date: day)
        let removedState = LifecycleState.trashed(removedAt: fixture.instant)
        let removed = try fixture.ledger.expense("7", date: day, state: removedState)
        let space = fixture.book.spaceID
        func group(_ members: Set<LedgerEntityReference>) throws -> TrashGroup {
            try TrashGroup(
                metadata: fixture.ledger.metadata, members: members, removedAt: fixture.instant,
                removalCommand: .init(spaceID: space, id: .init()))
        }
        let entry = try LedgerTrashEntry(group: group(references(of: first)), priorEvents: [first])
        #expect(entry.priorEvents == [first])
        let invalid = DomainValidationError.invalidState("trash prior effects")
        #expect(throws: invalid) {
            try LedgerTrashEntry(group: group(references(of: second)), priorEvents: [first])
        }
        #expect(throws: invalid) {
            try LedgerTrashEntry(group: group(references(of: first)), priorEvents: [first, first])
        }
        #expect(throws: invalid) {
            try LedgerTrashEntry(group: group(references(of: removed)), priorEvents: [removed])
        }
    }
}

extension LedgerRecoveryTests {
    @Test("A restore before the removal is a clock error; the window ends exactly at purgeAfter")
    func restoreClockBoundaries() throws {
        let fixture = try LedgerFixture()
        let removedAt = Date(timeIntervalSince1970: 1_000)
        let member = LedgerEntityReference.event(.init(spaceID: fixture.metadata.spaceID, id: .init()))
        let group = try TrashGroup(
            metadata: fixture.metadata, members: [member], removedAt: removedAt,
            removalCommand: .init(spaceID: fixture.metadata.spaceID, id: .init()))
        #expect(throws: DomainValidationError.invalidValue("restore before removal")) {
            try group.requireRestorable(at: removedAt.addingTimeInterval(-1), availableMembers: [member])
        }
        try group.requireRestorable(at: removedAt, availableMembers: [member])
        try group.requireRestorable(at: group.purgeAfter.addingTimeInterval(-1), availableMembers: [member])
        #expect(throws: DomainValidationError.expired) {
            try group.requireRestorable(at: group.purgeAfter, availableMembers: [member])
        }
    }

    @Test("A restore command before the removal instant fails; at the removal instant it succeeds")
    func restoreCommandClock() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let target = LedgerEntityReference.event(.init(spaceID: fixture.book.spaceID, id: event.id))
        let created = try fixture.book.applying(command("create", [.event(event)]), at: fixture.instant).book
        let removal = try command(
            "remove", [.trashEvents([event.id])], revisions: [.init(target: target, revision: .initial)])
        let removedAt = fixture.instant.addingTimeInterval(10)
        let removed = try created.applying(removal, at: removedAt).book
        let group = try #require(removed.trash.first).group.id
        let restoration = try command(
            "restore", [.restore(group)], revisions: [.init(target: target, revision: Revision(1))])
        #expect(throws: DomainValidationError.invalidValue("restore before removal")) {
            try removed.applying(restoration, at: removedAt.addingTimeInterval(-1))
        }
        #expect(try removed.applying(restoration, at: removedAt).book.trash.isEmpty)
    }
}
