import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

@testable import VeyrandiPersistence

struct NativeAgentRecordOriginTests {
    private static func reopened(_ fixture: NativeAgentFixture) async throws -> LedgerBook {
        let owner = try await LocalIdentity(
            id: fixture.repository.read(spaceID: fixture.space).basis.principal, displayName: "Local owner")
        let handle = try SwiftDataLedgerRepository(
            storeURL: fixture.folder.appending(path: "ledger.sqlite"), spaceID: fixture.space, localOwner: owner,
            clock: Date.init)
        return try await handle.read(spaceID: fixture.space).ledger
    }

    private static func assign(_ category: VeyrandiCore.Category, _ records: [NativeAgentJSON]) -> String {
        #"{"operationId":"\#(UUID())","reason":"Recategorize","records":[\#(NativeAgentFixture.refs(records))],"#
            + #""set":{"category":"\#(category.id.rawValue.uuidString)"}}"#
    }

    @Test func aRecordThatAnAgentAddedHoldsTheGrantNameAndAChangedRecordOfThePersonDoesNot() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        try await fixture.expense("10", day: 1, note: "Entered by the person", unit: unit)
        let server = fixture.writer()
        let entered = try await fixture.records(server)
        _ = try #require(
            try await NativeAgentFixture.call(
                server, "add_records",
                NativeAgentFixture.add(NativeAgentFixture.row("12.50", day: 2, account: unit))
            ).value)
        let changed = try #require(
            try await NativeAgentFixture.call(server, "update_records", Self.assign(category, entered)).value)
        #expect(changed["status"] == "committed")

        let book = try await Self.reopened(fixture)
        let person = try #require(book.events.first { $0.content.annotations.note == "Entered by the person" })
        #expect(person.origin == nil)
        #expect(person.content.classifications.first?.category?.id == category.id)
        let added = try #require(book.events.first { $0.id != person.id })
        #expect(added.origin?.agent == "Laptop agent")
        #expect(book.journal.last?.command.reason == "Agent Laptop agent: Recategorize")
    }

    @Test func theOriginStaysAfterAnEditOfThePersonAndAfterTrashAndRestore() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        let server = fixture.writer()
        _ = try #require(
            try await NativeAgentFixture.call(
                server, "add_records", NativeAgentFixture.add(NativeAgentFixture.row("12.50", day: 2, account: unit))
            ).value)

        let window = try await fixture.repository.read(spaceID: fixture.space)
        let record = try #require(window.ledger.events.first)
        let edit = try NativeRecordEdit.prepare(
            .category(.init(spaceID: fixture.space, id: category.id)),
            records: [.init(spaceID: fixture.space, id: record.id)], book: window.ledger, deviceID: UUID(),
            operationID: UUID(), at: NativeAgentFixture.instant)
        _ = try await fixture.repository.commit(
            try #require(edit.command), expectedBasis: window.basis, at: NativeAgentFixture.instant)
        let edited = try #require(try await Self.reopened(fixture).events.first)
        #expect(edited.content.classifications.first?.category?.id == category.id)
        #expect(edited.origin?.agent == "Laptop agent")

        let refs = NativeAgentFixture.refs(try await fixture.records(server))
        let trash = #"{"operationId":"\#(UUID())","reason":"Wrong import","records":[\#(refs)]}"#
        let trashed = try #require(try await NativeAgentFixture.call(server, "trash_records", trash).value)
        let group = try #require(trashed["trashGroup"]?.text)
        let restore = #"{"operationId":"\#(UUID())","reason":"Undo","trashGroup":"\#(group)"}"#
        _ = try #require(try await NativeAgentFixture.call(server, "restore", restore).value)
        let restored = try #require(try await Self.reopened(fixture).events.first)
        #expect(restored.metadata.state.isActive)
        #expect(restored.origin?.agent == "Laptop agent")
    }

    @Test func anAgentChangeKeepsTheInferredFieldsAndTrashAndRestoreKeepTheImportOrigin() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, category) = try await fixture.setUp()
        let origin = try LedgerEventOrigin(
            agent: "Laptop agent",
            imported: LedgerEventImport(
                id: UUID(), sourceKind: .statement, sourceLabel: "Card 2024", quote: "MARKET 12.50",
                inferred: [.category, .date]))
        let read = try await fixture.repository.read(spaceID: fixture.space)
        var draft = NativeEntryDraft(
            spaceID: fixture.space, date: try FinancialDate(year: 2026, month: 11, day: 3),
            inputLocaleIdentifier: "en_US")
        draft.source = .init(spaceID: fixture.space, id: unit.id)
        draft.origin = origin
        let command = try NativeEntryPreparation.prepare(
            draft, amounts: .init(amount: Money("12.50", currency: .eur)), read: read, deviceID: UUID(),
            instant: NativeAgentFixture.instant
        ).command
        _ = try await fixture.repository.commit(command, expectedBasis: read.basis, at: NativeAgentFixture.instant)

        let server = fixture.writer()
        let changed = try #require(
            try await NativeAgentFixture.call(
                server, "update_records", Self.assign(category, try await fixture.records(server))
            ).value)
        #expect(changed["status"] == "committed")
        let afterAgent = try #require(try await Self.reopened(fixture).events.first)
        #expect(afterAgent.content.classifications.first?.category?.id == category.id)
        #expect(afterAgent.origin == origin)

        let refs = NativeAgentFixture.refs(try await fixture.records(server))
        let trash = #"{"operationId":"\#(UUID())","reason":"Wrong import","records":[\#(refs)]}"#
        let trashed = try #require(try await NativeAgentFixture.call(server, "trash_records", trash).value)
        let group = try #require(trashed["trashGroup"]?.text)
        let restore = #"{"operationId":"\#(UUID())","reason":"Undo","trashGroup":"\#(group)"}"#
        _ = try #require(try await NativeAgentFixture.call(server, "restore", restore).value)
        let restored = try #require(try await Self.reopened(fixture).events.first)
        #expect(restored.metadata.state.isActive)
        #expect(restored.origin == origin)
    }

    @Test func applyGivesANewRecordTheGrantNameAndCannotMarkARecordOfThePerson() async throws {
        let fixture = try NativeAgentFixture()
        defer { fixture.remove() }
        let (unit, _) = try await fixture.setUp()
        try await fixture.expense("10", day: 1, note: "Entered by the person", unit: unit)
        let server = fixture.writer()
        let person = try #require(try await fixture.repository.read(spaceID: fixture.space).ledger.events.first)
        let forged = try LedgerEventOrigin(agent: "Another name")

        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: NativeAgentFixture.instant)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: Money("7", currency: .eur))
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: component.id), unit: unit,
            amount: Money("-7", currency: .eur))
        let new = try LedgerEvent(
            metadata: metadata,
            dates: .init(
                financialDate: FinancialDate(year: 2026, month: 11, day: 3), recordedAt: NativeAgentFixture.instant),
            content: .init(components: [component], movements: [movement]), origin: forged)
        let marked = try LedgerEvent(
            id: person.id, metadata: person.metadata, dates: person.dates,
            content: .init(
                components: person.components, movements: person.movements,
                annotations: .init(note: "Changed by apply")), origin: forged)
        func value(_ event: LedgerEvent) throws -> NativeAgentJSON {
            try JSONDecoder().decode(NativeAgentJSON.self, from: JSONEncoder().encode(LedgerWireEvent(event)))
        }
        let body: NativeAgentJSON = [
            "operationId": .string(UUID().uuidString), "reason": "Add and change",
            "operations": [
                ["kind": "event", "value": try value(new)],
                [
                    "kind": "event", "value": try value(marked),
                    "revision": .integer(Int(person.metadata.revision.rawValue)),
                ],
            ],
        ]
        let input = try #require(String(bytes: try body.encoded(), encoding: .utf8))
        let applied = try #require(try await NativeAgentFixture.call(server, "apply", input).value)
        #expect(applied["status"] == "committed")

        let book = try await Self.reopened(fixture)
        #expect(book.events.first { $0.id == new.id }?.origin?.agent == "Laptop agent")
        let changed = try #require(book.events.first { $0.id == person.id })
        #expect(changed.content.annotations.note == "Changed by apply")
        #expect(changed.origin == nil)
    }
}
