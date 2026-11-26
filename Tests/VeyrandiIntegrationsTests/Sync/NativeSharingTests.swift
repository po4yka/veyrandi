import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

@testable import VeyrandiIntegrations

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
                access: service))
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

@Suite("Members, invitations and enforced access")
struct NativeSharingTests {
    private let records: NativeSyncRecords
    private let zone = NativeSyncTestCloud()
    private let cloud: NativeSharingTestCloud
    private let owner: SharingDevice
    private var now: Date { records.start }
    private var later: Date { records.start.addingTimeInterval(60) }
    private static let person = "person@example.com"

    init() throws {
        records = try NativeSyncRecords()
        cloud = NativeSharingTestCloud(zone: zone)
        owner = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
    }

    private func ownerBook() async throws {
        _ = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
    }

    private func invited(
        _ role: NativeSpaceRole, contact: String = Self.person
    ) async throws -> (link: NativeSharingInvitationLink, device: SharingDevice) {
        let link = try await owner.service.invite(
            try .init(contact), role: role, bookName: "Synthetic book", spaceID: records.space, at: now)
        await cloud.signIn(contact: contact)
        return (link, try SharingDevice(space: records.space, cloud: cloud, contact: contact))
    }

    private func joined(_ role: NativeSpaceRole, contact: String = Self.person) async throws -> SharingDevice {
        let (link, device) = try await invited(role, contact: contact)
        try await device.service.join(link, at: now)
        _ = try await device.engine.sync(at: now)
        return device
    }

    @Test("A mixed create and trash restore checks both permissions")
    func mixedRestoreRequiresBothPermissions() async throws {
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

    @Test("A viewer cannot commit to the ledger, and the book does not change")
    func viewerCommitDenied() async throws {
        try await ownerBook()
        let viewer = try await joined(.viewer)
        let before = try await viewer.book().journal.count
        await #expect(throws: NativeSpaceAccessError.notAllowed) {
            try await viewer.commit([.event(try records.expense("10"))], at: later)
        }
        #expect(try await viewer.book().journal.count == before)
        owner.remove(); viewer.remove()
    }

    @Test("A viewer still receives the owner's records")
    func viewerReads() async throws {
        try await ownerBook()
        let viewer = try await joined(.viewer)
        #expect(try await viewer.book().journal.count == 1)
        try await owner.commit([.event(try records.expense("10"))], at: later)
        _ = try await owner.engine.sync(at: now)
        _ = try await viewer.engine.sync(at: now)
        #expect(try await viewer.book().journal.count == 2)
        owner.remove(); viewer.remove()
    }

    @Test("An editor commits, and the owner receives the record")
    func editorWrites() async throws {
        try await ownerBook()
        let editor = try await joined(.editor)
        try await editor.commit([.event(try records.expense("10"))], at: later)
        _ = try await editor.engine.sync(at: now)
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().journal.count == 2)
        owner.remove(); editor.remove()
    }

    @Test("A private book has no access record and commits as before")
    func privateBook() async throws {
        try await owner.commit(records.setup, at: now)
        #expect(try owner.access.read(spaceID: records.space) == nil)
        #expect(try await owner.book().journal.count == 1)
        owner.remove()
    }

    @Test("An unreadable access record denies a write")
    func unreadableAccessDenies() async throws {
        let file = owner.directory.appending(path: "space-access/\(records.space.rawValue.uuidString).json")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("not a record".utf8).write(to: file)
        await #expect(throws: NativeSpaceAccessError.accessUnknown) {
            try await owner.commit(records.setup, at: now)
        }
        owner.remove()
    }

    @Test("The Core rule decides each role")
    func rolePermissions() {
        let space = SpaceID()
        let record = { (role: NativeSpaceRole) in
            NativeSpaceAccessRecord(spaceID: space, role: role, issuedAt: Date(timeIntervalSince1970: 100))
        }
        let moment = Date(timeIntervalSince1970: 200)
        #expect(record(.owner).allows(.invite, at: moment))
        #expect(record(.editor).allows(.delete, at: moment))
        #expect(!record(.editor).allows(.invite, at: moment))
        #expect(!record(.editor).allows(.export, at: moment))
        #expect(record(.viewer).allows(.read, at: moment))
        #expect(!record(.viewer).allows(.create, at: moment))
        var removed = record(.editor)
        removed.standing = .removed
        #expect(!removed.allows(.read, at: moment))
    }

    @Test("An invitation needs sync, because the book must be in iCloud")
    func inviteNeedsSync() async throws {
        await #expect(throws: NativeSharingError.syncRequired) {
            try await owner.service.invite(
                try .init(Self.person), role: .viewer, bookName: "Synthetic book", spaceID: records.space, at: now)
        }
        #expect(await cloud.people.isEmpty)
        owner.remove()
    }

    @Test("Ownership does not move through an invitation")
    func cannotInviteOwner() async throws {
        try await ownerBook()
        await #expect(throws: NativeSharingError.notAllowed) {
            try await owner.service.invite(
                try .init(Self.person), role: .owner, bookName: "Synthetic book", spaceID: records.space, at: now)
        }
        owner.remove()
    }

    @Test("A member cannot invite, change a role, or remove a person")
    func memberCannotManage() async throws {
        try await ownerBook()
        let editor = try await joined(.editor)
        let service = editor.service, space = records.space, moment = now
        await #expect(throws: NativeSharingError.notAllowed) {
            try await service.invite(
                try .init("other@example.com"), role: .viewer, bookName: "Synthetic book", spaceID: space, at: moment)
        }
        await #expect(throws: NativeSharingError.notAllowed) {
            try await service.setRole(.editor, participantID: "any", spaceID: space, at: moment)
        }
        await #expect(throws: NativeSharingError.notAllowed) {
            try await service.remove(participantID: "any", spaceID: space, at: moment)
        }
        owner.remove(); editor.remove()
    }

    @Test("The link text round trips, and no description shows its secret")
    func linkRoundTrip() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.viewer)
        let parsed = try NativeSharingInvitationLink(text: link.text)
        #expect(parsed == link)
        #expect(!String(describing: link).contains(link.secret.code.base64EncodedString()))
        #expect(!String(reflecting: link).contains(link.secret.code.base64EncodedString()))
        #expect(!String(describing: try NativeSharingContact(Self.person)).contains("person"))
        for bad in [
            "", "veyrandi://join", "veyrandi://open#abc", "https://example.com/join#abc", "veyrandi://join#%%%",
        ] {
            #expect(throws: NativeSharingError.invalidLink) { try NativeSharingInvitationLink(text: bad) }
        }
        owner.remove(); device.remove()
    }

    @Test("An expired invitation leaves the device as it was")
    func expiredInvitation() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        let late = now.addingTimeInterval(NativeSharingService.invitationLifetime + 1)
        await #expect(throws: NativeSharingError.expired) { try await device.service.join(link, at: late) }
        #expect(try device.access.read(spaceID: records.space) == nil)
        #expect(await device.keys.key(spaceID: records.space) == nil)
        #expect(try await device.state.read(spaceID: records.space) == nil)
        #expect(await cloud.hasAccess(contact: Self.person) == false)
        owner.remove(); device.remove()
    }

    @Test("The owner ends an expired invitation, and iCloud forgets the person")
    func ownerExpires() async throws {
        try await ownerBook()
        let (_, device) = try await invited(.editor)
        let late = now.addingTimeInterval(NativeSharingService.invitationLifetime + 1)
        let overview = try await owner.service.overview(spaceID: records.space, at: late)
        #expect(overview.invitations.isEmpty)
        #expect(await cloud.people.isEmpty)
        #expect(await cloud.storedDirectory()?.grants.isEmpty == true)
        owner.remove(); device.remove()
    }

    @Test("A revoked invitation cannot join, and no key reaches the device")
    func revokedInvitation() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        let pending = try await owner.service.overview(spaceID: records.space, at: now)
        #expect(pending.invitations.count == 1)
        #expect(pending.members.isEmpty)
        try await owner.service.revoke(invitationID: link.invitationID, spaceID: records.space, at: now)
        await #expect(throws: NativeSharingError.revoked) { try await device.service.join(link, at: now) }
        #expect(await device.keys.key(spaceID: records.space) == nil)
        #expect(try device.access.read(spaceID: records.space) == nil)
        owner.remove(); device.remove()
    }

    @Test("A link cannot raise its role above what iCloud grants")
    func linkCannotRaiseRole() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.viewer)
        let forged = NativeSharingInvitationLink(
            invitationID: link.invitationID, shareURL: link.shareURL, secret: link.secret, bookName: link.bookName,
            role: .editor, expiresAt: link.expiresAt)
        await #expect(throws: NativeSharingError.mismatch) { try await device.service.join(forged, at: now) }
        #expect(await device.keys.key(spaceID: records.space) == nil)
        owner.remove(); device.remove()
    }

    @Test("A forged grant fails authentication: nothing joins, and iCloud access ends again")
    func forgedGrant() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        var directory = try #require(await cloud.storedDirectory())
        let grant = try #require(directory.grants[link.invitationID])
        directory.grants[link.invitationID] = .init(
            sealedOwner: grant.sealedOwner, sealedTerms: Data(grant.sealedTerms.reversed()), keys: grant.keys)
        await cloud.replaceDirectory(directory)
        await #expect(throws: NativeSharingError.mismatch) { try await device.service.join(link, at: now) }
        #expect(await device.keys.key(spaceID: records.space) == nil)
        #expect(await cloud.hasAccess(contact: Self.person) == false)
        owner.remove(); device.remove()
    }

    @Test("A joined member appears as a member, and a second join is refused")
    func joinedMember() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        try await device.service.join(link, at: now)
        let overview = try await owner.service.overview(spaceID: records.space, at: now)
        #expect(overview.members.map(\.role) == [.editor])
        #expect(overview.invitations.isEmpty)
        await #expect(throws: NativeSharingError.alreadyJoined) { try await device.service.join(link, at: now) }
        owner.remove(); device.remove()
    }

    @Test("Work from before a downgrade stays waiting, then uploads once when write access returns")
    func downgradeKeepsWork() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        try await member.commit([.event(try records.expense("10"))], at: later)
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.setRole(.viewer, participantID: person, spaceID: records.space, at: now)

        let downgraded = try await member.engine.sync(at: now)
        #expect(downgraded.waitingCommands == 1)
        let record = try #require(try member.access.read(spaceID: records.space))
        #expect(record.role == .viewer)
        #expect(record.change?.previousRole == .editor)
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().journal.count == 1)
        await #expect(throws: NativeSpaceAccessError.notAllowed) {
            try await member.commit([.event(try records.expense("5"))], at: later)
        }

        try await owner.service.setRole(.editor, participantID: person, spaceID: records.space, at: now)
        let restored = try await member.engine.sync(at: now)
        #expect(restored.waitingCommands == 0)
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().journal.count == 2)
        owner.remove(); member.remove()
    }

    @Test("A role change that iCloud refuses fails, and the same change goes through on the next try")
    func refusedRoleChangeCanBeRepeated() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        let person = try #require(await cloud.people.first?.key)
        await cloud.failRoleChanges([NativeSharingError.transport])
        await #expect(throws: NativeSharingError.transport) {
            try await owner.service.setRole(.viewer, participantID: person, spaceID: records.space, at: now)
        }
        #expect(await cloud.people[person]?.role == .editor)

        try await owner.service.setRole(.viewer, participantID: person, spaceID: records.space, at: now)
        #expect(await cloud.people[person]?.role == .viewer)
        _ = try await member.engine.sync(at: now)
        #expect(try member.access.read(spaceID: records.space)?.role == .viewer)
        owner.remove(); member.remove()
    }

    @Test("A removal that iCloud refuses fails, and the same removal goes through on the next try")
    func refusedRemovalCanBeRepeated() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        let person = try #require(await cloud.people.first?.key)
        await cloud.failRemovals([NativeSharingError.transport])
        await #expect(throws: NativeSharingError.transport) {
            try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        }
        #expect(await cloud.people[person] != nil)

        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        #expect(await cloud.people[person] == nil)
        await #expect(throws: NativeSyncError.accessEnded) { try await member.engine.sync(at: now) }
        owner.remove(); member.remove()
    }

    @Test("Remove person rotates the key on an owner device that has no access record")
    func removeWithoutAnAccessRecordStillRotates() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        let person = try #require(await cloud.people.first?.key)
        try owner.access.remove(spaceID: records.space)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        #expect(await owner.keys.epochKeys(spaceID: records.space)[2] != nil)
        owner.remove(); member.remove()
    }

    @Test("A removed member keeps the local copy, cannot write, and their waiting work is not reported as synced")
    func removedMember() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        try await member.commit([.event(try records.expense("10"))], at: later)
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)

        await #expect(throws: NativeSyncError.accessEnded) { try await member.engine.sync(at: now) }
        let record = try #require(try member.access.read(spaceID: records.space))
        #expect(record.standing == .removed)
        #expect(try await member.book().journal.count == 2)
        #expect(try await member.engine.status().waitingCommands == 1)
        await #expect(throws: NativeSpaceAccessError.accessEnded) {
            try await member.commit([.event(try records.expense("5"))], at: later)
        }
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().journal.count == 1)
        owner.remove(); member.remove()
    }

    @Test("A removal rotates the key: later records stay closed to the old key, and open for everyone who remains")
    func removalRotatesKey() async throws {
        try await ownerBook()
        let stays = try await joined(.editor, contact: "stays@example.com")
        await cloud.signIn(contact: Self.person)
        let leaves = try await joined(.editor)
        let removedKey = try #require(await leaves.keys.key(spaceID: records.space))
        let person = try #require(await cloud.people.first { $0.value.contact == Self.person }?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        #expect(await cloud.storedDirectory()?.grants.count == 1)

        try await owner.commit([.event(try records.expense("10"))], at: later)
        _ = try await owner.engine.sync(at: now)
        let latest = try await zone.fetch(spaceID: records.space, after: nil).envelopes
        let rotated = try #require(latest.first { $0.header.epoch == 2 })
        #expect(throws: (any Error).self) { try CryptoKitSyncCrypto().open(rotated, key: removedKey) }

        await cloud.signIn(contact: "stays@example.com")
        _ = try await stays.engine.sync(at: now)
        #expect(try await stays.book().journal.count == 2)
        #expect(await stays.keys.epochKeys(spaceID: records.space)[2] != nil)
        owner.remove(); stays.remove(); leaves.remove()
    }

    @Test("A rotation that failed runs again before the next sync")
    func rotationResumes() async throws {
        try await ownerBook()
        let member = try await joined(.viewer)
        var record = NativeSpaceAccessRecord(spaceID: records.space, role: .owner, issuedAt: now)
        record.rotationPending = true
        try owner.access.save(record)
        _ = try await owner.engine.sync(at: now)
        #expect(try owner.access.read(spaceID: records.space)?.rotationPending == false)
        #expect(await owner.keys.epochKeys(spaceID: records.space)[2] != nil)
        owner.remove(); member.remove()
    }

    @Test("Another device of the owner gets the rotated key from the recovery kit")
    func ownerOtherDevice() async throws {
        let kit = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
        let member = try await joined(.viewer)
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        try await owner.commit([.event(try records.expense("10"))], at: later)
        _ = try await owner.engine.sync(at: now)

        let other = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
        try await other.engine.join(kit)
        _ = try await other.engine.sync(at: now)
        _ = try await other.engine.sync(at: now)
        #expect(try await other.book().journal.count == 2)
        owner.remove(); member.remove(); other.remove()
    }

    @Test("Leaving ends iCloud access and keeps the local copy; the owner's book does not change, and the key rotates")
    func leaving() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        try await member.service.leave(spaceID: records.space, at: now)
        #expect(await cloud.hasAccess(contact: Self.person) == false)
        #expect(try member.access.read(spaceID: records.space)?.standing == .left)
        #expect(try await member.book().journal.count == 1)
        await #expect(throws: NativeSpaceAccessError.accessEnded) {
            try await member.commit([.event(try records.expense("5"))], at: later)
        }
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().journal.count == 1)
        #expect(await owner.keys.epochKeys(spaceID: records.space)[2] != nil)
        owner.remove(); member.remove()
    }

    @Test("Access that returns after a false removal continues without a new invitation")
    func removalIsRechecked() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        await cloud.signIn(contact: "other-account@example.com")
        await #expect(throws: NativeSyncError.accessEnded) { try await member.engine.sync(at: now) }
        #expect(try member.access.read(spaceID: records.space)?.standing == .removed)
        await cloud.signIn(contact: Self.person)
        _ = try await member.engine.sync(at: now)
        #expect(try member.access.read(spaceID: records.space)?.standing == .active)
        try await member.commit([.event(try records.expense("10"))], at: later)
        owner.remove(); member.remove()
    }

}

extension NativeSharingTests {
    @Test("The owner's other device uploads under the rotated key, even with nothing to download")
    func otherDeviceSealsUnderNewKey() async throws {
        let kit = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
        let other = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
        try await other.engine.join(kit)
        _ = try await other.engine.sync(at: now)
        let member = try await joined(.viewer)
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        try await other.commit([.event(try records.expense("10"))], at: later)
        _ = try await other.engine.sync(at: now)
        let latest = try await zone.fetch(spaceID: records.space, after: nil).envelopes
            .filter { $0.header.format == NativeSyncHeader.format }
        #expect(latest.contains { $0.header.epoch == 2 })
        #expect(!latest.contains { $0.header.epoch == 1 && $0.header.objectID != latest.first?.header.objectID })
        owner.remove(); other.remove(); member.remove()
    }

}

extension NativeSharingTests {
    @Test("An invitation from a stale owner device grants every epoch")
    func staleDeviceInvites() async throws {
        let kit = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
        let other = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
        try await other.engine.join(kit)
        let first = try await joined(.viewer)
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        let link = try await other.service.invite(
            try .init("late@example.com"), role: .viewer, bookName: "Synthetic book", spaceID: records.space, at: now)
        #expect(await cloud.storedDirectory()?.grants[link.invitationID]?.keys[2] != nil)
        owner.remove(); other.remove(); first.remove()
    }

    @Test("Revoking a person who already accepted rotates the key")
    func revokeAfterAcceptRotates() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        try await device.service.join(link, at: now)
        try await owner.service.revoke(invitationID: link.invitationID, spaceID: records.space, at: now)
        #expect(await cloud.people.isEmpty)
        #expect(await owner.keys.epochKeys(spaceID: records.space)[2] != nil)
        owner.remove(); device.remove()
    }

    @Test("An invitation cannot silently change a person who is on the share")
    func reinviteRefused() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        let space = records.space, moment = now, service = owner.service
        await #expect(throws: NativeSharingError.alreadyOnShare) {
            try await service.invite(
                try .init(Self.person), role: .viewer, bookName: "Synthetic book", spaceID: space, at: moment)
        }
        #expect(await cloud.roleOf(contact: Self.person) == .editor)
        owner.remove(); member.remove()
    }

    @Test("Two devices that rotate together publish one key for each epoch")
    func rotationRace() async throws {
        let kit = try await owner.engine.enable()
        try await owner.commit(records.setup, at: now)
        _ = try await owner.engine.sync(at: now)
        let member = try await joined(.viewer)
        let other = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
        try await other.engine.join(kit)
        try other.access.save(.init(spaceID: records.space, role: .owner, issuedAt: now))
        var pending = NativeSpaceAccessRecord(spaceID: records.space, role: .owner, issuedAt: now)
        pending.rotationPending = true
        try other.access.save(pending)
        let otherEngine = other.engine, moment = now, cloud = cloud
        await cloud.beforeNextSave { _ = try? await otherEngine.sync(at: moment) }
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        let mine = await owner.keys.epochKeys(spaceID: records.space)
        let theirs = await other.keys.epochKeys(spaceID: records.space)
        let directory = try #require(await cloud.storedDirectory())
        for (epoch, key) in mine {
            let sealed = try #require(directory.epochs[epoch])
            #expect(try CryptoKitSyncCrypto().open(sealed, with: kit) == key)
        }
        for (epoch, key) in theirs {
            let sealed = try #require(directory.epochs[epoch])
            #expect(try CryptoKitSyncCrypto().open(sealed, with: kit) == key)
        }
        owner.remove(); other.remove(); member.remove()
    }

    @Test("A grant moved to another person fails authentication and gets no new key")
    func redirectedGrant() async throws {
        try await ownerBook()
        let stays = try await joined(.editor, contact: "stays@example.com")
        await cloud.signIn(contact: Self.person)
        let (link, leaver) = try await invited(.editor)
        try await leaver.service.join(link, at: now)
        var directory = try #require(await cloud.storedDirectory())
        let staysID = try #require(directory.grants.keys.first { $0 != link.invitationID })
        directory.grants[link.invitationID] = .init(
            sealedOwner: try #require(directory.grants[staysID]).sealedOwner,
            sealedTerms: try #require(directory.grants[link.invitationID]).sealedTerms,
            keys: try #require(directory.grants[link.invitationID]).keys)
        await cloud.replaceDirectory(directory)
        let person = try #require(await cloud.people.first { $0.value.contact == Self.person }?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        let after = try #require(await cloud.storedDirectory())
        #expect(after.grants[link.invitationID]?.keys[2] == nil)
        #expect(after.grants[staysID]?.keys[2] != nil)
        owner.remove(); stays.remove(); leaver.remove()
    }

    @Test("A failed rejoin of a removed person leaves the book denied")
    func failedRejoinStaysDenied() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        try await device.service.join(link, at: now)
        var left = try #require(try device.access.read(spaceID: records.space))
        left.standing = .removed
        try device.access.save(left)
        await cloud.replaceDirectory(.init())
        let service = device.service, moment = now
        await #expect(throws: NativeSharingError.revoked) { try await service.join(link, at: moment) }
        #expect(try device.access.read(spaceID: records.space)?.standing == .removed)
        await #expect(throws: NativeSpaceAccessError.accessEnded) {
            try await device.commit([.event(try records.expense("5"))], at: later)
        }
        owner.remove(); device.remove()
    }

    @Test("Rejoining keeps sync progress")
    func rejoinKeepsProgress() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        try await device.service.join(link, at: now)
        _ = try await device.engine.sync(at: now)
        let progress = try #require(try await device.state.read(spaceID: records.space))
        #expect(progress.token != nil)
        try await device.service.leave(spaceID: records.space, at: now)
        let again = try await owner.service.invite(
            try .init(Self.person), role: .editor, bookName: "Synthetic book", spaceID: records.space, at: now)
        try await device.service.join(again, at: now)
        #expect(try await device.state.read(spaceID: records.space)?.token == progress.token)
        owner.remove(); device.remove()
    }

    @Test("A record of an epoch without a key is listed and fetched again, not lost")
    func unknownEpochWaits() async throws {
        try await ownerBook()
        let member = try await joined(.editor)
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.setRole(.editor, participantID: person, spaceID: records.space, at: now)
        let key = try CryptoKitSyncCrypto().newKey()
        let object = UUID()
        let envelope = try CryptoKitSyncCrypto().seal(
            Data(repeating: 1, count: 16), header: .init(spaceID: records.space, objectID: object, epoch: 9), key: key)
        _ = await zone.upload([envelope], spaceID: records.space)
        let before = try #require(try await member.state.read(spaceID: records.space)?.token)
        let status = try await member.engine.sync(at: now)
        #expect(status.damaged == 1)
        #expect(try await member.state.read(spaceID: records.space)?.token == before)
        owner.remove(); member.remove()
    }

    @Test("Joining does not touch a private book of this person")
    func privateBookStays() async throws {
        try await ownerBook()
        let (link, device) = try await invited(.editor)
        let privateSpace = SpaceID()
        try await device.service.join(link, at: now)
        #expect(try device.access.read(spaceID: privateSpace) == nil)
        #expect(await device.keys.key(spaceID: privateSpace) == nil)
        try device.access.require(.create, spaceID: privateSpace, at: now)
        owner.remove(); device.remove()
    }
}

@MainActor
@Suite("Members page session")
struct NativeSharingSessionTests {
    private let records: NativeSyncRecords
    private let cloud: NativeSharingTestCloud
    private let owner: SharingDevice
    private static let person = "person@example.com"

    init() throws {
        records = try NativeSyncRecords()
        cloud = NativeSharingTestCloud(zone: NativeSyncTestCloud())
        owner = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
    }

    private func page(
        _ device: SharingDevice,
        join: @escaping @MainActor (NativeSharingInvitationLink) async -> NativeSharingError? = { _ in nil }
    ) -> NativeSharingSession {
        NativeSharingSession(
            spaceID: records.space, bookName: "Synthetic book", service: device.service, joinBook: join)
    }

    private func ownerBook() async throws {
        _ = try await owner.engine.enable()
        try await owner.commit(records.setup, at: records.start)
        _ = try await owner.engine.sync(at: records.start)
    }

    @Test("An invitation before sync shows the failure, and the page stays usable")
    func inviteNeedsSync() async throws {
        let ownerPage = page(owner)
        await ownerPage.invite(contact: Self.person, role: .viewer)
        #expect(ownerPage.failure == .syncRequired)
        #expect(ownerPage.createdLink == nil)
        #expect(!ownerPage.busy)
        owner.remove()
    }

    @Test("The owner invites, sees the invitation, and revokes it")
    func inviteAndRevoke() async throws {
        try await ownerBook()
        let ownerPage = page(owner)
        await ownerPage.load()
        #expect(ownerPage.overview == .privateBook)
        await ownerPage.invite(contact: Self.person, role: .editor)
        #expect(ownerPage.createdLink?.role == .editor)
        let invitation = try #require(ownerPage.overview.invitations.first)
        ownerPage.clearCreatedLink()
        #expect(ownerPage.createdLink == nil)
        await ownerPage.revoke(invitation)
        #expect(ownerPage.overview.invitations.isEmpty)
        #expect(ownerPage.failure == nil)
        owner.remove()
    }

    @Test("A person previews a link, joins through the page, gets a new role, and leaves")
    func joinChangeAndLeave() async throws {
        try await ownerBook()
        let ownerPage = page(owner)
        await ownerPage.invite(contact: Self.person, role: .editor)
        let link = try #require(ownerPage.createdLink)
        await cloud.signIn(contact: Self.person)
        let device = try SharingDevice(space: records.space, cloud: cloud, contact: Self.person)
        let service = device.service
        let memberPage = page(device) { link in
            do {
                try await service.join(link, at: Date())
                return nil
            } catch { return error as? NativeSharingError ?? .transport }
        }
        await memberPage.prepareJoin(text: "veyrandi://join")
        #expect(memberPage.failure == .invalidLink)
        memberPage.cancelJoin()
        #expect(memberPage.failure == nil)
        await memberPage.prepareJoin(text: link.text)
        #expect(memberPage.joining?.preview.role == .editor)
        #expect(await memberPage.confirmJoin())
        #expect(memberPage.joining == nil)
        #expect(await !memberPage.confirmJoin(), "Nothing waits to join after a join.")
        await memberPage.reloadAccess()
        #expect(memberPage.access?.standing == .active)

        await ownerPage.load()
        let member = try #require(ownerPage.overview.members.first)
        await ownerPage.setRole(.viewer, member: member)
        #expect(ownerPage.overview.members.map(\.role) == [.viewer])
        await memberPage.acknowledgeChange()
        await memberPage.leave()
        #expect(memberPage.failure == nil)
        #expect(memberPage.access?.standing == .left)
        owner.remove(); device.remove()
    }

    @Test("The owner removes a member from the page")
    func removeMember() async throws {
        try await ownerBook()
        let ownerPage = page(owner)
        await ownerPage.invite(contact: Self.person, role: .viewer)
        let link = try #require(ownerPage.createdLink)
        await cloud.signIn(contact: Self.person)
        let device = try SharingDevice(space: records.space, cloud: cloud, contact: Self.person)
        try await device.service.join(link, at: Date())
        await ownerPage.load()
        let member = try #require(ownerPage.overview.members.first)
        await ownerPage.remove(member)
        #expect(ownerPage.overview.members.isEmpty)
        #expect(ownerPage.failure == nil)
        owner.remove(); device.remove()
    }
}

extension NativeSharingTests {
    private var afterRecord: Date { later.addingTimeInterval(60) }

    private func sharedRecord(_ amount: String) async throws -> LedgerEvent {
        let record = try records.expense(amount)
        try await owner.commit([.event(record)], at: later)
        _ = try await owner.engine.sync(at: now)
        return record
    }

    @Test("An editor trashes and restores a shared record, and the owner receives both changes")
    func editorTrashesAndRestores() async throws {
        try await ownerBook()
        let record = try await sharedRecord("10")
        let editor = try await joined(.editor)
        let reference = ScopedReference<LedgerEvent>(spaceID: records.space, id: record.id)
        try await editor.commit(
            NativeRecordActions.trash(
                [reference], book: try await editor.book(), deviceID: editor.deviceID, operationID: UUID(),
                at: afterRecord),
            at: afterRecord)
        _ = try await editor.engine.sync(at: now)
        _ = try await owner.engine.sync(at: now)
        let trashed = try await owner.book()
        #expect(trashed.events.first { $0.id == record.id }?.metadata.state.isActive == false)
        let group = try #require(trashed.trash.first)

        let restore = try NativeRecordActions.restore(
            .init(spaceID: records.space, id: group.group.id), book: try await editor.book(),
            deviceID: editor.deviceID, operationID: UUID(), at: afterRecord.addingTimeInterval(60))
        try await editor.commit(restore, at: afterRecord.addingTimeInterval(60))
        _ = try await editor.engine.sync(at: now)
        _ = try await owner.engine.sync(at: now)
        #expect(try await owner.book().events.first { $0.id == record.id }?.metadata.state.isActive == true)
        owner.remove(); editor.remove()
    }

    @Test("An editor's note on a shared record reaches the owner")
    func editorEditsNote() async throws {
        try await ownerBook()
        let record = try await sharedRecord("10")
        let editor = try await joined(.editor)
        let current = try #require(try await editor.book().events.first { $0.id == record.id })
        let (edited, expected) = try records.edit(current, note: "Shared lunch")
        let command = try LedgerCommand(
            identity: .init(operationID: UUID(), payloadDigest: UUID().uuidString, expectedRevisions: expected),
            operations: [.event(edited)], authorDeviceID: editor.deviceID)
        try await editor.commit(command, at: afterRecord)
        _ = try await editor.engine.sync(at: now)
        _ = try await owner.engine.sync(at: now)
        let note = try await owner.book().events.first { $0.id == record.id }?.content.annotations.note
        #expect(note == "Shared lunch")
        owner.remove(); editor.remove()
    }

    @Test("A viewer cannot trash a shared record, and the owner's record stays active")
    func viewerCannotTrash() async throws {
        try await ownerBook()
        let record = try await sharedRecord("10")
        let viewer = try await joined(.viewer)
        let command = try NativeRecordActions.trash(
            [.init(spaceID: records.space, id: record.id)], book: try await viewer.book(),
            deviceID: viewer.deviceID, operationID: UUID(), at: afterRecord)
        await #expect(throws: NativeSpaceAccessError.notAllowed) { try await viewer.commit(command, at: afterRecord) }
        #expect(try await viewer.book().events.first { $0.id == record.id }?.metadata.state.isActive == true)
        #expect(try await viewer.engine.status().waitingCommands == 0)
        owner.remove(); viewer.remove()
    }

    @Test("A removed member cannot restore a shared record from Trash")
    func removedMemberCannotRestore() async throws {
        try await ownerBook()
        let record = try await sharedRecord("10")
        try await owner.commit(
            NativeRecordActions.trash(
                [.init(spaceID: records.space, id: record.id)], book: try await owner.book(),
                deviceID: owner.deviceID, operationID: UUID(), at: afterRecord),
            at: afterRecord)
        _ = try await owner.engine.sync(at: now)
        let member = try await joined(.editor)
        let group = try #require(try await member.book().trash.first)
        let person = try #require(await cloud.people.first?.key)
        try await owner.service.remove(participantID: person, spaceID: records.space, at: now)
        await #expect(throws: NativeSyncError.accessEnded) { try await member.engine.sync(at: now) }
        let restore = try NativeRecordActions.restore(
            .init(spaceID: records.space, id: group.group.id), book: try await member.book(),
            deviceID: member.deviceID, operationID: UUID(), at: afterRecord)
        await #expect(throws: NativeSpaceAccessError.accessEnded) { try await member.commit(restore, at: afterRecord) }
        #expect(try await member.book().events.first { $0.id == record.id }?.metadata.state.isActive == false)
        owner.remove(); member.remove()
    }
}
