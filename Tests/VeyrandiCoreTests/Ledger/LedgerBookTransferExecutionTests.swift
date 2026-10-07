import Foundation
import Testing
import VeyrandiCore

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

/// Bilateral side events: no paired command exists, so edit, trash and restore fail closed (F75).
extension LedgerBookTransferExecutionTests {
    private static let pairedCommandRequired = DomainValidationError.invalidState(
        "bilateral side requires a paired command")

    private struct SideIdentity {
        var event = EntityID<LedgerEvent>()
        var component = EntityID<EventComponent>()
        var movement = EntityID<AccountMovement>()
    }

    private func side(
        _ fixture: LedgerExecutionFixture, identity: SideIdentity = .init(), amount: String = "100",
        correlation: EntityID<CrossSpaceTransfer> = .init(), direction: TransferDirection = .outgoing,
        metadata: RecordMetadata? = nil
    ) throws -> LedgerEvent {
        let metadata = metadata ?? fixture.ledger.metadata
        let signed = direction == .outgoing ? "-" + amount : amount
        let principal = try EventComponent(
            id: identity.component, metadata: metadata, purpose: .transferPrincipal,
            amount: Money(amount, currency: .eur))
        let movement = try AccountMovement(
            id: identity.movement, metadata: metadata,
            component: .init(spaceID: fixture.book.spaceID, id: principal.id), unit: fixture.ledger.unit,
            amount: Money(signed, currency: .eur))
        return try LedgerEvent(
            id: identity.event, metadata: metadata,
            dates: .init(financialDate: fixture.day, recordedAt: metadata.createdAt),
            content: .init(
                components: [principal], movements: [movement],
                annotations: .init(transferTopology: .bilateralSide(correlation: correlation, direction: direction))))
    }

    private func command(
        _ label: String, _ operations: [LedgerCommandOperation], revisions: [ExpectedLedgerRevision] = []
    ) throws -> LedgerCommand {
        try LedgerCommand(
            identity: CommandIdentity(payloadDigest: label, expectedRevisions: revisions),
            operations: operations, authorDeviceID: UUID())
    }

    @Test("Creating a bilateral side event succeeds")
    func createSide() throws {
        let fixture = try LedgerExecutionFixture()
        let event = try side(fixture)
        let book = try fixture.book.applying(command("create-side", [.event(event)]), at: fixture.instant).book
        #expect(book.events.map(\.id) == [event.id])
    }

    @Test("A bilateral side event cannot be edited, trashed or replaced by a local event")
    func sideMutationsFailClosed() throws {
        let fixture = try LedgerExecutionFixture()
        let identity = SideIdentity()
        let event = try side(fixture, identity: identity)
        let created = try fixture.book.applying(command("create-side", [.event(event)]), at: fixture.instant).book
        let target = LedgerEntityReference.event(.init(spaceID: created.spaceID, id: event.id))
        let expected = [ExpectedLedgerRevision(target: target, revision: .initial)]
        let edited = try side(fixture, identity: identity, amount: "90")
        #expect(throws: Self.pairedCommandRequired) {
            try created.applying(command("edit-side", [.event(edited)], revisions: expected), at: fixture.instant)
        }
        #expect(throws: Self.pairedCommandRequired) {
            try created.applying(
                command("trash-side", [.trashEvents([event.id])], revisions: expected), at: fixture.instant)
        }
        let local = try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: fixture.ledger.expense("20", date: fixture.day).content)
        #expect(throws: Self.pairedCommandRequired) {
            try created.applying(command("localize-side", [.event(local)], revisions: expected), at: fixture.instant)
        }
        #expect(created.events.map(\.id) == [event.id])
        #expect(created.journal.count == 1)
    }

    @Test("A local event cannot become a bilateral side event")
    func localEventCannotBecomeSide() throws {
        let fixture = try LedgerExecutionFixture()
        let local = try fixture.ledger.expense("20", date: fixture.day)
        let created = try fixture.book.applying(command("create-local", [.event(local)]), at: fixture.instant).book
        let target = LedgerEntityReference.event(.init(spaceID: created.spaceID, id: local.id))
        let converted = try side(
            fixture,
            identity: .init(event: local.id, component: local.components[0].id, movement: local.movements[0].id))
        #expect(throws: Self.pairedCommandRequired) {
            try created.applying(
                command(
                    "convert-local", [.event(converted)], revisions: [.init(target: target, revision: .initial)]),
                at: fixture.instant)
        }
        #expect(created.journal.count == 1)
    }

    @Test("A group that holds a bilateral side event cannot be restored")
    func sideRestoreFailsClosed() throws {
        let fixture = try LedgerExecutionFixture()
        let space = fixture.book.spaceID
        let removedAt = fixture.instant
        let identity = SideIdentity()
        let correlation = EntityID<CrossSpaceTransfer>()
        let prior = try side(fixture, identity: identity, correlation: correlation)
        let trashedMetadata = try RecordMetadata(
            spaceID: space, revision: Revision(1), createdAt: fixture.ledger.metadata.createdAt,
            updatedAt: removedAt, state: .trashed(removedAt: removedAt))
        let trashed = try side(fixture, identity: identity, correlation: correlation, metadata: trashedMetadata)
        let target = LedgerEntityReference.event(.init(spaceID: space, id: prior.id))
        let removal = try command(
            "trash-side", [.trashEvents([prior.id])], revisions: [.init(target: target, revision: .initial)])
        let result = try CommandResult(
            id: .init(removal.identity.operationID), metadata: fixture.ledger.metadata, identity: removal.identity,
            outcome: .committed([target]))
        let reference = ScopedReference<CommandResult>(spaceID: space, id: result.id)
        let members: Set<LedgerEntityReference> = [
            target, .component(.init(spaceID: space, id: identity.component)),
            .movement(.init(spaceID: space, id: identity.movement)),
        ]
        let group = try TrashGroup(
            id: .init(result.id.rawValue), metadata: fixture.ledger.metadata, members: members,
            removedAt: removedAt, removalCommand: reference)
        let book = try LedgerBook(
            spaceID: space, generation: Revision(1), accounts: fixture.book.accounts, units: fixture.book.units,
            openings: fixture.book.openings, events: [trashed],
            execution: .init(
                journal: [try LedgerCommandRecord(command: removal, result: result)],
                trash: [try LedgerTrashEntry(group: group, priorEvents: [prior])],
                revisions: [
                    try RevisionRecord(
                        target: target, revision: Revision(1), command: reference, authorDeviceID: UUID())
                ]))
        let restore = try command(
            "restore-side", [.restore(group.id)], revisions: [.init(target: target, revision: Revision(1))])
        #expect(throws: Self.pairedCommandRequired) {
            try book.applying(restore, at: removedAt.addingTimeInterval(10))
        }
        #expect(book.trash.count == 1)
    }

    @Test("One correlation and direction names at most one effective side event")
    func sideCorrelationIsUnique() throws {
        let fixture = try LedgerExecutionFixture()
        let correlation = EntityID<CrossSpaceTransfer>()
        let first = try side(fixture, correlation: correlation)
        let second = try side(fixture, correlation: correlation)
        func book(_ events: [LedgerEvent]) throws -> LedgerBook {
            try LedgerBook(
                spaceID: fixture.book.spaceID, accounts: fixture.book.accounts, units: fixture.book.units,
                openings: fixture.book.openings, events: events)
        }
        #expect(throws: DomainValidationError.duplicateIdentity) { try book([first, second]) }
        let other = try side(fixture, correlation: .init())
        #expect(try book([first, other]).events.count == 2)
    }
}
