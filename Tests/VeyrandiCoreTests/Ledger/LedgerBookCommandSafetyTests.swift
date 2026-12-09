import Foundation
import Testing
import VeyrandiCore

@Suite("Ledger command safety")
struct LedgerBookCommandSafetyTests {
    @Test("Stale batch and changed typed payload cannot produce a second effect")
    func atomicFailureAndPayload() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let identity = try CommandIdentity(payloadDigest: "same-label")
        let command = try LedgerCommand(identity: identity, operations: [.event(event)], authorDeviceID: UUID())
        let accepted = try fixture.book.applying(command, at: fixture.instant).book
        let other = try fixture.ledger.expense("5", date: fixture.day)
        let changed = try LedgerCommand(
            identity: identity, operations: [.event(other)], authorDeviceID: command.authorDeviceID)
        #expect(throws: DomainValidationError.conflict) { try accepted.applying(changed, at: fixture.instant) }
        let ref = LedgerEntityReference.opening(fixture.opening.accountUnitOpeningReference)
        let stale = try CommandIdentity(
            payloadDigest: "batch", expectedRevisions: [.init(target: ref, revision: Revision(9))])
        let failure = try LedgerCommand(
            identity: stale, operations: [.event(other), .opening(fixture.opening)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.conflict) { try accepted.applying(failure, at: fixture.instant) }
        #expect(accepted.events.count == 1)
        #expect(accepted.journal.count == 1)
        #expect(accepted.generation == Revision(1))
        #expect(
            try accepted.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("80", currency: .eur)))
    }

    @Test("Opening correction reanchors once and negative balances expose a separate deficit")
    func openingAndDeficit() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("120", date: fixture.day)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts,
            units: fixture.book.units, openings: fixture.book.openings, events: [event])
        let result = try book.balance(for: fixture.opening.accountUnit, asOf: fixture.day)
        #expect(result.basis == .anchored(try Money("-20", currency: .eur)))
        #expect(result.deficit == (try Money("20", currency: .eur)))
        let future = try fixture.day.adding(days: 1)
        let updated = try AccountOpening(
            id: fixture.opening.id, metadata: fixture.ledger.metadata,
            unit: fixture.ledger.unit, amount: Money("50", currency: .eur), date: future)
        let ref = LedgerEntityReference.opening(fixture.opening.accountUnitOpeningReference)
        let identity = try CommandIdentity(
            payloadDigest: "opening", expectedRevisions: [.init(target: ref, revision: .initial)])
        let command = try LedgerCommand(identity: identity, operations: [.opening(updated)], authorDeviceID: UUID())
        let replacement = try book.applying(command, at: fixture.instant).book
        #expect(
            try replacement.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis == .unknownBeforeOpening)
        #expect(
            try replacement.balance(for: fixture.opening.accountUnit, asOf: future).basis
                == .anchored(Money("50", currency: .eur)))
        #expect(try replacement.applying(command, at: fixture.instant).book == replacement)
    }

    @Test("Catalog creation and category rename keep accepted classification identity")
    func catalogCommands() throws {
        let fixture = try LedgerExecutionFixture()
        let category = try Category(metadata: fixture.ledger.metadata, name: "Synthetic category", color: .housing)
        let counterparty = try Counterparty(metadata: fixture.ledger.metadata, name: "Synthetic merchant")
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "catalog"),
            operations: [.category(category), .counterparty(counterparty)], authorDeviceID: UUID())
        let first = try fixture.book.applying(command, at: fixture.instant).book
        let renamed = try Category(id: category.id, metadata: category.metadata, name: "Renamed", color: .housing)
        let target = LedgerEntityReference.category(.init(spaceID: first.spaceID, id: category.id))
        let identity = try CommandIdentity(
            payloadDigest: "rename", expectedRevisions: [.init(target: target, revision: .initial)])
        let rename = try LedgerCommand(identity: identity, operations: [.category(renamed)], authorDeviceID: UUID())
        let second = try first.applying(rename, at: fixture.instant).book
        #expect(second.catalog.categories[0].id == category.id)
        #expect(second.catalog.categories[0].metadata.revision == Revision(1))
        #expect(second.catalog.counterparties[0].id == counterparty.id)
    }
}

extension LedgerBookCommandSafetyTests {
    private static let wide = "499999999999999999999999999999999999.99"

    private func command(_ label: String, _ operations: [LedgerCommandOperation]) throws -> LedgerCommand {
        try LedgerCommand(
            identity: CommandIdentity(payloadDigest: label), operations: operations, authorDeviceID: UUID())
    }

    @Test("A command whose unit total needs more than 38 digits fails and leaves the book equal")
    func unrepresentableTotalFailsAtomically() throws {
        let fixture = try LedgerExecutionFixture()
        let first = try fixture.ledger.expense(Self.wide, date: fixture.day)
        let accepted = try fixture.book.applying(command("first", [.event(first)]), at: fixture.instant).book
        let second = try fixture.ledger.expense(Self.wide, date: fixture.day)
        #expect(throws: DomainValidationError.precisionLoss) {
            try accepted.applying(command("second", [.event(second)]), at: fixture.instant)
        }
        #expect(accepted.events.map(\.id) == [first.id])
        #expect(accepted.generation == Revision(1))
        #expect(
            try accepted.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("-499999999999999999999999999999999899.99", currency: .eur)))
    }

    @Test("Ordinary totals are accepted")
    func representableTotalsPass() throws {
        let fixture = try LedgerExecutionFixture()
        let events = try ["20", "30.50"].map { try fixture.ledger.expense($0, date: fixture.day) }
        let book = try fixture.book.applying(
            command("ordinary", events.map { .event($0) }), at: fixture.instant
        ).book
        #expect(
            try book.balance(for: fixture.opening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("49.50", currency: .eur)))
    }

    @Test("A trashed oversized event does not count and its restore fails atomically")
    func trashedOversizedEventDoesNotCount() throws {
        let fixture = try LedgerExecutionFixture()
        let first = try fixture.ledger.expense(Self.wide, date: fixture.day)
        let created = try fixture.book.applying(command("first", [.event(first)]), at: fixture.instant).book
        let target = LedgerEntityReference.event(.init(spaceID: created.spaceID, id: first.id))
        let removal = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "remove", expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [.trashEvents([first.id])], authorDeviceID: UUID())
        let removed = try created.applying(removal, at: fixture.instant).book
        let second = try fixture.ledger.expense(Self.wide, date: fixture.day)
        let both = try removed.applying(command("second", [.event(second)]), at: fixture.instant).book
        let group = try #require(both.trash.first)
        let restoration = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "restore", expectedRevisions: [.init(target: target, revision: Revision(1))]),
            operations: [.restore(group.group.id)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.precisionLoss) {
            try both.applying(restoration, at: fixture.instant.addingTimeInterval(1))
        }
        #expect(both.trash.count == 1)
    }
}

extension LedgerBookCommandSafetyTests {
    @Test("An equivalent retry with reordered expected revisions replays; another device or reason conflicts")
    func equivalentRetryBinding() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let created = try fixture.book.applying(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "create"), operations: [.event(event)],
                authorDeviceID: UUID()), at: fixture.instant
        ).book
        let eventTarget = LedgerEntityReference.event(.init(spaceID: created.spaceID, id: event.id))
        let openingTarget = LedgerEntityReference.opening(fixture.opening.accountUnitOpeningReference)
        let revisions = [
            ExpectedLedgerRevision(target: eventTarget, revision: Revision(0)),
            ExpectedLedgerRevision(target: openingTarget, revision: Revision(0)),
        ]
        let operationID = UUID()
        let device = UUID()
        let replacement = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: fixture.ledger.expense("15", date: fixture.day).content)
        func retry(revisions: [ExpectedLedgerRevision], device: UUID, reason: String?) throws -> LedgerCommand {
            try LedgerCommand(
                identity: CommandIdentity(
                    operationID: operationID, payloadDigest: "edit", expectedRevisions: revisions),
                operations: [.event(replacement), .opening(fixture.opening)], authorDeviceID: device, reason: reason)
        }
        let original = try retry(revisions: revisions, device: device, reason: "typo")
        let applied = try created.applying(original, at: fixture.instant)
        #expect(!applied.replayed)
        let reordered = try retry(revisions: revisions.reversed(), device: device, reason: "typo")
        let replay = try applied.book.applying(reordered, at: fixture.instant.addingTimeInterval(9))
        #expect(replay.replayed)
        #expect(replay.book == applied.book)
        #expect(replay.result == applied.result)
        let otherDevice = try retry(revisions: revisions, device: UUID(), reason: "typo")
        #expect(throws: DomainValidationError.conflict) { try applied.book.applying(otherDevice, at: fixture.instant) }
        let otherReason = try retry(revisions: revisions, device: device, reason: "other")
        #expect(throws: DomainValidationError.conflict) { try applied.book.applying(otherReason, at: fixture.instant) }
    }
}

extension LedgerBookCommandSafetyTests {
    @Test("Two removal operations in one command fail, while one operation may name both events")
    func multipleRemovalOperations() throws {
        let fixture = try LedgerExecutionFixture()
        let events = try ["20", "5"].map { try fixture.ledger.expense($0, date: fixture.day) }
        let created = try fixture.book.applying(command("create", events.map { .event($0) }), at: fixture.instant).book
        let expected = events.map {
            ExpectedLedgerRevision(
                target: .event(.init(spaceID: created.spaceID, id: $0.id)), revision: .initial)
        }
        func removal(_ operations: [LedgerCommandOperation]) throws -> LedgerCommand {
            try LedgerCommand(
                identity: CommandIdentity(payloadDigest: "remove", expectedRevisions: expected),
                operations: operations, authorDeviceID: UUID())
        }
        let split = try removal(events.map { .trashEvents([$0.id]) })
        #expect(throws: DomainValidationError.invalidValue("multiple event removals")) {
            try created.applying(split, at: fixture.instant)
        }
        #expect(created.trash.isEmpty)
        let joint = try created.applying(removal([.trashEvents(Set(events.map(\.id)))]), at: fixture.instant).book
        #expect(joint.trash.count == 1)
        #expect(joint.events.allSatisfy { !$0.metadata.state.hasFinancialEffect })
    }
}

extension LedgerBookCommandSafetyTests {
    private struct GuardScenario {
        let fixture: LedgerExecutionFixture
        let event: LedgerEvent
        let created: LedgerBook
        let removed: LedgerBook

        init() throws {
            fixture = try LedgerExecutionFixture()
            event = try fixture.ledger.expense("20", date: fixture.day)
            created = try fixture.book.applying(
                LedgerCommand(
                    identity: CommandIdentity(payloadDigest: "create"), operations: [.event(event)],
                    authorDeviceID: UUID()), at: fixture.instant
            ).book
            let eventTarget = LedgerEntityReference.event(.init(spaceID: fixture.book.spaceID, id: event.id))
            let removal = try LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: "remove", expectedRevisions: [.init(target: eventTarget, revision: .initial)]),
                operations: [.trashEvents([event.id])], authorDeviceID: UUID())
            removed = try created.applying(removal, at: fixture.instant).book
        }

        var target: LedgerEntityReference { .event(.init(spaceID: created.spaceID, id: event.id)) }

        func command(
            _ operations: [LedgerCommandOperation], revisions: [ExpectedLedgerRevision] = []
        ) throws -> LedgerCommand {
            try LedgerCommand(
                identity: CommandIdentity(payloadDigest: "guard", expectedRevisions: revisions),
                operations: operations, authorDeviceID: UUID())
        }

        func rejects(
            _ book: LedgerBook, _ command: LedgerCommand, with error: DomainValidationError,
            at instant: Date? = nil, sourceLocation: SourceLocation = #_sourceLocation
        ) throws {
            let before = book
            #expect(throws: error, sourceLocation: sourceLocation) {
                try book.applying(command, at: instant ?? fixture.instant.addingTimeInterval(10))
            }
            #expect(book == before, sourceLocation: sourceLocation)
        }
    }

    @Test("An empty command is rejected")
    func emptyCommand() throws {
        #expect(throws: DomainValidationError.invalidValue("empty ledger command")) {
            try LedgerCommand(identity: CommandIdentity(payloadDigest: "empty"), operations: [], authorDeviceID: UUID())
        }
    }

    @Test("A command that repeats a target is rejected")
    func duplicateTarget() throws {
        let scenario = try GuardScenario()
        let other = try scenario.fixture.ledger.expense("5", date: scenario.fixture.day)
        try scenario.rejects(
            scenario.created, scenario.command([.event(other), .event(other)]), with: .duplicateIdentity)
    }

    @Test("An omitted or extra expected revision is rejected")
    func expectedRevisionSet() throws {
        let scenario = try GuardScenario()
        let correction = try LedgerEvent(
            id: scenario.event.id, metadata: scenario.event.metadata, dates: scenario.event.dates,
            content: scenario.fixture.ledger.expense("15", date: scenario.fixture.day).content)
        try scenario.rejects(scenario.created, scenario.command([.event(correction)]), with: .conflict)
        let extra = ExpectedLedgerRevision(
            target: .opening(scenario.fixture.opening.accountUnitOpeningReference), revision: .initial)
        let fresh = try scenario.fixture.ledger.expense("5", date: scenario.fixture.day)
        try scenario.rejects(scenario.created, scenario.command([.event(fresh)], revisions: [extra]), with: .conflict)
    }

    @Test("An empty, missing or already removed event cannot be removed")
    func removalGuards() throws {
        let scenario = try GuardScenario()
        try scenario.rejects(
            scenario.created, scenario.command([.trashEvents([])]), with: .invalidValue("empty event removal"))
        try scenario.rejects(
            scenario.created, scenario.command([.trashEvents([.init()])]), with: .missingReference("removed event"))
        let known = [ExpectedLedgerRevision(target: scenario.target, revision: Revision(1))]
        try scenario.rejects(
            scenario.removed, scenario.command([.trashEvents([scenario.event.id])], revisions: known),
            with: .invalidState("already removed event"))
    }

    @Test("A restore needs an existing group and an unchanged trashed event")
    func restoreGuards() throws {
        let scenario = try GuardScenario()
        try scenario.rejects(
            scenario.removed, scenario.command([.restore(.init())]), with: .missingReference("trash group"))
        let group = try #require(scenario.removed.trash.first)
        let trashed = scenario.removed.events[0]
        let drifted = try LedgerEvent(
            id: trashed.id, metadata: trashed.metadata,
            dates: DateRoles(
                financialDate: scenario.fixture.day.adding(days: 1), recordedAt: Date(timeIntervalSince1970: 0)),
            content: trashed.content)
        let rebuilt = try LedgerBook(
            spaceID: scenario.removed.spaceID, generation: scenario.removed.generation,
            accounts: scenario.removed.accounts, units: scenario.removed.units, openings: scenario.removed.openings,
            events: [drifted], catalog: scenario.removed.catalog, execution: scenario.removed.execution)
        let known = [ExpectedLedgerRevision(target: scenario.target, revision: Revision(1))]
        try scenario.rejects(
            rebuilt, scenario.command([.restore(group.group.id)], revisions: known), with: .conflict)
    }

    @Test("A removed event cannot be corrected and a removed record cannot be written directly")
    func removedRecordGuards() throws {
        let scenario = try GuardScenario()
        let known = [ExpectedLedgerRevision(target: scenario.target, revision: Revision(1))]
        try scenario.rejects(
            scenario.removed, scenario.command([.event(scenario.removed.events[0])], revisions: known),
            with: .invalidState("correction of removed event"))
        let trashed = try scenario.fixture.ledger.expense(
            "5", date: scenario.fixture.day, state: .trashed(removedAt: scenario.fixture.instant))
        try scenario.rejects(
            scenario.created, scenario.command([.event(trashed)]), with: .invalidState("direct removed record"))
    }

    @Test("A matching revision stays writable when the clock moves backwards")
    func earlierInstant() throws {
        let scenario = try GuardScenario()
        let known = [ExpectedLedgerRevision(target: scenario.target, revision: .initial)]
        let earlier = scenario.fixture.instant.addingTimeInterval(-1)
        let command = try scenario.command([.event(scenario.event)], revisions: known)
        let applied = try scenario.created.applying(command, at: earlier)
        let current = try #require(applied.book.events.first)
        #expect(current.metadata.revision == Revision(1))
        #expect(current.metadata.updatedAt == scenario.created.events.first?.metadata.updatedAt)
        #expect(applied.result.metadata.createdAt == earlier)
        #expect(try applied.book.applying(command, at: earlier).replayed)
    }
}

struct LedgerExecutionFixture {
    let ledger: LedgerFixture
    let day: FinancialDate
    let instant = Date(timeIntervalSince1970: 100)
    let opening: AccountOpening
    let book: LedgerBook

    init() throws {
        ledger = try LedgerFixture()
        day = try FinancialDate(year: 2026, month: 10, day: 3)
        let account = try Account(id: ledger.unit.account.id, metadata: ledger.metadata, name: "Synthetic", type: .bank)
        opening = try AccountOpening(
            metadata: ledger.metadata, unit: ledger.unit, amount: Money("100", currency: .eur), date: day)
        book = try LedgerBook(
            spaceID: ledger.metadata.spaceID, accounts: [account], units: [ledger.unit], openings: [opening])
    }
}

extension AccountOpening {
    var accountUnitOpeningReference: ScopedReference<AccountOpening> {
        .init(spaceID: metadata.spaceID, id: id)
    }
}
