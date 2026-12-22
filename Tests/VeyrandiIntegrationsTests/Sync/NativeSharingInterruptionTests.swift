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

    private func invited(
        _ role: NativeSpaceRole, contact: String = Self.person
    ) async throws -> (NativeSharingInvitationLink, SharingDevice) {
        let link = try await owner.service.invite(
            try .init(contact), role: role, bookName: "Synthetic book", spaceID: records.space, at: now)
        await cloud.signIn(contact: contact)
        return (link, try SharingDevice(space: records.space, cloud: cloud, contact: contact))
    }

    @Test("A link for a book that this device already holds is refused, and nothing joins")
    func heldBookRefusesJoin() async throws {
        _ = try await ownerBook()
        let (link, device) = try await invited(.editor)
        await #expect(throws: NativeSharingError.mismatch) {
            try await device.service.join(link, localBook: true, at: now)
        }
        #expect(try await device.keys.key(spaceID: records.space) == nil)
        #expect(try device.access.read(spaceID: records.space) == nil)
        #expect(await cloud.hasAccess(contact: Self.person) == false)
        owner.remove(); device.remove()
    }

    @Test("A link from another owner cannot replace the shared book of a member")
    func otherOwnerRefusesJoin() async throws {
        _ = try await ownerBook()
        let device = try await joined(.editor)
        try await device.service.leave(spaceID: records.space, at: now)
        let key = try #require(try await device.keys.key(spaceID: records.space))
        var held = NativeSpaceAccessRecord(
            spaceID: records.space, role: .editor, issuedAt: now, sharedZone: .init(owner: "other", name: "zone"))
        held.standing = .left
        try device.access.save(held)
        let link = try await owner.service.invite(
            try .init(Self.person), role: .editor, bookName: "Synthetic book", spaceID: records.space, at: now)
        await #expect(throws: NativeSharingError.mismatch) {
            try await device.service.join(link, localBook: true, at: now)
        }
        #expect(try await device.keys.key(spaceID: records.space) == key)
        #expect(try device.access.read(spaceID: records.space) == held)
        #expect(await cloud.hasAccess(contact: Self.person) == false)
        owner.remove(); device.remove()
    }

    private func joined(_ role: NativeSpaceRole, contact: String = Self.person) async throws -> SharingDevice {
        let (link, device) = try await invited(role, contact: contact)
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

    @Test("An editor waits for a usable key of the current epoch", arguments: [false, true], [false, true])
    func incompleteRotationKeepsTheCommandLocal(damaged: Bool, duringDownload: Bool) async throws {
        _ = try await ownerBook()
        let editor = try await joined(.editor, contact: "editor@example.com")
        let departed = try await joined(.editor)
        defer { owner.remove(); editor.remove(); departed.remove() }
        let person = try #require(await cloud.people.first { $0.value.contact == Self.person }?.key)
        let previous = try #require(await cloud.storedDirectory())
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        let complete = try #require(await cloud.storedDirectory())
        let invitation = try #require(complete.grants.keys.first)
        var incomplete = complete
        incomplete.grants[invitation] =
            damaged
            ? complete.grants[invitation]?.changingLink { _, keys in
                keys = .init(encapsulatedKey: keys.encapsulatedKey, sealed: Data(keys.sealed.reversed()))
            } : previous.grants[invitation]
        if duringDownload {
            _ = try await owner.engine.sync(at: now)
            await cloud.replaceDirectory(previous)
            await zone.observeFetch { [cloud, incomplete] in await cloud.replaceDirectory(incomplete) }
        } else {
            await cloud.replaceDirectory(incomplete)
        }
        await cloud.signIn(contact: "editor@example.com")
        try await editor.commit([.event(try records.expense("22"))], at: now.addingTimeInterval(60))
        if damaged {
            await #expect(throws: NativeSyncError.missingKey) { try await editor.engine.sync(at: now) }
        } else {
            _ = try await editor.engine.sync(at: now)
        }
        #expect(try await editor.engine.status().waitingCommands == 1)
        #expect(await zone.count == 1)

        await zone.observeFetch {}
        await cloud.replaceDirectory(complete)
        #expect(try await editor.engine.sync(at: now).waitingCommands == 0)
        _ = try await editor.engine.sync(at: now)
        let commands = try await zone.fetch(spaceID: records.space, after: nil).envelopes
            .filter { $0.header.format == NativeSyncHeader.format }
        #expect(commands.map(\.header.epoch) == [1, 2])
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().journal.count == 2)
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
        let otherEngine = other.engine, moment = now
        await cloud.beforeNextSave { _ = try? await otherEngine.sync(at: moment) }
        let link = try await owner.service.invite(
            try .init(Self.person), role: .viewer, bookName: "Synthetic book", spaceID: records.space, at: now)
        let directory = try #require(await cloud.storedDirectory())
        #expect(directory.epochs[2] != nil, "The rotation landed first")
        let grant = try #require(directory.grants[link.invitationID])
        let keys = try #require(try grant.keys(for: link))
        #expect(Set(keys.keys) == Set(directory.epochs.keys).union([1]))
        #expect(try await other.keys.epochKeys(spaceID: records.space)[2] == keys[2])
    }

    @Test("A failed join on a second device keeps the access that the person already has")
    func failedSecondDeviceJoinKeepsAccess() async throws {
        _ = try await ownerBook()
        let (link, first) = try await invited(.editor)
        try await first.service.join(link, at: now)
        let second = try SharingDevice(space: records.space, cloud: cloud, contact: Self.person)
        await cloud.replaceDirectory(.init())
        let service = second.service, moment = now
        await #expect(throws: NativeSharingError.revoked) { try await service.join(link, at: moment) }
        #expect(await cloud.hasAccess(contact: Self.person))
        owner.remove(); first.remove(); second.remove()
    }

    @Test(arguments: [false, true])
    func aFailedLocalMountDiscardsOnlyTheJoinThatItMade(preexistingMembership: Bool) async throws {
        _ = try await ownerBook()
        let (link, first) = try await invited(.editor)
        let mounting = try SharingDevice(space: records.space, cloud: cloud, contact: Self.person)
        defer { owner.remove(); first.remove(); mounting.remove() }
        if preexistingMembership { try await first.service.join(link, at: now) }

        let accepted = try await mounting.service.join(link, localBook: false, at: now)
        #expect(accepted == !preexistingMembership)
        #expect(try await mounting.keys.key(spaceID: records.space) != nil)
        #expect(try await mounting.state.read(spaceID: records.space) != nil)
        try await mounting.service.discardJoin(link, leaveCloud: accepted)
        #expect(try await mounting.keys.key(spaceID: records.space) == nil)
        #expect(try await mounting.state.read(spaceID: records.space) == nil)
        #expect(try mounting.access.read(spaceID: records.space) == nil)
        #expect(await cloud.hasAccess(contact: Self.person) == preexistingMembership)
        await #expect(throws: NativeSharingError.notAllowed) {
            try await mounting.service.discardJoin(link, leaveCloud: true)
        }
    }

    @Test("Moved key records do not open, and the next rotation replaces them without reusing an epoch")
    func movedEpochRecords() async throws {
        _ = try await ownerBook()
        let first = try await joined(.editor, contact: "first@example.com")
        let second = try await joined(.editor)
        let firstID = try #require(await cloud.people.first { $0.value.contact == "first@example.com" }?.key)
        try await owner.service.remove(participantID: firstID, spaceID: records.space, at: now)
        let known = try #require(try await owner.keys.epochKeys(spaceID: records.space)[2])
        var directory = try #require(await cloud.storedDirectory())
        let original: NativeSyncKeyRecord = try #require(directory.epochs[2])
        let crypto = CryptoKitSyncCrypto()
        let foreign = try crypto.seal(crypto.newKey(), epoch: 2, with: crypto.newRecoveryKit(spaceID: records.space))
        directory.epochs[Int.max] = original
        directory.epochs[2] = foreign
        await cloud.replaceDirectory(directory)
        let secondID = try #require(await cloud.people.first { $0.value.contact == Self.person }?.key)
        try await owner.service.remove(participantID: secondID, spaceID: records.space, at: now)
        let after = try #require(await cloud.storedDirectory())
        let kit = try #require(try await owner.keys.kit(spaceID: records.space))
        #expect(after.epochs.keys.sorted() == [2, 3])
        #expect(try CryptoKitSyncCrypto().open(try #require(after.epochs[2]), epoch: 2, with: kit) == known)
        #expect(try await owner.keys.epochKeys(spaceID: records.space)[2] == known)
        owner.remove(); first.remove(); second.remove()
    }
}

struct SharedCommandPermissionTests {
    @Test("A mixed create and trash restore checks both permissions")
    func mixedRestoreRequiresBothPermissions() async throws {
        let records = try NativeSyncRecords()
        let owner = try SharingDevice(
            space: records.space, cloud: NativeSharingTestCloud(zone: NativeSyncTestCloud()), contact: nil)
        let now = records.start
        defer { owner.remove() }
        try await owner.commit(records.setup, at: now)
        let event = try records.expense("12.50")
        try await owner.commit([.event(event)], at: now)
        let target = LedgerEntityReference.event(.init(spaceID: records.space, id: event.id))
        let remove = try LedgerCommand(
            identity: .init(payloadDigest: "remove", expectedRevisions: [.init(target: target, revision: .initial)]),
            operations: [.trashEvents([event.id])], authorDeviceID: owner.deviceID)
        try await owner.commit(remove, at: now)
        let before = try await owner.book()
        let group = try #require(before.trash.first?.group.id)
        let revision = try #require(before.events.first?.metadata.revision)
        let mixed = try LedgerCommand(
            identity: .init(payloadDigest: "mixed", expectedRevisions: [.init(target: target, revision: revision)]),
            operations: [.event(records.expense("2.00")), .restore(group)], authorDeviceID: owner.deviceID)
        #expect(try before.requiredPermissions(for: mixed) == [.create, .restoreEvent])
        try owner.access.save(.init(spaceID: records.space, role: .viewer, issuedAt: now))
        await #expect(throws: NativeSpaceAccessError.notAllowed) { try await owner.commit(mixed, at: now) }
        #expect(try await owner.book() == before)
        try owner.access.save(.init(spaceID: records.space, role: .editor, issuedAt: now))
        try await owner.commit(mixed, at: now)
        #expect(try await owner.book().events.filter { $0.metadata.state.hasFinancialEffect }.count == 2)
    }
}
