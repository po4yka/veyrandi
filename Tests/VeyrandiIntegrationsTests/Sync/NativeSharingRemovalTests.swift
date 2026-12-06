import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@testable import VeyrandiIntegrations

struct NativeSharingRemovalTests {
    private let records: NativeSyncRecords
    private let zone = NativeSyncTestCloud()
    private let cloud: NativeSharingTestCloud
    private let owner: SharingDevice
    private static let person = "person@example.com"

    init() throws {
        records = try NativeSyncRecords()
        cloud = NativeSharingTestCloud(zone: zone)
        owner = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
    }

    private func at(_ seconds: Double) -> Date { records.start.addingTimeInterval(seconds) }

    private func invitation(at seconds: Double) async throws -> NativeSharingInvitationLink {
        let link = try await owner.service.invite(
            try .init(Self.person), role: .editor, bookName: "Synthetic book", spaceID: records.space,
            at: at(seconds))
        await cloud.signIn(contact: Self.person)
        return link
    }

    @Test("Removal in a shared book")
    func removalInASharedBook() async throws {
        let kit = try await owner.engine.enable()
        try await owner.commit(records.setup, at: at(0))
        _ = try await owner.engine.sync(at: at(0))
        let removed = try SharingDevice(space: records.space, cloud: cloud, contact: nil)
        let member = try SharingDevice(space: records.space, cloud: cloud, contact: Self.person)
        defer { owner.remove(); removed.remove(); member.remove() }
        try await removed.engine.join(kit)
        _ = try await removed.engine.sync(at: at(10))
        try await member.service.join(try await invitation(at: 20), at: at(20))
        _ = try await member.engine.sync(at: at(30))
        _ = try await owner.engine.sync(at: at(40))
        _ = try await owner.engine.startRemoval(at: at(50), joining: [])
        let removedID = try #require(await removed.keys.grantKey(spaceID: records.space)).syncID.recordID
        _ = try await owner.engine.makeRemoval(removing: [removedID], grants: false)
        _ = try await owner.engine.completeRemoval()

        let shared = try await owner.service.overview(spaceID: records.space, at: at(60))
        #expect(shared.members.isEmpty && shared.invitations.isEmpty)
        #expect(try await cloud.directory(spaceID: records.space, sharedZone: nil) == nil)

        try await member.commit([.event(try records.expense("10"))], at: at(70))
        let local = try await member.book().journal.count
        await #expect(throws: NativeSyncError.accessEnded) { _ = try await member.engine.sync(at: at(80)) }
        #expect(try member.access.read(spaceID: records.space)?.standing == .removed)
        #expect(try await member.book().journal.count == local)
        #expect(try await member.engine.status().waitingCommands == 1)
        await #expect(throws: NativeSpaceAccessError.accessEnded) {
            try await member.commit([.event(try records.expense("5"))], at: at(90))
        }

        try await member.service.join(try await invitation(at: 100), at: at(100))
        _ = try await member.engine.sync(at: at(110))
        _ = try await owner.engine.sync(at: at(120))
        #expect(try await owner.book().journal.count == local)
        #expect(try await member.engine.status().waitingCommands == 0)
        _ = try await member.engine.sync(at: at(130))
        #expect(try await member.book().events == owner.book().events)
    }
}
