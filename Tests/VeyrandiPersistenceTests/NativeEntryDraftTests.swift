import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeEntryDraftTests {
    @Test func messageReplayKeepsEditedDraftsAndNeverReopensARemovedDraft() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "drafts.sqlite")
        let fixture = try NativeLedgerFixture()
        let receipt = UUID()
        let store = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        #expect(try await store.importDrafts([draft], requestID: receipt) == draft.id)
        draft.note = "Edited"
        try await store.save(draft)

        let reopened = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        let retried = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        #expect(try await reopened.importDrafts([retried], requestID: receipt) == draft.id)
        #expect(try await reopened.read(spaceID: fixture.space) == [draft])
        try await reopened.remove(id: draft.id, spaceID: fixture.space)
        #expect(try await reopened.importDrafts([retried], requestID: receipt) == nil)
        #expect(try await reopened.read(spaceID: fixture.space).isEmpty)
    }

    @Test(arguments: [NativeEntryKind.expense, .income, .transfer])
    func shortcutReplayReturnsOnlyTheFirstDraft(_ kind: NativeEntryKind) async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "drafts.sqlite")
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let request = NativeAutomationEntryRequest(
            spaceID: fixture.space.rawValue, kind: kind, amountText: "12.50", currency: "EUR", date: fixture.day,
            sourceUnitID: fixture.sourceUnit.id.rawValue,
            destinationUnitID: kind == .transfer ? fixture.destinationUnit.id.rawValue : nil,
            categoryID: nil, note: "Shortcut")
        let locale = Locale(identifier: "en_US")
        let store = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        let id = try #require(try await request.importDraft(in: book, locale: locale, store: store))
        var edited = try #require(try await store.read(spaceID: fixture.space).first)
        edited.note = "Changed after import"
        try await store.save(edited)

        let reopened = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        #expect(try await request.importDraft(in: book, locale: locale, store: reopened) == id)
        #expect(try await reopened.read(spaceID: fixture.space) == [edited])
        try await reopened.remove(id: id, spaceID: fixture.space)
        #expect(try await request.importDraft(in: book, locale: locale, store: reopened) == nil)
        #expect(try await reopened.read(spaceID: fixture.space).isEmpty)
    }

    @Test func incompleteInputSurvivesDiskReopen() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = try NativeLedgerFixture()
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.amountText = "12,"; draft.note = "Retained raw input"; draft.feeText = "incomplete"
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.planPayment = .init(plan: UUID(), stage: .init())
        draft.place = try .init(
            name: "Central Market",
            result: .init(
                name: "Central Market", location: GeoLocation(latitude: 41.7, longitude: 44.8, accuracyMeters: 12),
                address: "Rustaveli 1"))
        let url = directory.appending(path: "drafts.store")
        let store = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        try await store.save(draft)
        let reopened = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        #expect(try await reopened.read(spaceID: fixture.space) == [draft])
    }
}

extension NativeEntryDraftTests {
    @Test func reviewedCommandAndOriginalUnitsSurviveReopen() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = try NativeLedgerFixture()
        let start = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let book = try start.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant)
            .book
        var draft = try NativeEntryDraft.editing(
            #require(book.events.first), book: book, inputLocaleIdentifier: "ru_RU")
        draft.amountText = "50,00"
        draft.prepared = try NativeEntryPreparation.prepare(
            draft,
            amounts: .init(amount: Money("50", currency: .eur), fee: Money("2", currency: .eur)),
            read: fixture.read(book),
            deviceID: fixture.device, instant: fixture.instant.addingTimeInterval(1))
        let url = directory.appending(path: "drafts.store")
        let store = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        try await store.save(draft)
        let reopened = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        #expect(try await reopened.read(spaceID: fixture.space) == [draft])
        let retained = try #require(try await reopened.read(spaceID: fixture.space).first)
        #expect(retained.destinationCurrency == fixture.destinationUnit.currency)
        let prepared = try #require(retained.prepared)
        let accepted = try book.applying(prepared.command, at: fixture.instant.addingTimeInterval(1))
        #expect(accepted.book.events.count == 1)
        let expected = try Money("50", currency: .eur)
        #expect(accepted.book.events.first?.components.first?.amount == expected)
    }

    @Test func realReadOnlyStorageFailureRetainsPriorDraft() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = try NativeLedgerFixture(), url = directory.appending(path: "drafts.store")
        let store = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.amountText = "12."
        try await store.save(draft)
        let readOnly = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space, storageAllowsSave: false)
        draft.amountText = "99."
        await #expect(throws: (any Error).self) { try await readOnly.save(draft) }
        #expect(try await store.read(spaceID: fixture.space).first?.amountText == "12.")
        await #expect(throws: (any Error).self) { try await readOnly.remove(id: draft.id, spaceID: fixture.space) }
        #expect(try await store.read(spaceID: fixture.space).count == 1)
    }

    @Test func scopeMismatchCannotReadOverwriteOrRemove() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = try NativeLedgerFixture()
        let store = try SwiftDataEntryDraftStore(
            storeURL: directory.appending(path: "drafts.store"), spaceID: fixture.space)
        let draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        try await store.save(draft)
        let foreign = SpaceID()
        await #expect(throws: DomainValidationError.scopeMismatch) { try await store.read(spaceID: foreign) }
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await store.save(.init(spaceID: foreign, date: fixture.day))
        }
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await store.remove(id: draft.id, spaceID: foreign)
        }
        #expect(try await store.read(spaceID: fixture.space) == [draft])
        try await store.remove(id: draft.id, spaceID: fixture.space)
        #expect(try await store.read(spaceID: fixture.space).isEmpty)
    }
}

extension NativeEntryDraftTests {
    @Test func repeatedInputKeepsTypedSourceSnapshotAfterReopen() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.source, fixture.destination],
            units: [fixture.sourceUnit, fixture.destinationUnit],
            openings: [fixture.sourceOpening, fixture.destinationOpening],
            events: [fixture.transfer()])
        let operation = try NativeEntryRecentOperation(event: #require(book.events.first), book: book)
        let draft = try NativeEntryDraft.repeating(
            operation, book: book, date: fixture.day, inputLocaleIdentifier: "ru_RU")
        let url = directory.appending(path: "drafts.store")
        let writer = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        try await writer.save(draft)
        let reopened = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        #expect(try await reopened.read(spaceID: fixture.space) == [draft])
        #expect(draft.original == nil)
        #expect(draft.prepared == nil)
        #expect(draft.repeatedEvent == book.events.first)
    }
}
