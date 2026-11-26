import Foundation
import SQLite3
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAttachmentCaptureTests {
    private func stores(
        _ fixture: NativeCaptureFixture
    ) throws -> (NativeDataBookInputStores, SwiftDataAttachmentStore) {
        let attachments = try SwiftDataAttachmentStore(
            storeURL: fixture.disk.directory.appending(path: NativeLocalBookStore.attachments.rawValue),
            spaceID: fixture.space)
        let inputs = fixture.inputStores
        return (
            .init(
                entry: inputs.entry, planning: inputs.planning, analysis: inputs.analysis, reviews: inputs.reviews,
                local: .init(
                    cancellations: inputs.local.cancellations, overview: inputs.local.overview,
                    purchases: inputs.local.purchases, life: inputs.local.life, attachments: attachments)),
            attachments
        )
    }

    private func record(_ fixture: NativeCaptureFixture) async throws -> LedgerEvent {
        let space = fixture.space, instant = fixture.instant
        let metadata = try RecordMetadata(spaceID: space, createdAt: instant)
        let account = try Account(metadata: metadata, name: "Synthetic attachment account", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let amount = try Money("12.50", currency: .eur)
        let component = try EventComponent(metadata: metadata, purpose: .expense, amount: amount)
        let movement = try AccountMovement(
            metadata: metadata, component: .init(spaceID: space, id: component.id), unit: unit,
            amount: amount.negated())
        let event = try LedgerEvent(
            metadata: metadata,
            dates: .init(financialDate: FinancialDate(year: 2026, month: 10, day: 15), recordedAt: instant),
            content: .init(components: [component], movements: [movement]))
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "synthetic attachment capture"),
            operations: [.account(account), .unit(unit), .event(event)], authorDeviceID: UUID())
        let basis = try await fixture.disk.repository.read(spaceID: space).basis
        _ = try await fixture.disk.repository.commit(command, expectedBasis: basis, at: instant)
        return event
    }

    private func service(
        _ fixture: NativeCaptureFixture, inputs: NativeDataBookInputStores
    ) -> NativeDataSnapshotService {
        let source = NativeDataSnapshotBookSource(
            spaceID: fixture.space, repository: fixture.disk.repository, connectors: fixture.connectors,
            inputs: inputs)
        return .init(
            registry: fixture.registry, source: { _ in source }, preferences: fixture.preferenceSources,
            restoreIntents: fixture.registry, deliveryHistory: fixture.deliveryHistory)
    }

    @Test func captureReadsAttachmentContentAndLeavesOutRowsWithoutARecord() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let (inputs, store) = try stores(fixture)
        let event = try await record(fixture)
        let body = Data("synthetic capture photo".utf8)
        let kept = try await store.add(
            body, contentType: NativeAttachmentContent.pdf, to: .event(event.id), at: fixture.instant)
        _ = try await store.add(
            body, contentType: NativeAttachmentContent.pdf, to: .event(.init()), at: fixture.instant)

        let archive = try await service(fixture, inputs: inputs).capture(
            spaceIDs: [fixture.space], at: fixture.instant)
        let attachments = try #require(archive.books.first?.attachments)
        #expect(attachments.map(\.attachment) == [kept])
        #expect(attachments.first?.content == body)
        #expect(try NativeDataArchiveCodec.decode(NativeDataArchiveCodec.encode(archive)) == archive)
    }

    @Test func importedSourceHistoryDoesNotCopyAttachmentContent() async throws {
        let fixture = try await NativeCaptureFixture.make()
        defer { fixture.dispose() }
        let (inputs, store) = try stores(fixture)
        let event = try await record(fixture)
        let body = Data("synthetic history photo".utf8)
        _ = try await store.add(
            body, contentType: NativeAttachmentContent.jpeg, to: .event(event.id), at: fixture.instant)
        let archive = try await service(fixture, inputs: inputs).capture(
            spaceIDs: [fixture.space], at: fixture.instant)
        let originals = try archive.originalSources()
        let book = try #require(archive.books.first)
        let restated = try NativeDataBookSnapshot(
            source: book.source, connectors: book.connectors, inputs: book.inputs, importedSources: originals)
        let bytes = try NativeDataArchiveCodec.encode(
            NativeDataArchive(
                capturedAt: archive.capturedAt, books: [restated], preferences: archive.preferences,
                evidence: .init(protectedRestores: [], deliveryHistory: [])))
        #expect(bytes.range(of: Data(body.base64EncodedString().utf8)) == nil)
    }

    @Test func aDamagedAttachmentStopsABackupButNotAReadableListOrAnUnreachableRow() async throws {
        let (store, folder) = try emptyStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        let event = EntityID<LedgerEvent>()
        let added = try await store.add(
            Data("synthetic".utf8), contentType: NativeAttachmentContent.jpeg, to: .event(event), at: Date())
        let directory = folder.appending(path: NativeLocalBookStore.attachments.rawValue, directoryHint: .isDirectory)
        try overwriteBody(in: directory.appending(path: "attachments.sqlite"))
        await #expect(throws: NativeAttachmentFailure.damaged) {
            _ = try await store.archivedAttachments(of: [.event(event)], includingContent: true)
        }
        let listed = try await store.archivedAttachments(of: [.event(event)], includingContent: false)
        #expect(listed.map(\.attachment) == [added] && listed.first?.content == nil)
        #expect(try await store.archivedAttachments(of: [.event(.init())], includingContent: true).isEmpty)
    }

    @Test func attachmentsOverTheLimitStopBeforeTheirContentLoads() async throws {
        let (store, folder) = try emptyStore()
        defer { try? FileManager.default.removeItem(at: folder) }
        let event = EntityID<LedgerEvent>()
        let body = Data(repeating: 7, count: NativeAttachmentContent.byteLimit)
        for _ in 0..<10 {
            _ = try await store.add(body, contentType: NativeAttachmentContent.pdf, to: .event(event), at: Date())
        }
        await #expect(throws: NativeBackupProtectionError.tooLarge) {
            _ = try await store.archivedAttachments(of: [.event(event)], includingContent: true)
        }
        #expect(try await store.archivedAttachments(of: [.event(event)], includingContent: false).count == 10)
    }

    @Test func archivedAttachmentsRedactTheirContent() throws {
        let body = Data("synthetic secret".utf8)
        let attachment = try NativeArchivedAttachment(
            attachment: .init(
                attachment: Attachment(
                    metadata: RecordMetadata(spaceID: SpaceID(), createdAt: Date()),
                    descriptor: NativeAttachmentContent.descriptor(body, contentType: NativeAttachmentContent.pdf)),
                owner: .event(.init())),
            content: body)
        var text = ""
        dump(attachment, to: &text)
        #expect(!text.contains("bytes") && text.contains("redacted"))
    }

    private func overwriteBody(in url: URL) throws {
        var database: OpaquePointer?
        defer { sqlite3_close(database) }
        let opened = sqlite3_open_v2(url.path, &database, SQLITE_OPEN_READWRITE, nil)
        try #require(opened == SQLITE_OK)
        let updated = sqlite3_exec(database, "UPDATE ZSTOREDATTACHMENT SET ZBODY = x'00'", nil, nil, nil)
        try #require(updated == SQLITE_OK)
        try #require(sqlite3_changes(database) == 1)
    }

    private func emptyStore() throws -> (SwiftDataAttachmentStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-archive-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: NativeLocalBookStore.attachments.rawValue)
        return (try SwiftDataAttachmentStore(storeURL: url, spaceID: SpaceID()), folder)
    }
}
