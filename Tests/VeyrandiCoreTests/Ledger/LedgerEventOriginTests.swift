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

    private func imported(_ inferred: Set<LedgerEventImport.Field>) throws -> LedgerEventOrigin {
        try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .statement, sourceLabel: "Current account 2024", quote: "MARKET 12.50",
                inferred: inferred))
    }

    @Test("The source label holds at most 60 characters and 240 bytes, and the quote 200 characters and 800 bytes")
    func importLimits() throws {
        func make(label: String, quote: String?) throws -> LedgerEventImport {
            try LedgerEventImport(id: UUID(), sourceKind: .message, sourceLabel: label, quote: quote, inferred: [])
        }
        let longest = try make(label: String(repeating: "l", count: 60), quote: String(repeating: "q", count: 200))
        #expect(longest.quote?.count == 200)
        #expect(try make(label: " Bank SMS ", quote: nil).sourceLabel == "Bank SMS")
        let long = String(repeating: "l", count: 61)
        let quote = String(repeating: "q", count: 201)
        #expect(throws: DomainValidationError.self) { try make(label: long, quote: nil) }
        #expect(throws: DomainValidationError.self) { try make(label: "Bank", quote: quote) }
        #expect(throws: DomainValidationError.self) { try make(label: " ", quote: nil) }
        #expect(throws: DomainValidationError.self) { try make(label: "Bank", quote: "line\u{0}") }
        let marks = { (bytes: Int) in "a" + String(repeating: "\u{301}", count: bytes / 2) }
        #expect(try make(label: marks(239), quote: marks(799)).quote?.utf8.count == 799)
        #expect(throws: DomainValidationError.self) { try make(label: marks(240), quote: nil) }
        #expect(throws: DomainValidationError.self) { try make(label: "Bank", quote: marks(800)) }
        let message = try make(label: "Bank SMS", quote: "Card *1234\n\tPaid 12.50  EUR\r\n")
        #expect(message.quote == "Card *1234 Paid 12.50 EUR")
        #expect(try make(label: "Bank SMS", quote: " \n ").quote == nil)
    }

    @Test("A change of an inferred field removes it from the set and keeps the origin")
    func changedInferredFieldLeavesTheSet() throws {
        let source = try imported([.date, .kind])
        let added = try copy(ledger.expense("20", date: day), origin: source)
        let created = try book([added])
        let space = ledger.metadata.spaceID
        func edit(_ book: LedgerBook, _ value: LedgerEvent, _ label: String) throws -> LedgerBook {
            let current = try #require(book.events.first { $0.id == value.id })
            let target = LedgerEntityReference.event(.init(spaceID: space, id: value.id))
            return try book.applying(
                LedgerCommand(
                    identity: CommandIdentity(
                        payloadDigest: label,
                        expectedRevisions: [.init(target: target, revision: current.metadata.revision)]),
                    operations: [.event(value)], authorDeviceID: UUID()),
                at: instant.addingTimeInterval(1)
            ).book
        }
        let noted = try edit(created, try copy(added, note: "Checked", origin: nil), "note")
        #expect(noted.events.first?.origin == source)
        let later = try FinancialDate(year: 2026, month: 10, day: 4)
        let moved = try LedgerEvent(
            id: added.id, metadata: added.metadata, dates: .init(financialDate: later, recordedAt: instant),
            content: added.content)
        let dated = try edit(noted, moved, "date")
        let kept = try #require(dated.events.first?.origin)
        #expect(kept.agent == "Laptop agent")
        #expect(kept.imported?.id == source.imported?.id)
        #expect(kept.imported?.inferred == [.kind])
        #expect(kept.imported?.quote == "MARKET 12.50")

        let byAgent = try created.applying(
            LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: "agent",
                    expectedRevisions: [
                        .init(target: .event(.init(spaceID: space, id: added.id)), revision: added.metadata.revision)
                    ]),
                operations: [.event(moved)], authorDeviceID: UUID(),
                agentReceipt: LedgerAgentReceipt(grantID: UUID(), records: Data(), trashGroupID: nil)),
            at: instant.addingTimeInterval(2)
        ).book
        #expect(byAgent.events.first?.dates.financialDate == later)
        #expect(byAgent.events.first?.origin == source)
    }

    @Test("The agent name is a label of at most 60 characters and 240 bytes")
    func agentNameLimits() throws {
        #expect(try LedgerEventOrigin(agent: "  Laptop agent ").agent == "Laptop agent")
        #expect(try LedgerEventOrigin(agent: String(repeating: "a", count: 60)).agent.count == 60)
        #expect(throws: DomainValidationError.self) { try LedgerEventOrigin(agent: " ") }
        #expect(throws: DomainValidationError.self) { try LedgerEventOrigin(agent: String(repeating: "a", count: 61)) }
        let marks = { (count: Int) in "a" + String(repeating: "\u{301}", count: count) }
        #expect(try LedgerEventOrigin(agent: marks(119)).agent.utf8.count == 239)
        #expect(throws: DomainValidationError.self) { try LedgerEventOrigin(agent: marks(120)) }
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
