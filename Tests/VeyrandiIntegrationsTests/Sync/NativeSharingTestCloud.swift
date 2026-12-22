import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

actor NativeSharingTestCloud: NativeSharingAuthority {
    struct Person {
        let contact: String
        var role: NativeSpaceRole
        var accepted = false
    }

    let zone: NativeSyncTestCloud
    let ownerAccount = "owner-account"
    private var currentContact: String?
    private(set) var people: [String: Person] = [:]
    private var stored: NativeShareDirectory?
    private(set) var directoryWrites = 0

    private var shareSalt: Data?
    private var copies = 0

    init(zone: NativeSyncTestCloud) { self.zone = zone }

    private var zoneName: String { copies == 0 ? "synthetic-book" : "synthetic-book-\(copies)" }

    private func follow() async {
        guard let salt = await zone.key?.salt, salt != shareSalt else { return }
        if shareSalt != nil {
            people = [:]
            replies = [:]
            stored = nil
            copies += 1
        }
        shareSalt = salt
    }

    func isCurrentCopy(salt: Data, spaceID: SpaceID) async throws -> Bool { await zone.key?.salt == salt }

    func signIn(contact: String) { currentContact = contact }
    private func current() -> (id: String, person: Person)? {
        people.first { $0.value.contact == currentContact }.map { ($0.key, $0.value) }
    }

    private var failParticipants = false
    func failNextParticipantLookup() { failParticipants = true }

    func participants(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> [NativeShareParticipant] {
        await follow()
        if failParticipants {
            failParticipants = false
            throw NativeSharingError.transport
        }
        let currentID: String
        if let sharedZone {
            guard sharedZone.owner == ownerAccount, sharedZone.name == zoneName,
                let person = current(), person.person.accepted
            else { return [] }
            currentID = person.id
        } else {
            currentID = "owner-id"
        }
        let owner = NativeShareParticipant(
            id: "owner-id", name: "Synthetic owner", role: .owner, accepted: true,
            isCurrentUser: currentID == "owner-id")
        return [owner]
            + people.map {
                .init(
                    id: $0.key, name: $0.value.contact, role: $0.value.role, accepted: $0.value.accepted,
                    isCurrentUser: $0.key == currentID)
            }
    }

    func addParticipant(
        _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
    ) async throws -> String {
        await follow()
        guard contact.value != "nobody@example.com" else { throw NativeSharingError.contactNotFound }
        guard !people.values.contains(where: { $0.contact == contact.value }) else {
            throw NativeSharingError.alreadyOnShare
        }
        let id = UUID().uuidString
        people[id] = .init(contact: contact.value, role: role)
        return id
    }

    private struct Reply {
        let participantID: String
        var accepted = false
        var sealedKey: Data?
        var savedAt: Date?
    }

    private var clock: Date?
    func setClock(_ instant: Date) { clock = instant }

    private var replies: [UUID: Reply] = [:]
    private var replyFailures: [any Error] = []
    private var sendFailures: [any Error] = []
    func failOpeningReplies(_ failures: [any Error]) { replyFailures = failures }
    func failSendingReplies(_ failures: [any Error]) { sendFailures = failures }
    func replaceReply(_ sealedKey: Data?, invitationID: UUID) { replies[invitationID]?.sealedKey = sealedKey }
    func openReplies() -> [UUID: Data?] { replies.mapValues(\.sealedKey) }

    func openReply(
        invitationID: UUID, participantID: String, spaceID: SpaceID
    ) async throws -> (shareURL: URL, replyURL: URL) {
        await follow()
        if !replyFailures.isEmpty { throw replyFailures.removeFirst() }
        guard people[participantID] != nil, let share = URL(string: "https://www.icloud.com/share/\(participantID)"),
            let reply = URL(string: "https://www.icloud.com/share/\(invitationID)")
        else { throw NativeSharingError.transport }
        replies[invitationID] = .init(participantID: participantID)
        return (share, reply)
    }

    func replies(spaceID: SpaceID) async throws -> [NativeShareReply] {
        await follow()
        return replies.map { .init(invitationID: $0.key, sealedKey: $0.value.sealedKey, savedAt: $0.value.savedAt) }
    }

    func closeReplies(_ invitations: Set<UUID>, spaceID: SpaceID) async throws {
        for id in invitations { replies[id] = nil }
    }

    func acceptReply(replyURL: URL, invitationID: UUID, sharedZone: NativeSharedZone) async throws {
        guard let id = UUID(uuidString: replyURL.lastPathComponent), id == invitationID,
            let person = replies[id]?.participantID,
            people[person]?.contact == currentContact
        else { throw NativeSharingError.revoked }
        replies[id]?.accepted = true
    }

    private func ownReply(_ id: UUID) throws -> Reply {
        guard let reply = replies[id], reply.accepted, people[reply.participantID]?.contact == currentContact else {
            throw NativeSharingError.revoked
        }
        return reply
    }

    func reply(invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone) async throws -> Data? {
        await follow()
        return try ownReply(invitationID).sealedKey
    }

    func sendReply(
        _ sealedKey: Data, invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone
    ) async throws {
        if !sendFailures.isEmpty { throw sendFailures.removeFirst() }
        guard try ownReply(invitationID).sealedKey == nil else { throw NativeSharingError.directoryChanged }
        replies[invitationID]?.sealedKey = sealedKey
        replies[invitationID]?.savedAt = clock
    }

    func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) async throws {
        await follow()
        if !roleFailures.isEmpty { throw roleFailures.removeFirst() }
        people[participantID]?.role = role
    }
    func removeParticipant(_ participantID: String, spaceID: SpaceID) async throws {
        await follow()
        if !removalFailures.isEmpty { throw removalFailures.removeFirst() }
        people[participantID] = nil
    }
    private var roleFailures: [any Error] = []
    private var removalFailures: [any Error] = []
    func failRoleChanges(_ failures: [any Error]) { roleFailures = failures }
    func failRemovals(_ failures: [any Error]) { removalFailures = failures }

    func directory(spaceID: SpaceID, sharedZone: NativeSharedZone?) async throws -> NativeShareDirectory? {
        await follow()
        if let sharedZone {
            guard current()?.person.accepted == true, sharedZone.name == zoneName else {
                throw NativeSyncError.cloudCopyRemoved
            }
        }
        guard var value = stored else { return nil }
        value.serverVersion = Data(String(version).utf8)
        return value
    }
    func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) async throws {
        await follow()
        let work = beforeSave
        beforeSave = nil
        await work?()
        if !saveFailures.isEmpty { throw saveFailures.removeFirst() }
        let current = stored == nil ? nil : Data(String(version).utf8)
        guard directory.serverVersion == current else { throw NativeSharingError.directoryChanged }
        directoryWrites += 1
        version += 1
        stored = directory
    }
    private var version = 0
    private var beforeSave: (@Sendable () async -> Void)?
    func beforeNextSave(_ work: @escaping @Sendable () async -> Void) { beforeSave = work }
    private var saveFailures: [any Error] = []
    func failSaves(_ failures: [any Error]) { saveFailures = failures }

    func preview(shareURL: URL) async throws -> NativeSharePreview {
        await follow()
        guard let person = people[shareURL.lastPathComponent], person.contact == currentContact else {
            throw NativeSharingError.revoked
        }
        return .init(role: person.role, accepted: person.accepted, ownerName: "Synthetic owner")
    }
    func accept(shareURL: URL) async throws -> NativeSharedZone {
        await follow()
        guard people[shareURL.lastPathComponent]?.contact == currentContact else { throw NativeSharingError.revoked }
        people[shareURL.lastPathComponent]?.accepted = true
        return .init(owner: ownerAccount, name: zoneName)
    }
    func currentRole(spaceID: SpaceID, sharedZone: NativeSharedZone) async -> NativeSpaceRole? {
        await follow()
        guard let person = current()?.person, person.accepted, sharedZone.name == zoneName else { return nil }
        return person.role
    }
    func leave(spaceID: SpaceID, sharedZone: NativeSharedZone) async {
        await follow()
        if let id = current()?.id { people[id] = nil }
    }
    func replaceDirectory(_ directory: NativeShareDirectory) {
        version += 1
        stored = directory
    }
    func storedDirectory() -> NativeShareDirectory? { stored }
    func roleOf(contact: String) -> NativeSpaceRole? { people.values.first { $0.contact == contact }?.role }
    func hasAccess(contact: String) async -> Bool {
        await follow()
        return people.values.contains { $0.contact == contact && $0.accepted }
    }
    func canWrite(contact: String) async -> Bool {
        await follow()
        return people.values.contains { $0.contact == contact && $0.accepted && $0.role != .viewer }
    }
}

struct NativeSharedZoneTransport: NativeSyncTransport {
    let cloud: NativeSharingTestCloud
    let contact: String

    func accountAvailable() async throws -> Bool { true }
    func accountIdentity() async throws -> String? { contact }
    func accountKeyRecord(spaceID: SpaceID) async throws -> NativeSyncAccountRecord? { nil }
    func saveAccountKeyRecord(
        _ key: NativeSyncKeyRecord, phase: NativeSyncPhase, over read: NativeSyncAccountRecord?, spaceID: SpaceID
    ) async throws { throw NativeSyncError.transport }
    func zoneSalts(spaceID: SpaceID) async throws -> [Data] { [] }
    func makeZone(salt: Data, spaceID: SpaceID) async throws { throw NativeSyncError.transport }
    func zoneKeyRecord(salt: Data, spaceID: SpaceID) async throws -> NativeSyncZoneRead { .noZone }
    func writeZoneKeyRecord(_ record: NativeSyncZoneKeyRecord, spaceID: SpaceID) async throws {
        throw NativeSyncError.transport
    }
    func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) async throws -> NativeSyncGrant? { nil }
    func deleteZones(salts: [Data], spaceID: SpaceID) async throws { throw NativeSyncError.transport }
    func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) async throws {
        throw NativeSyncError.transport
    }
    func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) async throws -> NativeSyncStored? {
        await cloud.zone.stored(objectID, salt: nil, spaceID: spaceID)
    }
    func replace(_ envelope: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID)
        async throws -> Bool
    {
        guard await cloud.canWrite(contact: contact) else { return false }
        return try await cloud.zone.replace(envelope, over: stored, salt: nil, spaceID: spaceID)
    }
    func upload(_ envelopes: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) async throws -> NativeSyncUpload {
        guard await cloud.hasAccess(contact: contact) else { throw NativeSyncError.cloudCopyRemoved }
        guard await cloud.canWrite(contact: contact) else { return .init(written: []) }
        return try await cloud.zone.upload(envelopes, salt: nil, spaceID: spaceID)
    }
    func fetch(salt: Data?, spaceID: SpaceID, after token: Data?) async throws
        -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
    {
        guard await cloud.hasAccess(contact: contact) else { throw NativeSyncError.cloudCopyRemoved }
        return try await cloud.zone.fetch(salt: nil, spaceID: spaceID, after: token)
    }
    func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) async throws {
        throw NativeSyncCopyFailure.denied
    }
    func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) async throws
        -> Bool
    {
        await cloud.hasAccess(contact: contact)
    }
}

struct SharingDevice {
    let ledger: SwiftDataLedgerRepository
    let engine: NativeSyncEngine
    let service: NativeSharingService
    let keys = NativeSyncTestKeys()
    let access: NativeSpaceAccessDisk
    let state: NativeSyncStateDisk
    let space: SpaceID
    let directory: URL
    let deviceID = UUID()

    init(space: SpaceID, cloud: NativeSharingTestCloud, contact: String?) throws {
        self.space = space
        directory = FileManager.default.temporaryDirectory.appending(path: "sharing-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        access = NativeSpaceAccessDisk(root: directory)
        state = NativeSyncStateDisk(root: directory)
        ledger = try SwiftDataLedgerRepository(
            storeURL: directory.appending(path: "ledger.sqlite"), spaceID: space,
            localOwner: LocalIdentity(displayName: "Synthetic person"), access: access, syncRoot: directory,
            clock: { NativeSyncRecords.clock })
        service = NativeSharingService(
            services: .init(
                authority: cloud, crypto: CryptoKitSyncCrypto(), keys: keys, state: state, access: access))
        let transport: any NativeSyncTransport =
            if let contact { NativeSharedZoneTransport(cloud: cloud, contact: contact) } else { cloud.zone }
        engine = NativeSyncEngine(
            spaceID: space,
            services: .init(
                ledger: ledger, transport: transport, crypto: CryptoKitSyncCrypto(), keys: keys, state: state,
                access: service,
                device: .init(
                    id: deviceID, name: "Synthetic device",
                    participant: { [service] in
                        try await service.currentParticipantID(spaceID: space)
                    })), now: Date.init)
    }

    func commit(_ operations: [LedgerCommandOperation], at instant: Date) async throws {
        let read = try await ledger.read(spaceID: space)
        let command = try LedgerCommand(
            identity: .init(operationID: UUID(), payloadDigest: UUID().uuidString, expectedRevisions: []),
            operations: operations, authorDeviceID: deviceID)
        _ = try await ledger.commit(command, expectedBasis: read.basis, at: instant)
    }

    func commit(_ command: LedgerCommand, at instant: Date) async throws {
        _ = try await ledger.commit(command, expectedBasis: try await ledger.read(spaceID: space).basis, at: instant)
    }

    func book() async throws -> LedgerBook { try await ledger.read(spaceID: space).ledger }
    func remove() { try? FileManager.default.removeItem(at: directory) }
}

extension NativeSharingService {
    func join(_ link: NativeSharingInvitationLink, at instant: Date) async throws {
        try await join(link, localBook: false, at: instant)
    }
}

extension NativeShareGrant {
    private var linkGrant: NativeSyncGrant? {
        guard case .link(_, let keys) = access else { return nil }
        return keys
    }

    var isForDevice: Bool { linkGrant == nil }

    func keys(for link: NativeSharingInvitationLink) throws -> [Int: NativeSyncKey]? {
        let crypto = CryptoKitSyncCrypto()
        return try linkGrant.map {
            try crypto.openKeys(
                $0, with: crypto.invitationKey(of: link.secret), invitationID: link.invitationID,
                ownerKey: link.ownerKey, spaceID: link.spaceID)
        }
    }

    func changingLink(_ change: (inout Data, inout NativeSyncGrant) throws -> Void) rethrows -> Self {
        guard case .link(var terms, var keys) = access else { return self }
        try change(&terms, &keys)
        return .init(sealedOwner: sealedOwner, access: .link(terms: terms, keys: keys))
    }
}
