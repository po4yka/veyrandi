import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

/// The drafts of one waiting message are saved together, so a later try does not make the first ones again.
struct NativeMessageDraftSaveTests {
    @Test func aFailedLaterDraftRemovesTheEarlierDraftsOfTheMessage() async throws {
        let fixture = try NativeEntryFixture()
        let drafts = (0..<3).map { _ in NativeEntryDraft(spaceID: fixture.space, date: fixture.day) }
        let store = DraftStore(failing: drafts[2].id)
        await #expect(throws: DraftStore.Full.self) {
            try await NativeMessageCaptureRequest.save(drafts, to: store)
        }
        #expect(try await store.read(spaceID: fixture.space).isEmpty)

        let working = DraftStore(failing: nil)
        try await NativeMessageCaptureRequest.save(drafts, to: working)
        #expect(try await working.read(spaceID: fixture.space).map(\.id) == drafts.map(\.id))
    }
}

private actor DraftStore: NativeEntryDraftStore {
    struct Full: Error {}
    private let failing: UUID?
    private var saved: [NativeEntryDraft] = []
    init(failing: UUID?) { self.failing = failing }
    func read(spaceID: SpaceID) -> [NativeEntryDraft] { saved.filter { $0.spaceID == spaceID } }
    func save(_ draft: NativeEntryDraft) throws {
        if draft.id == failing { throw Full() }
        saved.append(draft)
    }
    func remove(id: UUID, spaceID: SpaceID) { saved.removeAll { $0.id == id && $0.spaceID == spaceID } }
}
