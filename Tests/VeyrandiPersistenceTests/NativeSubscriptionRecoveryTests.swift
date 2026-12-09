import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeSubscriptionRecoveryTests {
    @Test(arguments: [LedgerCommitStage.beforeSave, .afterSaveBeforeAcknowledgement])
    func failedDeliveryKeepsTheExactCommandAndReceipt(stage: LedgerCommitStage) async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("subscription-recovery.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: repository.read(spaceID: fixture.space).basis, at: fixture.instant)
        let before = try await repository.read(spaceID: fixture.space)
        let prepared = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: NativeSubscriptionOwnerTests().annual(fixture), original: nil, operationID: UUID(),
                cutoff: fixture.day, timeZoneIdentifier: "UTC"), read: before, deviceID: fixture.device,
            at: fixture.instant)
        let failing = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { current in if current == stage { throw LedgerPersistenceError.invalidArchive } },
            clock: Date.init)
        await #expect(throws: LedgerPersistenceError.invalidArchive) {
            try await failing.commit(prepared.command, expectedBasis: prepared.expectedBasis, at: fixture.instant)
        }
        let actual = try await repository.read(spaceID: fixture.space)
        if stage == .beforeSave {
            #expect(actual == before)
        } else {
            #expect(actual.ledger.planning.subscriptions.count == 1)
            #expect(actual.ledger.journal.last?.command == prepared.command)
        }
        let retry = try await repository.commit(
            prepared.command, expectedBasis: prepared.expectedBasis, at: fixture.instant)
        #expect(retry.application.replayed == (stage == .afterSaveBeforeAcknowledgement))
        #expect(retry.read.ledger.planning.subscriptions.count == 1)
        #expect(retry.read.ledger.events.isEmpty)
        let readonly = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            storageAllowsSave: false, clock: Date.init)
        let original = try #require(retry.read.ledger.planning.subscriptions.first)
        let proposed = try NativeSubscriptionEditing.lifecycle(original, action: .archive, at: fixture.instant)
        let archive = try NativeSubscriptionPreparation.prepare(
            .init(
                proposed: proposed, original: original, operationID: UUID(), cutoff: fixture.day,
                timeZoneIdentifier: "UTC"), read: retry.read,
            deviceID: fixture.device, at: fixture.instant)
        await #expect(throws: (any Error).self) {
            try await readonly.commit(archive.command, expectedBasis: archive.expectedBasis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == retry.read)
        _ = try await repository.commit(
            fixture.command("competing write", [.event(fixture.transfer())]),
            expectedBasis: retry.read.basis, at: fixture.instant)
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(archive.command, expectedBasis: archive.expectedBasis, at: fixture.instant)
        }
    }
}
