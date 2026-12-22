import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct SwiftDataAttachmentStoreTests {
    private func store() throws -> (SwiftDataAttachmentStore, URL) {
        let folder = FileManager.default.temporaryDirectory.appending(path: "veyrandi-attach-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appending(path: NativeLocalBookStore.attachments.rawValue)
        return (try SwiftDataAttachmentStore(storeURL: url, spaceID: SpaceID()), folder)
    }

    @Test func largeDocumentLivesInTheBookAttachmentDirectoryAndItsMetadataSurvivesReopening() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: NativeLocalBookStore.attachments.rawValue)
        let space = SpaceID()
        let owner = NativeAttachmentOwner.event(.init())
        let separate = NativeAttachmentOwner.event(.init())
        let store = try SwiftDataAttachmentStore(storeURL: url, spaceID: space)
        let body = Data(repeating: 0xA5, count: 2 * 1024 * 1024)
        let item = try await store.add(body, contentType: NativeAttachmentContent.pdf, to: owner, at: Date())
        _ = try await store.add(Data([1, 2, 3]), contentType: NativeAttachmentContent.jpeg, to: separate, at: Date())
        let reopened = try SwiftDataAttachmentStore(storeURL: url, spaceID: space)
        #expect(try await reopened.attachments(for: owner) == [item])
        let descriptors = try await reopened.archivedAttachments(of: [owner], includingContent: false)
        #expect(descriptors.map(\.attachment) == [item])
        #expect(try #require(descriptors.first).content == nil)
        #expect(try await reopened.content(of: item.id) == body)
        let enumerator = try #require(
            FileManager.default.enumerator(at: url, includingPropertiesForKeys: [.fileSizeKey]))
        let files = enumerator.compactMap { $0 as? URL }
        let external = try files.filter { try $0.resourceValues(forKeys: [.fileSizeKey]).fileSize == body.count }
        #expect(try external.contains { try Data(contentsOf: $0) == body })
    }

    @Test func photoIsKeptWithItsRecordAndRemovedOnRequest() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let event = EntityID<LedgerEvent>(), other = EntityID<LedgerEvent>()
        let body = Data("synthetic receipt image".utf8)
        let added = try await store.add(body, contentType: "image/jpeg", to: .event(event), at: Date())
        #expect(added.attachment.descriptor.checksum == NativeAttachmentContent.checksum(body))
        #expect(try await store.attachments(for: .event(event)).map(\.id) == [added.id])
        #expect(try await store.attachments(for: .event(other)).isEmpty)
        #expect(try await store.content(of: added.id) == body)
        try await store.remove(added.id)
        #expect(try await store.attachments(for: .event(event)).isEmpty)
        await #expect(throws: NativeAttachmentFailure.damaged) { try await store.content(of: added.id) }
    }

    @Test func ownedItemDocumentIsKeptWithTheItemAndRemovedOnRequest() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let item = EntityID<OwnedItem>(), other = EntityID<OwnedItem>()
        let body = Data("synthetic warranty card".utf8)
        let added = try await store.add(
            body, contentType: NativeAttachmentContent.pdf, to: .ownedItem(item), at: Date())
        #expect(try await store.attachments(for: .ownedItem(item)).map(\.id) == [added.id])
        #expect(try await store.attachments(for: .ownedItem(other)).isEmpty)
        #expect(try await store.content(of: added.id) == body)
        let archived = try await store.archivedAttachments(of: [.ownedItem(item)], includingContent: true)
        #expect(archived.map(\.content) == [body])
        try await store.remove(added.id)
        #expect(try await store.attachments(for: .ownedItem(item)).isEmpty)
    }

    @Test func unsupportedAndOversizedFilesAreRefused() async throws {
        let (store, folder) = try store()
        defer { try? FileManager.default.removeItem(at: folder) }
        let event = EntityID<LedgerEvent>()
        await #expect(throws: NativeAttachmentFailure.unsupported) {
            try await store.add(Data("x".utf8), contentType: "text/html", to: .event(event), at: Date())
        }
        let large = Data(count: NativeAttachmentContent.byteLimit + 1)
        await #expect(throws: NativeAttachmentFailure.tooLarge) {
            try await store.add(large, contentType: "application/pdf", to: .event(event), at: Date())
        }
        #expect(try await store.attachments(for: .event(event)).isEmpty)
    }

    @Test func theAttachmentStoreIsAListedBookStoreThatRestoreWrites() {
        #expect(NativeLocalBookStore.allCases.contains(.attachments))
        #expect(NativeLocalBookStore.restored.contains(.attachments))
    }
}
