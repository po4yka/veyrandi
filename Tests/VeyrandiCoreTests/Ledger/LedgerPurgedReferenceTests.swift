import Foundation
import Testing
import VeyrandiCore

@Suite("Purged event references")
struct LedgerPurgedReferenceTests {
    @Test("A held restore of an absent trash group does not reference a purged event")
    func unresolvableRestore() throws {
        let space = SpaceID()
        let purged = EntityID<LedgerEvent>(UUID())
        let book = try LedgerBook(spaceID: space, execution: .init(purgedEventIDs: [purged]))
        let restore = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "held-restore", expectedRevisions: []),
            operations: [.restore(EntityID<TrashGroup>(UUID()))], authorDeviceID: UUID())
        #expect(!book.referencesPurgedEvent(restore))
    }

    @Test("An expected revision of a purged event references it")
    func expectedPurgedEvent() throws {
        let space = SpaceID()
        let purged = EntityID<LedgerEvent>(UUID())
        let book = try LedgerBook(spaceID: space, execution: .init(purgedEventIDs: [purged]))
        let target = LedgerEntityReference.event(.init(spaceID: space, id: purged))
        let restore = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "held-restore", expectedRevisions: [.init(target: target, revision: Revision(1))]),
            operations: [.restore(EntityID<TrashGroup>(UUID()))], authorDeviceID: UUID())
        #expect(book.referencesPurgedEvent(restore))
    }
}
