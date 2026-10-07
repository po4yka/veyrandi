import Foundation
import Testing
import VeyrandiCore

/// Reads built only through the public `LedgerBook` initializer, with one violated invariant each.
@Suite("Ledger read integrity")
struct LedgerReadIntegrityTests {
    let fixture: LedgerExecutionFixture
    let removedAt = Date(timeIntervalSince1970: 50)

    init() throws { fixture = try LedgerExecutionFixture() }

    var spaceID: SpaceID { fixture.book.spaceID }
    var trashedMetadata: RecordMetadata {
        get throws {
            try RecordMetadata(
                spaceID: spaceID, createdAt: fixture.ledger.metadata.createdAt, state: .trashed(removedAt: removedAt))
        }
    }

    func trashedAccount() throws -> Account {
        try Account(id: fixture.ledger.unit.account.id, metadata: trashedMetadata, name: "Synthetic", type: .bank)
    }

    func trashedUnit() throws -> AccountUnit {
        let unit = fixture.ledger.unit
        return try AccountUnit(id: unit.id, metadata: trashedMetadata, account: unit.account, currency: unit.currency)
    }

    func book(
        accounts: [Account]? = nil, units: [AccountUnit]? = nil, openings: [AccountOpening] = [],
        events: [LedgerEvent] = [], catalog: LedgerCatalog = .init()
    ) throws -> LedgerBook {
        try LedgerBook(
            spaceID: spaceID, accounts: accounts ?? fixture.book.accounts, units: units ?? fixture.book.units,
            openings: openings, events: events, catalog: catalog)
    }

    @Test("An effective unit on a removed account fails the read")
    func removedUnitAccount() throws {
        let account = try trashedAccount()
        #expect(throws: DomainValidationError.invalidState("removed unit account")) {
            try book(accounts: [account])
        }
    }

    @Test("An effective opening on a removed unit fails the read")
    func removedOpeningUnit() throws {
        let unit = try trashedUnit()
        let opening = try AccountOpening(
            metadata: fixture.ledger.metadata, unit: unit, amount: Money("100", currency: .eur), date: fixture.day)
        #expect(throws: DomainValidationError.invalidState("removed opening unit")) {
            try book(units: [unit], openings: [opening])
        }
    }

    @Test("An effective movement on a removed unit fails the read")
    func removedMovementUnit() throws {
        let unit = try trashedUnit()
        let event = try fixture.ledger.expense("10", date: fixture.day)
        #expect(throws: DomainValidationError.invalidState("removed movement unit")) {
            try book(units: [unit], events: [event])
        }
    }

    @Test("An effective component on a removed counterparty fails the read")
    func removedCounterparty() throws {
        let metadata = fixture.ledger.metadata
        let counterparty = try Counterparty(id: .init(), metadata: trashedMetadata, name: "Synthetic merchant")
        let component = try EventComponent(
            metadata: metadata, purpose: .expense, amount: Money("10", currency: .eur),
            counterparty: .init(spaceID: spaceID, id: counterparty.id))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: spaceID, id: component.id), unit: fixture.ledger.unit,
            amount: Money("-10", currency: .eur))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day),
            content: .init(components: [component], movements: [movement]))
        #expect(throws: DomainValidationError.invalidState("removed component counterparty")) {
            try book(events: [event], catalog: .init(counterparties: [counterparty]))
        }
    }

    @Test("An effective classification on a removed category fails the read")
    func removedCategory() throws {
        let metadata = fixture.ledger.metadata
        let category = try Category(id: .init(), metadata: trashedMetadata, name: "Synthetic category")
        let original = try fixture.ledger.expense("10", date: fixture.day)
        let split = try ClassificationSplit(
            metadata: metadata, component: .init(spaceID: spaceID, id: original.components[0].id),
            amount: Money("10", currency: .eur), category: .init(spaceID: spaceID, id: category.id))
        let event = try LedgerEvent(
            metadata: metadata, dates: original.dates,
            content: .init(components: original.components, movements: original.movements, classifications: [split]))
        #expect(throws: DomainValidationError.invalidState("removed classification category")) {
            try book(events: [event], catalog: .init(categories: [category]))
        }
    }

    @Test("A balanced debt movement needs a credit-account side")
    func balancedDebtWithoutCreditSide() throws {
        let metadata = fixture.ledger.metadata
        let otherAccount = try Account(metadata: metadata, name: "Other", type: .bank)
        let otherUnit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: spaceID, id: otherAccount.id), currency: .eur)
        let component = try EventComponent(
            metadata: metadata, purpose: .debtPrincipal, amount: Money("100", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: spaceID, id: component.id)
        let movements = [
            try AccountMovement(
                metadata: metadata, component: reference, unit: fixture.ledger.unit,
                amount: Money("-100", currency: .eur)),
            try AccountMovement(
                metadata: metadata, component: reference, unit: otherUnit, amount: Money("100", currency: .eur)),
        ]
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day),
            content: .init(components: [component], movements: movements))
        #expect(throws: DomainValidationError.invalidValue("balanced debt credit side")) {
            try book(
                accounts: fixture.book.accounts + [otherAccount], units: fixture.book.units + [otherUnit],
                events: [event])
        }
    }
}

/// Reads rebuilt from stored execution state with one violated invariant each.
extension LedgerReadIntegrityTests {
    func command(
        _ label: String, _ operations: [LedgerCommandOperation], revisions: [ExpectedLedgerRevision] = []
    ) throws -> LedgerCommand {
        try LedgerCommand(
            identity: CommandIdentity(payloadDigest: label, expectedRevisions: revisions),
            operations: operations, authorDeviceID: UUID())
    }

    /// A book with one created event, and the same book after the event moved to trash.
    func createdAndRemoved() throws -> (event: LedgerEvent, created: LedgerBook, removed: LedgerBook) {
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let created = try fixture.book.applying(command("create", [.event(event)]), at: fixture.instant).book
        let target = LedgerEntityReference.event(.init(spaceID: spaceID, id: event.id))
        let removal = try command(
            "remove", [.trashEvents([event.id])], revisions: [.init(target: target, revision: .initial)])
        return (event, created, try created.applying(removal, at: fixture.instant).book)
    }

    func rebuilt(
        _ source: LedgerBook, generation: Revision? = nil, events: [LedgerEvent]? = nil,
        execution: LedgerExecutionState? = nil
    ) throws -> LedgerBook {
        try LedgerBook(
            spaceID: source.spaceID, generation: generation ?? source.generation, accounts: source.accounts,
            units: source.units, openings: source.openings, events: events ?? source.events,
            catalog: source.catalog, execution: execution ?? source.execution)
    }

    @Test("A generation below the journal length fails the read")
    func rewoundGeneration() throws {
        let (_, created, _) = try createdAndRemoved()
        #expect(throws: DomainValidationError.invalidState("rewound ledger generation")) {
            try rebuilt(created, generation: .initial)
        }
    }

    @Test("A trash entry whose events are not trashed in the same way fails the read")
    func wrongCurrentTrashEffects() throws {
        let (_, created, removed) = try createdAndRemoved()
        #expect(throws: DomainValidationError.invalidState("trash current effects")) {
            try rebuilt(removed, events: created.events)
        }
    }

    @Test("A trash entry without its removal command fails the read")
    func missingRemovalCommand() throws {
        let (_, _, removed) = try createdAndRemoved()
        let execution = LedgerExecutionState(
            journal: [removed.journal[0]], trash: removed.trash, revisions: removed.revisions)
        #expect(throws: DomainValidationError.missingReference("trash removal command")) {
            try rebuilt(removed, execution: execution)
        }
    }

    @Test("A revision record without its command fails the read")
    func missingRevisionCommand() throws {
        let (_, created, _) = try createdAndRemoved()
        let execution = LedgerExecutionState(journal: [], trash: [], revisions: created.revisions)
        #expect(throws: DomainValidationError.missingReference("revision command")) {
            try rebuilt(created, execution: execution)
        }
    }
}
