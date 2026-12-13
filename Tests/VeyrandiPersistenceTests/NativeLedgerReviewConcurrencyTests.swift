import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeLedgerReviewConcurrencyTests {
    @Test func differentPayloadsForOneOperationRemainImmutableAcrossStoreInstances() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let ledger = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("ledger.sqlite"),
            spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let source = try await ledger.read(spaceID: fixture.space)
        let command = try fixture.setup()
        let first = try NativeReviewedLedgerCommand(command: command, source: source, preparedAt: fixture.instant)
        let otherCommand = try LedgerCommand(
            identity: .init(operationID: command.identity.operationID, payloadDigest: "other explicit review"),
            operations: command.operations, authorDeviceID: fixture.device)
        let other = try NativeReviewedLedgerCommand(command: otherCommand, source: source, preparedAt: fixture.instant)
        let url = folder.appendingPathComponent("reviews.sqlite")
        let left = try SwiftDataLedgerCommandReviewStore(storeURL: url, spaceID: fixture.space)
        let right = try SwiftDataLedgerCommandReviewStore(storeURL: url, spaceID: fixture.space)
        let winners = await withTaskGroup(of: NativeReviewedLedgerCommand?.self) { tasks in
            tasks.addTask { await retain(first, store: left) }
            tasks.addTask { await retain(other, store: right) }
            var accepted: [NativeReviewedLedgerCommand] = []
            for await result in tasks { if let result { accepted.append(result) } }
            return accepted
        }
        #expect(winners.count == 1)
        #expect(try await left.read(spaceID: fixture.space) == winners)
        #expect(try await right.read(spaceID: fixture.space) == winners)
        #expect(try await ledger.read(spaceID: fixture.space) == source)
    }
}

private func retain(
    _ review: NativeReviewedLedgerCommand, store: SwiftDataLedgerCommandReviewStore
) async -> NativeReviewedLedgerCommand? {
    do { try await store.retain(review); return review } catch DomainValidationError.conflict { return nil } catch {
        Issue.record("Unexpected concurrent review storage failure"); return nil
    }
}
