import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@testable import VeyrandiIntegrations

@Suite("Member device keys and the end of an invitation secret")
struct NativeSharingKeyTests {
    private let records: NativeSyncRecords
    private let zone = NativeSyncTestCloud()
    private let cloud: NativeSharingTestCloud
    private let owner: SharingDevice
    private let crypto = CryptoKitSyncCrypto()
    private var now: Date { records.start }
    private var later: Date { records.start.addingTimeInterval(60) }
    private var late: Date { now.addingTimeInterval(NativeSharingService.invitationLifetime + 1) }
    private static let person = "person@example.com"

    init() throws {
        records = try NativeSyncRecords()
        cloud = NativeSharingTestCloud(zone: zone)
        owner = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
    }

    private func invited(_ role: NativeSpaceRole = .editor) async throws -> NativeSharingInvitationLink {
        _ = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
        let link = try await owner.service.invite(
            try .init(Self.person), role: role, bookName: "Synthetic book", spaceID: records.space, at: now)
        await cloud.signIn(contact: Self.person)
        return link
    }

    private func device() throws -> SharingDevice {
        try SharingDevice(space: records.space, cloud: cloud, contact: Self.person)
    }

    private func joined(_ link: NativeSharingInvitationLink) async throws -> SharingDevice {
        let device = try device()
        try await device.service.join(link, at: now)
        _ = try await device.engine.sync(at: now)
        return device
    }

    private func confirmed(_ role: NativeSpaceRole = .editor) async throws -> (
        link: NativeSharingInvitationLink, member: SharingDevice, person: String
    ) {
        let link = try await invited(role)
        let member = try await joined(link)
        _ = try await owner.engine.sync(at: now)
        _ = try await member.engine.sync(at: now)
        return (link, member, try #require(await cloud.people.first?.key))
    }

    private func rotate() async throws {
        var record = try #require(try owner.access.read(spaceID: records.space))
        record.rotationPending = true
        try owner.access.save(record)
        _ = try await owner.engine.sync(at: now)
    }

    @Test("Key rotation after confirmation", arguments: [NativeSpaceRole.editor, .viewer])
    func keyRotationAfterConfirmation(role: NativeSpaceRole) async throws {
        let (link, member, _) = try await confirmed(role)
        defer { owner.remove(); member.remove() }
        #expect(try await member.keys.kit(spaceID: records.space) == nil)
        try await rotate()
        try await owner.commit([.event(try records.expense("10"))], at: later)
        _ = try await owner.engine.sync(at: now)

        _ = try await member.engine.sync(at: now)
        let key = try await owner.keys.epochKeys(spaceID: records.space)[2]
        #expect(key != nil)
        #expect(try await member.keys.epochKeys(spaceID: records.space)[2] == key)
        #expect(try await member.book().journal.count == 2)
        let directory = try #require(await cloud.storedDirectory())
        #expect(directory.grants[link.invitationID]?.isForDevice == true)
        for (epoch, record) in directory.epochs {
            #expect(throws: NativeSyncError.wrongRecoveryKit) {
                try crypto.open(record, epoch: epoch, with: link.secret)
            }
        }
    }

    @Test("Substituted public key")
    func substitutedPublicKey() async throws {
        let link = try await invited()
        let member = try await joined(link)
        defer { owner.remove(); member.remove() }
        let stranger = try crypto.newRecoveryKit(spaceID: records.space)
        let forged = try crypto.seal(
            crypto.newMemberKey().publicKey,
            header: .init(
                spaceID: records.space, objectID: link.invitationID, format: "veyrandi-share-reply-1"),
            key: crypto.memberProofKey(of: stranger))
        await cloud.replaceReply(forged.sealed, invitationID: link.invitationID)

        let overview = try await owner.service.overview(spaceID: records.space, at: now)
        let person = try #require(await cloud.people.first?.key)
        #expect(overview.needsInvitation == [person])
        #expect(await cloud.storedDirectory()?.grants.isEmpty == true)
        try await member.commit([.event(try records.expense("10"))], at: later)
        await #expect(throws: NativeSyncError.missingKey) { try await member.engine.sync(at: now) }
        #expect(try await member.engine.status().waitingCommands == 1)

        let again = try await owner.service.inviteDevice(
            of: person, bookName: "Synthetic book", spaceID: records.space, at: now)
        try await member.service.join(again, localBook: true, at: now)
        #expect(try await member.engine.sync(at: now).waitingCommands == 0)
        #expect(try await owner.service.overview(spaceID: records.space, at: now).needsInvitation.isEmpty)
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().journal.count == 2)
    }

    @Test("Old link after confirmation")
    func oldLinkAfterConfirmation() async throws {
        let (link, member, _) = try await confirmed()
        let second = try device()
        defer { owner.remove(); member.remove(); second.remove() }
        await #expect(throws: NativeSharingError.revoked) { try await second.service.join(link, at: now) }
        #expect(try await second.keys.key(spaceID: records.space) == nil)
        #expect(await cloud.openReplies().isEmpty)
        #expect(await cloud.hasAccess(contact: Self.person))
    }

    @Test("Join before the owner syncs")
    func joinBeforeTheOwnerSyncs() async throws {
        let link = try await invited()
        let member = try await joined(link)
        defer { owner.remove(); member.remove() }
        #expect(try await member.book().journal.count == 1)
        #expect(try await member.keys.kit(spaceID: records.space) == link.secret)
        _ = try await member.engine.sync(at: now)
        #expect(try await member.keys.kit(spaceID: records.space) == link.secret)

        _ = try await owner.engine.sync(at: now)
        #expect(await cloud.storedDirectory()?.grants[link.invitationID]?.isForDevice == true)
        #expect(try await member.keys.kit(spaceID: records.space) == link.secret)
        _ = try await member.engine.sync(at: now)
        #expect(try await member.keys.kit(spaceID: records.space) == nil)
        #expect(try await member.book().journal.count == 1)
    }

    @Test("One invitation joins one device, and the device that is second needs a new invitation")
    func twoDevicesUseOneInvitation() async throws {
        let link = try await invited()
        let first = try device()
        let second = try device()
        defer { owner.remove(); first.remove(); second.remove() }
        try await first.service.join(link, at: now)
        try await second.service.join(link, at: now)
        _ = try await second.engine.sync(at: now)
        await #expect(throws: NativeSyncError.missingKey) { try await first.engine.sync(at: now) }
        _ = try await owner.engine.sync(at: now)
        _ = try await second.engine.sync(at: now)
        #expect(try await second.keys.kit(spaceID: records.space) == nil)
        await #expect(throws: NativeSyncError.missingKey) { try await first.engine.sync(at: now) }
    }

    @Test("A second device of a member joins with its own invitation, and both get a rotated key")
    func secondDevice() async throws {
        let (_, first, person) = try await confirmed()
        let link = try await owner.service.inviteDevice(
            of: person, bookName: "Synthetic book", spaceID: records.space, at: now)
        #expect(link.role == .editor)
        let pending = try await owner.service.overview(spaceID: records.space, at: now)
        #expect(pending.invitations.map(\.id) == [link.invitationID])
        #expect(pending.members.count == 1)
        let second = try await joined(link)
        defer { owner.remove(); first.remove(); second.remove() }
        try await rotate()
        let key = try #require(try await owner.keys.epochKeys(spaceID: records.space)[2])
        for device in [first, second] {
            _ = try await device.engine.sync(at: now)
            #expect(try await device.keys.epochKeys(spaceID: records.space)[2] == key)
            #expect(try await device.keys.kit(spaceID: records.space) == nil)
        }
        #expect(try await owner.service.overview(spaceID: records.space, at: now).invitations.isEmpty)
    }

    @Test("Revoking the invitation of a second device rotates the key and keeps the first device")
    func revokeSecondDevice() async throws {
        let (_, first, person) = try await confirmed()
        let link = try await owner.service.inviteDevice(
            of: person, bookName: "Synthetic book", spaceID: records.space, at: now)
        let second = try device()
        defer { owner.remove(); first.remove(); second.remove() }
        try await owner.service.revoke(invitationID: link.invitationID, spaceID: records.space, at: now)
        await #expect(throws: NativeSharingError.revoked) { try await second.service.join(link, at: now) }
        #expect(await cloud.hasAccess(contact: Self.person))
        _ = try await first.engine.sync(at: now)
        #expect(try await first.keys.epochKeys(spaceID: records.space)[2] != nil)
    }

    @Test("Only a person who accepted gets an invitation for another device")
    func inviteDeviceNeedsAMember() async throws {
        _ = try await invited()
        defer { owner.remove() }
        let pending = try #require(await cloud.people.first?.key)
        for person in [pending, "owner-id", "unknown"] {
            await #expect(throws: NativeSharingError.notAllowed) {
                try await owner.service.inviteDevice(
                    of: person, bookName: "Synthetic book", spaceID: records.space, at: now)
            }
        }
        #expect(await cloud.storedDirectory()?.grants.count == 1)
    }

    @Test("A reply that iCloud refuses goes out at the next sync")
    func replyIsRepeated() async throws {
        let link = try await invited()
        await cloud.failSendingReplies([NativeSharingError.transport, NativeSharingError.transport])
        let member = try await joined(link)
        defer { owner.remove(); member.remove() }
        #expect(await cloud.openReplies() == [link.invitationID: nil])
        _ = try await owner.engine.sync(at: now)
        #expect(await cloud.storedDirectory()?.grants[link.invitationID]?.isForDevice == false)
        _ = try await member.engine.sync(at: now)
        _ = try await owner.engine.sync(at: now)
        #expect(await cloud.storedDirectory()?.grants[link.invitationID]?.isForDevice == true)
    }

    @Test("A key that a person with the link planted gives way to the key that the owner signed")
    func signedKeysReplacePlantedKeys() async throws {
        let link = try await invited()
        let member = try await joined(link)
        defer { owner.remove(); member.remove() }
        let honest = try #require(await cloud.storedDirectory())
        var planted = honest
        let fake = try crypto.newKey()
        planted.epochs[2] = try crypto.seal(fake, epoch: 2, with: link.secret)
        planted.grants[link.invitationID] = honest.grants[link.invitationID]?.changingLink { _, keys in
            keys[2] = planted.epochs[2]
        }
        await cloud.replaceDirectory(planted)
        _ = try await member.engine.sync(at: now)
        #expect(try await member.keys.epochKeys(spaceID: records.space)[2] == fake)

        await cloud.replaceDirectory(honest)
        try await rotate()
        _ = try await member.engine.sync(at: now)
        let signed = try #require(try await owner.keys.epochKeys(spaceID: records.space)[2])
        #expect(signed != fake)
        #expect(try await member.keys.epochKeys(spaceID: records.space)[2] == signed)
    }

    @Test("A device grant that the owner did not sign opens no key")
    func unsignedDeviceGrant() async throws {
        let (link, member, _) = try await confirmed()
        defer { owner.remove(); member.remove() }
        let vault = try #require(await member.keys.vault(spaceID: records.space))
        let publicKey = try #require(try vault.memberKey()).publicKey
        var directory = try #require(await cloud.storedDirectory())
        let grant = try #require(directory.grants[link.invitationID])
        let forged = try crypto.sealKeys(
            [1: crypto.newKey(), 2: crypto.newKey()], to: publicKey, invitationID: link.invitationID,
            signedBy: link.secret)
        directory.grants[link.invitationID] = .init(sealedOwner: grant.sealedOwner, access: .device(forged))
        await cloud.replaceDirectory(directory)
        await #expect(throws: NativeSyncError.missingKey) { try await member.engine.sync(at: now) }
        #expect(try await member.keys.vault(spaceID: records.space)?.key() == vault.key())
        #expect(try await member.keys.epochKeys(spaceID: records.space).isEmpty)
    }

    @Test("An older signed grant keeps new records on the device")
    func olderSignedGrant() async throws {
        let (link, member, _) = try await confirmed()
        defer { owner.remove(); member.remove() }
        let older = try #require(await cloud.storedDirectory()?.grants[link.invitationID])
        try await rotate()
        let current = try #require(await cloud.storedDirectory())
        var replayed = current
        replayed.grants[link.invitationID] = older
        await cloud.replaceDirectory(replayed)
        try await member.commit([.event(try records.expense("10"))], at: later)
        #expect(try await member.engine.sync(at: now).waitingCommands == 1)
        await cloud.replaceDirectory(current)
        #expect(try await member.engine.sync(at: now).waitingCommands == 0)
    }

    @Test("An invitation without a reply area leaves no person and no grant")
    func replyAreaFails() async throws {
        _ = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
        defer { owner.remove() }
        await cloud.failOpeningReplies([NativeSharingError.transport])
        await #expect(throws: NativeSharingError.transport) {
            try await owner.service.invite(
                try .init(Self.person), role: .viewer, bookName: "Synthetic book", spaceID: records.space, at: now)
        }
        #expect(await cloud.people.isEmpty)
        #expect(await cloud.storedDirectory()?.grants.isEmpty == true)
    }

    @Test("An invitation that expires without a reply ends, and the person stays and needs a new invitation")
    func expiryWithoutAReply() async throws {
        let link = try await invited()
        let member = try device()
        defer { owner.remove(); member.remove() }
        try await member.service.join(link, at: now)
        let overview = try await owner.service.overview(spaceID: records.space, at: late)
        #expect(overview.members.count == 1)
        #expect(overview.needsInvitation == Set(overview.members.map(\.id)))
        #expect(await cloud.openReplies().isEmpty)
        await #expect(throws: NativeSyncError.missingKey) { try await member.engine.sync(at: late) }
    }

    @Test("A join with a new invitation that cannot save its keys keeps the keys and access of the device")
    func failedSecondInvitationKeepsTheDevice() async throws {
        let (_, member, person) = try await confirmed()
        defer { owner.remove(); member.remove() }
        let access = try member.access.read(spaceID: records.space)
        let publicKey = try await member.keys.vault(spaceID: records.space)?.memberKey()?.publicKey
        let link = try await owner.service.inviteDevice(
            of: person, bookName: "Synthetic book", spaceID: records.space, at: now)
        await member.keys.failNextEpochSave()
        await #expect(throws: (any Error).self) {
            try await member.service.join(link, localBook: true, at: now)
        }
        #expect(try member.access.read(spaceID: records.space) == access)
        #expect(try await member.keys.vault(spaceID: records.space)?.memberKey()?.publicKey == publicKey)
        _ = try await member.engine.sync(at: now)
    }

    @MainActor
    @Test("The Members page makes an invitation for another device")
    func membersPageInvitesADevice() async throws {
        let (_, member, _) = try await confirmed()
        defer { owner.remove(); member.remove() }
        let moment = now
        let page = NativeSharingSession(
            spaceID: records.space, bookName: "Synthetic book", service: owner.service, now: { moment },
            joinBook: { _ in nil })
        await page.load()
        await page.inviteDevice(of: try #require(page.overview.members.first))
        #expect(page.failure == nil)
        #expect(page.overview.invitations.map(\.id) == [page.createdLink?.invitationID])
    }
}
