import Foundation
import VeyrandiApplication
import VeyrandiCore

/// A zone share in memory. It enforces what CloudKit enforces for every client: a read-only participant cannot
/// write, a person off the share cannot read, and a person must accept before they reach the zone.
actor NativeSharingTestCloud: NativeSharingAuthority {
    struct Person {
        let contact: String
        var role: NativeSpaceRole
        var accepted = false
    }

    let zone: NativeSyncTestCloud
    let ownerAccount = "owner-account"
    /// The person whose device calls the recipient methods.
    private var currentContact: String?
    private(set) var people: [String: Person] = [:]
    private var stored: NativeShareDirectory?
    private(set) var directoryWrites = 0

    init(zone: NativeSyncTestCloud) { self.zone = zone }

    func signIn(contact: String) { currentContact = contact }
    private func current() -> (id: String, person: Person)? {
        people.first { $0.value.contact == currentContact }.map { ($0.key, $0.value) }
    }

    func participants(spaceID: SpaceID) -> [NativeShareParticipant] {
        people.map { .init(id: $0.key, name: $0.value.contact, role: $0.value.role, accepted: $0.value.accepted) }
    }

    func addParticipant(
        _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
    ) throws -> (participantID: String, shareURL: URL) {
        guard contact.value != "nobody@example.com" else { throw NativeSharingError.contactNotFound }
        guard !people.values.contains(where: { $0.contact == contact.value }) else {
            throw NativeSharingError.alreadyOnShare
        }
        let id = UUID().uuidString
        people[id] = .init(contact: contact.value, role: role)
        guard let url = URL(string: "https://www.icloud.com/share/\(id)") else {
            throw NativeSharingError.contactNotFound
        }
        return (id, url)
    }

    func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) throws {
        if !roleFailures.isEmpty { throw roleFailures.removeFirst() }
        people[participantID]?.role = role
    }
    func removeParticipant(_ participantID: String, spaceID: SpaceID) throws {
        if !removalFailures.isEmpty { throw removalFailures.removeFirst() }
        people[participantID] = nil
    }
    private var roleFailures: [any Error] = []
    private var removalFailures: [any Error] = []
    /// The next role changes fail with these errors, in order, and change nothing on the share.
    func failRoleChanges(_ failures: [any Error]) { roleFailures = failures }
    /// The next removals fail with these errors, in order, and leave the person on the share.
    func failRemovals(_ failures: [any Error]) { removalFailures = failures }

    func directory(spaceID: SpaceID, zoneOwner: String?) throws -> NativeShareDirectory? {
        if zoneOwner != nil { guard current()?.person.accepted == true else { throw NativeSyncError.cloudCopyRemoved } }
        guard var value = stored else { return nil }
        value.serverVersion = Data(String(version).utf8)
        return value
    }
    /// Fails as CloudKit does when the record changed after the read.
    func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) async throws {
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
    /// The next saves fail with these errors, in order, and store nothing.
    func failSaves(_ failures: [any Error]) { saveFailures = failures }

    func preview(shareURL: URL) throws -> NativeSharePreview {
        guard let person = people[shareURL.lastPathComponent], person.contact == currentContact else {
            throw NativeSharingError.revoked
        }
        return .init(role: person.role, accepted: person.accepted, ownerName: "Synthetic owner")
    }
    func accept(shareURL: URL) throws -> String {
        guard people[shareURL.lastPathComponent]?.contact == currentContact else { throw NativeSharingError.revoked }
        people[shareURL.lastPathComponent]?.accepted = true
        return ownerAccount
    }
    func currentRole(spaceID: SpaceID, zoneOwner: String) -> NativeSpaceRole? {
        guard let person = current()?.person, person.accepted else { return nil }
        return person.role
    }
    func leave(spaceID: SpaceID, zoneOwner: String) {
        if let id = current()?.id { people[id] = nil }
    }
    /// For a test only: writes what an editor could write to this record.
    func replaceDirectory(_ directory: NativeShareDirectory) {
        version += 1
        stored = directory
    }
    func storedDirectory() -> NativeShareDirectory? { stored }
    func roleOf(contact: String) -> NativeSpaceRole? { people.values.first { $0.contact == contact }?.role }
    func hasAccess(contact: String) -> Bool { people.values.contains { $0.contact == contact && $0.accepted } }
    func canWrite(contact: String) -> Bool {
        people.values.contains { $0.contact == contact && $0.accepted && $0.role != .viewer }
    }
}

/// The view of the zone from the shared database of one participant.
struct NativeSharedZoneTransport: NativeSyncTransport {
    let cloud: NativeSharingTestCloud
    let contact: String

    func accountAvailable() async throws -> Bool { true }
    func accountIdentity() async throws -> String? { contact }
    func keyRecord(spaceID: SpaceID) async throws -> NativeSyncKeyRecord? { nil }
    func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) async throws {
        throw NativeSyncError.transport
    }
    func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) async throws -> Set<UUID> {
        guard await cloud.hasAccess(contact: contact) else { throw NativeSyncError.cloudCopyRemoved }
        guard await cloud.canWrite(contact: contact) else { return [] }
        return await cloud.zone.upload(envelopes, spaceID: spaceID)
    }
    func fetch(spaceID: SpaceID, after token: Data?) async throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
        guard await cloud.hasAccess(contact: contact) else { throw NativeSyncError.cloudCopyRemoved }
        return try await cloud.zone.fetch(spaceID: spaceID, after: token)
    }
    func deleteCloudCopy(spaceID: SpaceID) async throws { throw NativeSyncCopyFailure.denied }
    func holdsCloudCopy(spaceID: SpaceID) async throws -> Bool { await cloud.hasAccess(contact: contact) }
}
