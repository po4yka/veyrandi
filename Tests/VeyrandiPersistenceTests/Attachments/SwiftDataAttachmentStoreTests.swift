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
