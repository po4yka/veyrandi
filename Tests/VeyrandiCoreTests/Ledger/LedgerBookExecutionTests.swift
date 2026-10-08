import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger book execution")
struct LedgerBookExecutionTests {
    @Test("Empty book has no balances")
    func emptyRead() throws {
        let book = try LedgerBook(spaceID: SpaceID())
        #expect(try book.balances(asOf: FinancialDate(year: 2026, month: 10, day: 3)).isEmpty)
    }

    @Test("A book rejects an unresolved account unit")
    func unresolvedRead() throws {
        let fixture = try LedgerFixture()
        #expect(throws: DomainValidationError.missingReference("unit account")) {
            try LedgerBook(spaceID: fixture.metadata.spaceID, units: [fixture.unit])
        }
    }
    @Test("Duplicate openings and unresolved effects cannot form a read")
    func readIntegrity() throws {
        let fixture = try LedgerFixture()
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit,
            amount: Money("100", currency: .eur), date: FinancialDate(year: 2026, month: 10, day: 1))
        let otherOpening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit,
            amount: Money("90", currency: .eur), date: FinancialDate(year: 2026, month: 10, day: 2))
        #expect(throws: DomainValidationError.duplicateIdentity) {
            try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit],
                openings: [opening, otherOpening])
        }
        let event = try fixture.expense("10", date: FinancialDate(year: 2026, month: 10, day: 3))
        #expect(throws: DomainValidationError.missingReference("movement unit")) {
            try LedgerBook(spaceID: fixture.metadata.spaceID, accounts: [account], events: [event])
        }
    }

}

extension LedgerBookExecutionTests {
    @Test("An atomic creation becomes an anchored read")
    func acceptedCommand() throws {
        let fixture = try LedgerFixture()
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let event = try fixture.expense("20", date: day)
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "create"),
            operations: [.account(account), .unit(fixture.unit), .opening(opening), .event(event)],
            authorDeviceID: UUID())
        let result = try LedgerBook(spaceID: fixture.metadata.spaceID).applying(
            command, at: Date(timeIntervalSince1970: 100))
        #expect(
            try result.book.balance(for: event.movements[0].accountUnit, asOf: day).basis
                == .anchored(Money("80", currency: .eur)))
    }

    @Test("Replacement and replay change one effect and retain continuity after reconstruction")
    func replacementAndReplay() throws {
        let fixture = try LedgerFixture()
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let event = try fixture.expense("20", date: day)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], openings: [opening],
            events: [event])
        let replacementContent = try fixture.expense("15", date: day).content
        let replacement = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates, content: replacementContent)
        let target = LedgerEntityReference.event(.init(spaceID: fixture.metadata.spaceID, id: event.id))
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "replace", expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [.event(replacement)], authorDeviceID: UUID(), detailedHistory: true)
        let applied = try book.applying(command, at: Date(timeIntervalSince1970: 100))
        #expect(
            try applied.book.balance(for: event.movements[0].accountUnit, asOf: day).basis
                == .anchored(Money("85", currency: .eur)))
        let rebuilt = try LedgerBook(
            spaceID: applied.book.spaceID, generation: applied.book.generation,
            accounts: applied.book.accounts, units: applied.book.units, openings: applied.book.openings,
            events: applied.book.events, catalog: applied.book.catalog, execution: applied.book.execution)
        let replay = try rebuilt.applying(command, at: Date(timeIntervalSince1970: 200))
        #expect(replay.replayed)
        #expect(replay.book == rebuilt)
        #expect(replay.book.events[0].metadata.revision == Revision(1))
        #expect(replay.book.revisions.count == 1)
    }
}

extension LedgerBookExecutionTests {
    @Test("Whole-event trash retains prior archive state and has exact recovery expiry")
    func groupedRecovery() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let event = try fixture.expense("20", date: day, state: .archived)
        let target = LedgerEntityReference.event(.init(spaceID: fixture.metadata.spaceID, id: event.id))
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], openings: [opening],
            events: [event])
        let removal = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "remove", expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [.trashEvents([event.id])], authorDeviceID: UUID())
        let removed = try book.applying(removal, at: Date(timeIntervalSince1970: 100)).book
        #expect(
            try removed.balance(for: event.movements[0].accountUnit, asOf: day).basis
                == .anchored(Money("100", currency: .eur)))
        #expect(removed.events[0].components.allSatisfy { !$0.metadata.state.hasFinancialEffect })
        let group = try #require(removed.trash.first)
        let restoration = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "restore", expectedRevisions: [.init(target: target, revision: Revision(1))]),
            operations: [.restore(group.group.id)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.expired) { try removed.applying(restoration, at: group.group.purgeAfter) }
        let restored = try removed.applying(restoration, at: group.group.purgeAfter.addingTimeInterval(-1))
        #expect(restored.book.events[0].metadata.state == .archived)
        #expect(
            try restored.book.balance(for: event.movements[0].accountUnit, asOf: day).basis
                == .anchored(Money("80", currency: .eur)))
        #expect(try restored.book.applying(restoration, at: group.group.purgeAfter).replayed)
    }
}

extension LedgerBookExecutionTests {
    @Test("Active anchor wins over an older trashed anchor")
    func activeAnchorSelection() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let removedMetadata = try RecordMetadata.fixture(
            spaceID: fixture.metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0),
            state: .trashed(removedAt: Date(timeIntervalSince1970: 100)))
        let removed = try AccountOpening(
            metadata: removedMetadata, unit: fixture.unit, amount: Money("50", currency: .eur), date: day)
        let active = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], openings: [removed, active])
        #expect(try book.balance(for: active.accountUnit, asOf: day).basis == .anchored(Money("100", currency: .eur)))
    }

    @Test("Accepted classification requires a retained category")
    func categoryReference() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(
            id: fixture.unit.account.id, metadata: fixture.metadata, name: "Synthetic", type: .bank)
        let original = try fixture.expense("10", date: day)
        let split = try ClassificationSplit(
            metadata: fixture.metadata,
            component: .init(spaceID: fixture.metadata.spaceID, id: original.components[0].id),
            amount: Money("10", currency: .eur), category: .init(spaceID: fixture.metadata.spaceID, id: .init()))
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: original.dates,
            content: .init(components: original.components, movements: original.movements, classifications: [split]))
        #expect(throws: DomainValidationError.missingReference("classification category")) {
            try LedgerBook(
                spaceID: fixture.metadata.spaceID, accounts: [account], units: [fixture.unit], events: [event])
        }
    }
}

extension LedgerBookExecutionTests {
    /// Smoke test for the validator cost of F62. No time budget is set, so it cannot be red on slow code.
    @Test("A book with 1,500 events and 1,500 journal records accepts one more command")
    func largeBookAcceptsCommand() throws {
        let fixture = try LedgerExecutionFixture()
        let space = fixture.book.spaceID
        var events: [LedgerEvent] = []
        var journal: [LedgerCommandRecord] = []
        var revisions: [RevisionRecord] = []
        for index in 0..<1500 {
            let event = try fixture.ledger.expense("1", date: fixture.day)
            let target = LedgerEntityReference.event(.init(spaceID: space, id: event.id))
            let command = try LedgerCommand(
                identity: CommandIdentity(payloadDigest: "seed-\(index)"), operations: [.event(event)],
                authorDeviceID: UUID())
            let result = try CommandResult(
                id: .init(command.identity.operationID), metadata: fixture.ledger.metadata,
                identity: command.identity, outcome: .committed([target]))
            events.append(event)
            journal.append(try LedgerCommandRecord(command: command, result: result))
            revisions.append(
                try RevisionRecord(
                    target: target, revision: .initial, command: .init(spaceID: space, id: result.id),
                    authorDeviceID: command.authorDeviceID))
        }
        let book = try LedgerBook(
            spaceID: space, generation: Revision(1500), accounts: fixture.book.accounts, units: fixture.book.units,
            openings: fixture.book.openings, events: events,
            execution: .init(journal: journal, trash: [], revisions: revisions))
        let extra = try fixture.ledger.expense("2", date: fixture.day)
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "one-more"), operations: [.event(extra)], authorDeviceID: UUID())
        let applied = try book.applying(command, at: fixture.instant)
        #expect(applied.book.events.count == 1501)
        #expect(applied.book.journal.count == 1501)
    }
}

extension LedgerBookExecutionTests {
    @Test("A deposit exposure moves cash when created, stops when trashed and returns when restored")
    func depositExposureLifecycle() throws {
        let fixture = try LedgerExecutionFixture()
        let space = fixture.book.spaceID
        let component = try EventComponent(
            metadata: fixture.ledger.metadata, purpose: .depositExposure, amount: Money("40", currency: .eur))
        let movement = try AccountMovement(
            metadata: fixture.ledger.metadata, component: .init(spaceID: space, id: component.id),
            unit: fixture.ledger.unit, amount: Money("-40", currency: .eur))
        let event = try LedgerEvent(
            metadata: fixture.ledger.metadata, dates: .init(financialDate: fixture.day),
            content: .init(components: [component], movements: [movement]))
        let target = LedgerEntityReference.event(.init(spaceID: space, id: event.id))
        func cash(_ book: LedgerBook) throws -> BalanceBasis {
            try book.balance(for: movement.accountUnit, asOf: fixture.day).basis
        }
        // The opening holds 100 EUR, so the 40 EUR exposure leaves 60.
        let created = try fixture.book.applying(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "exposure"), operations: [.event(event)],
                authorDeviceID: UUID()),
            at: fixture.instant
        ).book
        #expect(try cash(created) == .anchored(Money("60", currency: .eur)))
        let removed = try created.applying(
            LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: "trash-exposure", expectedRevisions: [.init(target: target, revision: .initial)]),
                operations: [.trashEvents([event.id])], authorDeviceID: UUID()),
            at: fixture.instant
        ).book
        #expect(try cash(removed) == .anchored(Money("100", currency: .eur)))
        let group = try #require(removed.trash.first)
        let restored = try removed.applying(
            LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: "restore-exposure",
                    expectedRevisions: [.init(target: target, revision: Revision(1))]),
                operations: [.restore(group.group.id)], authorDeviceID: UUID()),
            at: fixture.instant
        ).book
        #expect(try cash(restored) == .anchored(Money("60", currency: .eur)))
    }
}
