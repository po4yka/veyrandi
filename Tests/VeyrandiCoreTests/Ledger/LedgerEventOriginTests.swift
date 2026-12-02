import Foundation
import Testing
import VeyrandiCore

@Suite("Origin of a ledger event")
struct LedgerEventOriginTests {
    private let ledger: LedgerFixture
    private let day: FinancialDate
    private let origin: LedgerEventOrigin
    private let instant = Date(timeIntervalSince1970: 100)

    init() throws {
        ledger = try LedgerFixture()
        day = try FinancialDate(year: 2026, month: 10, day: 3)
        origin = try LedgerEventOrigin(agent: "Laptop agent")
    }

    private func copy(_ event: LedgerEvent, note: String? = nil, origin: LedgerEventOrigin?) throws -> LedgerEvent {
        try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: .init(
                components: event.components, movements: event.movements, annotations: .init(note: note)),
            origin: origin)
    }

    private func book(_ events: [LedgerEvent]) throws -> LedgerBook {
        let opening = try AccountOpening(
            metadata: ledger.metadata, unit: ledger.unit, amount: Money("100", currency: .eur), date: day)
        return try LedgerBook(spaceID: ledger.metadata.spaceID).applying(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "create"),
                operations: [.account(ledger.account), .unit(ledger.unit), .opening(opening)]
                    + events.map { .event($0) }, authorDeviceID: UUID()),
            at: instant
        ).book
    }

    @Test("The agent name is a label of at most 60 characters")
    func agentNameLimits() throws {
        #expect(try LedgerEventOrigin(agent: "  Laptop agent ").agent == "Laptop agent")
        #expect(try LedgerEventOrigin(agent: String(repeating: "a", count: 60)).agent.count == 60)
        #expect(throws: DomainValidationError.self) { try LedgerEventOrigin(agent: " ") }
        #expect(throws: DomainValidationError.self) { try LedgerEventOrigin(agent: String(repeating: "a", count: 61)) }
    }

    @Test("An edit keeps the origin of a record and gives none to a record of the person")
    func editKeepsTheOriginOfTheFirstSave() throws {
        let added = try copy(ledger.expense("20", date: day), origin: origin)
        let entered = try ledger.expense("5", date: day)
        let created = try book([added, entered])
        #expect(created.events.first { $0.id == added.id }?.origin == origin)
        #expect(created.events.first { $0.id == entered.id }?.origin == nil)

        let space = ledger.metadata.spaceID
        let edited = try created.applying(
            LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: "edit",
                    expectedRevisions: [added, entered].map {
                        .init(target: .event(.init(spaceID: space, id: $0.id)), revision: .initial)
                    }),
                operations: [
                    .event(try copy(added, note: "Changed by the person", origin: nil)),
                    .event(try copy(entered, note: "Changed by the agent", origin: origin)),
                ], authorDeviceID: UUID()),
            at: instant.addingTimeInterval(1)
        ).book
        let kept = try #require(edited.events.first { $0.id == added.id })
        #expect(kept.content.annotations.note == "Changed by the person")
        #expect(kept.origin == origin)
        let person = try #require(edited.events.first { $0.id == entered.id })
        #expect(person.content.annotations.note == "Changed by the agent")
        #expect(person.origin == nil)
    }

    @Test("A restored book keeps the origin of each record")
    func restoreKeepsTheOrigin() throws {
        let added = try copy(ledger.expense("20", date: day), origin: origin)
        let restored = try LedgerRestore.rebuild(try book([added]), destination: SpaceID())
        #expect(restored.book.events.map(\.origin) == [origin])
    }
}
