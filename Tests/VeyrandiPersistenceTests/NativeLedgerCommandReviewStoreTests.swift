import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeLedgerCommandReviewStoreTests {
    @Test func firstSetupReviewRetainsTheOriginalEmptyStoreBasisAcrossReopen() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let ledgerURL = folder.appendingPathComponent("ledger.sqlite")
        let reviewURL = folder.appendingPathComponent("reviews.sqlite")
        let ledger = try SwiftDataLedgerRepository(
            storeURL: ledgerURL, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let source = try await ledger.read(spaceID: fixture.space)
        let review = try NativeReviewedLedgerCommand(
            command: fixture.setup(), source: source, preparedAt: fixture.instant)
        let store = try SwiftDataLedgerCommandReviewStore(storeURL: reviewURL, spaceID: fixture.space)
        try await store.retain(review)
        let reopened = try SwiftDataLedgerCommandReviewStore(storeURL: reviewURL, spaceID: fixture.space)
        #expect(try await reopened.read(spaceID: fixture.space) == [review])
        let reopenedLedger = try SwiftDataLedgerRepository(
            storeURL: ledgerURL, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let unchanged = try await reopenedLedger.read(spaceID: fixture.space)
        #expect(unchanged.basis == source.basis)
        #expect(unchanged.ledger.journal.isEmpty)
        #expect(try await reopened.lookup(operationID: review.operationID, spaceID: fixture.space) == review)
    }
}

extension NativeLedgerCommandReviewStoreTests {
    @Test func onlyExactAcceptedReceiptCanAcknowledgeAndFailedRetentionKeepsLedger() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let ledger = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("ledger.sqlite"),
            spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let source = try await ledger.read(spaceID: fixture.space)
        let review = try NativeReviewedLedgerCommand(
            command: fixture.setup(), source: source, preparedAt: fixture.instant)
        let url = folder.appendingPathComponent("reviews.sqlite")
        let store = try SwiftDataLedgerCommandReviewStore(storeURL: url, spaceID: fixture.space)
        try await store.retain(review)
        try await store.retain(review)
        #expect(try await store.read(spaceID: fixture.space) == [review])
        await #expect(throws: DomainValidationError.conflict) { try await store.acknowledge(review, accepted: source) }
        var altered = review.command.operations
        altered.append(
            .account(
                try Account(
                    metadata: .init(spaceID: fixture.space, createdAt: fixture.instant), name: "Other", type: .cash)))
        let changed = try LedgerCommand(
            identity: .init(operationID: review.operationID, payloadDigest: "changed"),
            operations: altered, authorDeviceID: fixture.device)
        let changedReview = try NativeReviewedLedgerCommand(
            command: changed, source: source, preparedAt: fixture.instant)
        await #expect(throws: DomainValidationError.conflict) { try await store.retain(changedReview) }
        await #expect(throws: DomainValidationError.scopeMismatch) { try await store.read(spaceID: .init()) }
        let denied = try SwiftDataLedgerCommandReviewStore(
            storeURL: url, spaceID: fixture.space, storageAllowsSave: false)
        let another = try NativeReviewedLedgerCommand(
            command: fixture.setup(), source: source, preparedAt: fixture.instant)
        await #expect(throws: (any Error).self) { try await denied.retain(another) }
        #expect(try await ledger.read(spaceID: fixture.space) == source)
        #expect(try await store.read(spaceID: fixture.space) == [review])
        let accepted = try await ledger.commit(
            review.command, expectedBasis: review.basis, at: fixture.instant)
        #expect(review.hasAcceptedReceipt(in: accepted.read))
        try await store.acknowledge(review, accepted: accepted.read)
        #expect(try await store.read(spaceID: fixture.space).isEmpty)
        try await store.acknowledge(review, accepted: accepted.read)
    }
}
