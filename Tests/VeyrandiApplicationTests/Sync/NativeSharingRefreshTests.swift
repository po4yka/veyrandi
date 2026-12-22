import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

private final class AccessStore: NativeSpaceAccessStore, @unchecked Sendable {
    private let lock = NSLock()
    private var record: NativeSpaceAccessRecord?
    private let failing: Bool

    init(record: NativeSpaceAccessRecord?, failing: Bool) {
        self.record = record
        self.failing = failing
    }

    var current: NativeSpaceAccessRecord? { lock.withLock { record } }

    func read(spaceID: SpaceID) throws -> NativeSpaceAccessRecord? {
        if failing { throw UnavailableSyncPart() }
        return lock.withLock { record }
    }

    func save(_ record: NativeSpaceAccessRecord) throws {
        if failing { throw UnavailableSyncPart() }
        lock.withLock { self.record = record }
    }

    func remove(spaceID: SpaceID) throws { lock.withLock { record = nil } }
}

private struct UnusedAuthority: NativeSharingAuthority {
    func isCurrentCopy(salt: Data, spaceID: SpaceID) async throws -> Bool { throw UnavailableSyncPart() }

    func participants(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> [NativeShareParticipant] {
        throw UnavailableSyncPart()
    }

    func addParticipant(_ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID) async throws
        -> String
    { throw UnavailableSyncPart() }

    func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) async throws {
        throw UnavailableSyncPart()
    }

    func removeParticipant(_ participantID: String, spaceID: SpaceID) async throws { throw UnavailableSyncPart() }

    func directory(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> NativeShareDirectory? {
        throw UnavailableSyncPart()
    }

    func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) async throws {
        throw UnavailableSyncPart()
    }

    func preview(shareURL: URL) async throws -> NativeSharePreview { throw UnavailableSyncPart() }
    func accept(shareURL: URL) async throws -> NativeSharedZone { throw UnavailableSyncPart() }

    func currentRole(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws -> NativeSpaceRole? {
        throw UnavailableSyncPart()
    }

    func leave(spaceID: SpaceID, sharedZone: NativeSharedZone) async throws { throw UnavailableSyncPart() }

    func openReply(
        invitationID: UUID, participantID: String, spaceID: SpaceID
    ) async throws -> (shareURL: URL, replyURL: URL) { throw UnavailableSyncPart() }

    func replies(spaceID: SpaceID) async throws -> [NativeShareReply] { throw UnavailableSyncPart() }
    func closeReplies(_ invitations: Set<UUID>, spaceID: SpaceID) async throws { throw UnavailableSyncPart() }
    func acceptReply(replyURL: URL, invitationID: UUID, sharedZone: NativeSharedZone) async throws {
        throw UnavailableSyncPart()
    }

    func reply(invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone) async throws -> Data? {
        throw UnavailableSyncPart()
    }

    func sendReply(
        _ sealedKey: Data, invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone
    ) async throws { throw UnavailableSyncPart() }
}

struct NativeSharingRefreshTests {
    private let space = SpaceID()
    private let instant = Date(timeIntervalSince1970: 1_790_208_000)

    private func service(_ access: AccessStore) -> NativeSharingService {
        NativeSharingService(
            services: .init(
                authority: UnusedAuthority(), crypto: UnusedCrypto(), keys: UnusedKeyStore(),
                state: FailableStateStore(failing: true), access: access))
    }

    @Test func aBookWithNoAccessRecordIsPrivate() async {
        let result = await service(AccessStore(record: nil, failing: false)).overviewIfReadable(
            spaceID: space, at: instant)
        #expect(result == .privateBook)
    }

    @Test func anEndedAccessKeepsItsRoleAndShowsNoPeople() async {
        var record = NativeSpaceAccessRecord(spaceID: space, role: .editor, issuedAt: instant)
        record.standing = .removed
        let result = await service(AccessStore(record: record, failing: false)).overviewIfReadable(
            spaceID: space, at: instant)
        #expect(result == .init(role: .editor, members: [], invitations: []))
    }

    @Test func anUnreadableAccessStoreGivesNoOverview() async {
        let result = await service(AccessStore(record: nil, failing: true)).overviewIfReadable(
            spaceID: space, at: instant)
        #expect(result == nil)
    }

    @Test func acknowledgingClearsThePendingChange() async {
        var record = NativeSpaceAccessRecord(spaceID: space, role: .viewer, issuedAt: instant)
        record.change = .init(previousRole: .editor, changedAt: instant)
        let store = AccessStore(record: record, failing: false)
        let done = await service(store).acknowledgeChangeIfPossible(spaceID: space)
        #expect(done)
        #expect(store.current?.change == nil)
        #expect(store.current?.role == .viewer)
    }

    @Test func acknowledgingFailsWhenTheAccessStoreFails() async {
        let done = await service(AccessStore(record: nil, failing: true)).acknowledgeChangeIfPossible(spaceID: space)
        #expect(!done)
    }
}
