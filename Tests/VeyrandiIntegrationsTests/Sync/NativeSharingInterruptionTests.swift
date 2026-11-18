import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

@Suite("Sharing under failure, cancellation and races")
struct NativeSharingInterruptionTests {
    private let records: NativeSyncRecords
    private let zone = NativeSyncTestCloud()
    private let cloud: NativeSharingTestCloud
    private let owner: SharingDevice
    private var now: Date { records.start }
    private static let person = "person@example.com"

    init() throws {
        records = try NativeSyncRecords()
        cloud = NativeSharingTestCloud(zone: zone)
        owner = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
    }

    private func ownerBook() async throws -> NativeSyncRecoveryKit {
        let kit = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
        return kit
    }

    private func invited(_ role: NativeSpaceRole) async throws -> (NativeSharingInvitationLink, SharingDevice) {
        let link = try await owner.service.invite(
            try .init(Self.person), role: role, bookName: "Synthetic book", spaceID: records.space, at: now)
        await cloud.signIn(contact: Self.person)
        return (link, try SharingDevice(space: records.space, cloud: cloud, contact: Self.person))
    }

    private func joined(_ role: NativeSpaceRole) async throws -> SharingDevice {
        let (link, device) = try await invited(role)
        try await device.service.join(link, at: now)
        _ = try await device.engine.sync(at: now)
        return device
    }

    @Test("A role change of a pending invitation is refused, so the invitation still joins")
    func pendingRoleChangeRefused() async throws {
        _ = try await ownerBook()
        let (link, device) = try await invited(.viewer)
        defer { owner.remove(); device.remove() }
        let person = try #require(await cloud.people.first?.key)
        let service = owner.service, space = records.space, moment = now
        await #expect(throws: NativeSharingError.notAllowed) {
            try await service.setRole(.editor, participantID: person, spaceID: space, at: moment)
        }
        #expect(await cloud.roleOf(contact: Self.person) == .viewer)
        try await device.service.join(link, at: now)
        #expect(try device.access.read(spaceID: records.space)?.role == .viewer)
    }

    @Test(
        "A rotation that fails or is cancelled on an owner device without an access record runs again",
        arguments: [true, false])
    func rotationWithoutRecordResumes(cancelled: Bool) async throws {
        _ = try await ownerBook()
        let member = try await joined(.editor)
        defer { owner.remove(); member.remove() }
        let person = try #require(await cloud.people.first?.key)
        try owner.access.remove(spaceID: records.space)
        await cloud.failSaves([cancelled ? CancellationError() : NativeSyncError.transport])
        let service = owner.service, space = records.space, moment = now
        await #expect(throws: (any Error).self) {
            try await service.remove(participantID: person, spaceID: space, at: moment)
        }
        #expect(await cloud.people.isEmpty, "iCloud access of the person ended")
        #expect(try await owner.keys.epochKeys(spaceID: records.space)[2] == nil)

        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.keys.epochKeys(spaceID: records.space)[2] != nil)
        #expect(try owner.access.read(spaceID: records.space)?.rotationPending == false)
        #expect(await cloud.storedDirectory()?.grants.isEmpty == true)
    }

    @Test("A rotation whose key save fails after iCloud took the key leaves no epoch without a key on the device")
    func rotationKeySaveFails() async throws {
        _ = try await ownerBook()
        let member = try await joined(.editor)
        defer { owner.remove(); member.remove() }
        let person = try #require(await cloud.people.first?.key)
        await owner.keys.failNextEpochSave()
        let service = owner.service, space = records.space, moment = now
        await #expect(throws: (any Error).self) {
            try await service.remove(participantID: person, spaceID: space, at: moment)
        }
        #expect(try owner.access.read(spaceID: records.space)?.rotationPending == true)

        _ = try await owner.engine.sync(at: now)
        #expect(try owner.access.read(spaceID: records.space)?.rotationPending == false)
        let directory = try #require(await cloud.storedDirectory())
        let held = try await owner.keys.epochKeys(spaceID: records.space)
        #expect(!directory.epochs.isEmpty)
        #expect(Set(held.keys) == Set(directory.epochs.keys))
    }

    @Test("An invitation that races a key rotation grants the new key")
    func inviteRacesRotation() async throws {
        let kit = try await ownerBook()
        let other = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
        defer { owner.remove(); other.remove() }
        try await other.engine.join(kit)
        var pending = NativeSpaceAccessRecord(spaceID: records.space, role: .owner, issuedAt: now)
        pending.rotationPending = true
        try other.access.save(pending)
        // The other owner device rotates between the read and the save of the invitation.
        let otherEngine = other.engine, moment = now
        await cloud.beforeNextSave { _ = try? await otherEngine.sync(at: moment) }
        let link = try await owner.service.invite(
            try .init(Self.person), role: .viewer, bookName: "Synthetic book", spaceID: records.space, at: now)
        let directory = try #require(await cloud.storedDirectory())
        #expect(directory.epochs[2] != nil, "The rotation landed first")
        let grant = try #require(directory.grants[link.invitationID])
        #expect(Set(grant.keys.keys) == Set(directory.epochs.keys).union([1]))
        let granted = try CryptoKitSyncCrypto().open(try #require(grant.keys[2]), with: link.secret)
        #expect(try await other.keys.epochKeys(spaceID: records.space)[2] == granted)
    }
}
