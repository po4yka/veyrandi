import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private struct StoreFailure: Error {}

private struct FakeStore: NativeAttachmentStore {
    let stored: [NativeAttachment]
    let failing: Bool

    func attachments(for owner: NativeAttachmentOwner) async throws -> [NativeAttachment] {
        if failing { throw StoreFailure() }
        return stored.filter { $0.owner == owner }
    }

    func content(of attachment: EntityID<VeyrandiCore.Attachment>) async throws -> Data { throw StoreFailure() }

    func add(_ data: Data, contentType: String, to owner: NativeAttachmentOwner, at instant: Date) async throws
        -> NativeAttachment
    { throw StoreFailure() }

    func remove(_ attachment: EntityID<VeyrandiCore.Attachment>) async throws {
        if failing { throw StoreFailure() }
    }
}

struct NativeAttachmentAvailabilityTests {
    private func attachment(owner: NativeAttachmentOwner) throws -> NativeAttachment {
        let descriptor = try NativeAttachmentContent.descriptor(Data([1, 2, 3]), contentType: "image/jpeg")
        let metadata = try RecordMetadata(spaceID: SpaceID(), createdAt: Date(timeIntervalSince1970: 0))
        return .init(attachment: VeyrandiCore.Attachment(metadata: metadata, descriptor: descriptor), owner: owner)
    }

    @Test func readableStoreReturnsTheOwnersAttachments() async throws {
        let owner = NativeAttachmentOwner.goal(.init())
        let mine = try attachment(owner: owner)
        let other = try attachment(owner: .goal(.init()))
        let store = FakeStore(stored: [mine, other], failing: false)
        #expect(await store.attachmentsIfReadable(for: owner) == [mine])
    }

    @Test func unreadableStoreReturnsNil() async {
        let store = FakeStore(stored: [], failing: true)
        #expect(await store.attachmentsIfReadable(for: .goal(.init())) == nil)
    }

    @Test func removalReportsSuccessOrAKeptOrphan() async {
        let id = EntityID<VeyrandiCore.Attachment>()
        let removed = await FakeStore(stored: [], failing: false).removeOrKeepOrphan(id)
        let kept = await FakeStore(stored: [], failing: true).removeOrKeepOrphan(id)
        #expect(removed)
        #expect(!kept)
    }
}
