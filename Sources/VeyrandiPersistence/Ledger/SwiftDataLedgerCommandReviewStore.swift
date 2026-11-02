public import Foundation
import SwiftData
import Synchronization
public import VeyrandiApplication
public import VeyrandiCore

@Model
final class StoredNativeLedgerReview {
    @Attribute(.unique) var operationID: UUID
    var spaceID: UUID
    var contents: Data
    init(operationID: UUID, spaceID: UUID, contents: Data) {
        self.operationID = operationID; self.spaceID = spaceID; self.contents = contents
    }
}

public actor SwiftDataLedgerCommandReviewStore: NativeLedgerCommandReviewStore {
    private let spaceID: SpaceID
    private let container: ModelContainer
    private let gate: LedgerStoreGate
    nonisolated let storeURL: URL
    nonisolated var cancellationURL: URL {
        storeURL.deletingLastPathComponent().appending(path: NativeLocalBookStore.discardedIntents.rawValue)
    }

    public init(storeURL: URL, spaceID: SpaceID, storageAllowsSave: Bool = true) throws {
        self.spaceID = spaceID
        self.storeURL = storeURL.standardizedFileURL.resolvingSymlinksInPath()
        let gate = LedgerStoreGate.forStore(storeURL); self.gate = gate
        let schema = Schema([StoredNativeLedgerReview.self])
        let configuration = ModelConfiguration(
            "NativeLedgerCommandReviews", schema: schema, url: storeURL,
            allowsSave: storageAllowsSave, cloudKitDatabase: .none)
        container = try gate.criticalSection.withLock { _ in
            try gate.requireActive(spaceID: spaceID)
            return try ModelContainer(for: schema, configurations: [configuration])
        }
    }

    public func read(spaceID: SpaceID) async throws -> [NativeReviewedLedgerCommand] {
        try gate.criticalSection.withLock { _ in
            try require(spaceID)
            let context = makeContext(), scope = spaceID.rawValue
            let rows = try context.fetch(
                FetchDescriptor<StoredNativeLedgerReview>(predicate: #Predicate { $0.spaceID == scope }))
            guard rows.count <= 64 else { throw DomainValidationError.outOfRange("retained reviews") }
            return try rows.map(decode).sorted { $0.operationID.uuidString < $1.operationID.uuidString }
        }
    }

    public func lookup(operationID: UUID, spaceID: SpaceID) async throws -> NativeReviewedLedgerCommand? {
        try gate.criticalSection.withLock { _ in
            try require(spaceID)
            return try row(operationID, context: makeContext()).map(decode)
        }
    }

    public func retain(_ review: NativeReviewedLedgerCommand) async throws {
        try LedgerStoreGate.withOrderedStores([storeURL, cancellationURL]) {
            try require(review.basis.spaceID)
            guard
                try NativeCancelledCommandDisk(url: cancellationURL).lookup(
                    review.operationID, spaceID: review.basis.spaceID) == nil
            else { throw DomainValidationError.conflict }
            try Task.checkCancellation()
            let wire = NativeLedgerReviewWire(review)
            guard try wire.value() == review else { throw LedgerPersistenceError.invalidArchive }
            let contents = try JSONEncoder().encode(wire)
            guard contents.count <= 16 * 1024 * 1024 else { throw DomainValidationError.outOfRange("review contents") }
            let context = makeContext()
            if let prior = try row(review.operationID, context: context) {
                guard try decode(prior) == review else { throw DomainValidationError.conflict }
                return
            }
            guard try context.fetchCount(FetchDescriptor<StoredNativeLedgerReview>()) < 64 else {
                throw DomainValidationError.outOfRange("retained reviews")
            }
            context.insert(
                StoredNativeLedgerReview(
                    operationID: review.operationID, spaceID: spaceID.rawValue, contents: contents))
            try save(context)
        }
    }

    public func acknowledge(_ review: NativeReviewedLedgerCommand, accepted: FinancialEngineRead) async throws {
        try gate.criticalSection.withLock { _ in
            try require(review.basis.spaceID)
            guard review.hasAcceptedReceipt(in: accepted) else { throw DomainValidationError.conflict }
            let context = makeContext()
            guard let stored = try row(review.operationID, context: context) else { return }
            guard try decode(stored) == review else { throw DomainValidationError.conflict }
            context.delete(stored)
            try save(context)
        }
    }

    private nonisolated func require(_ spaceID: SpaceID) throws {
        guard spaceID == self.spaceID else { throw DomainValidationError.scopeMismatch }
        try gate.requireActive(spaceID: spaceID)
    }

    nonisolated func lookupLocked(operationID: UUID, spaceID: SpaceID) throws -> NativeReviewedLedgerCommand? {
        try require(spaceID)
        return try row(operationID, context: makeContext()).map(decode)
    }

    nonisolated func removeLocked(_ review: NativeReviewedLedgerCommand) throws {
        try require(review.basis.spaceID)
        let context = makeContext()
        guard let stored = try row(review.operationID, context: context) else { return }
        guard try decode(stored) == review else { throw DomainValidationError.conflict }
        context.delete(stored); try save(context)
    }

    private nonisolated func decode(_ row: StoredNativeLedgerReview) throws -> NativeReviewedLedgerCommand {
        guard row.contents.count <= 16 * 1024 * 1024 else { throw LedgerPersistenceError.invalidArchive }
        let value = try JSONDecoder().decode(NativeLedgerReviewWire.self, from: row.contents).value()
        guard value.operationID == row.operationID, value.basis.spaceID.rawValue == row.spaceID,
            value.basis.spaceID == spaceID
        else { throw LedgerPersistenceError.invalidArchive }
        return value
    }

    private nonisolated func row(_ id: UUID, context: ModelContext) throws -> StoredNativeLedgerReview? {
        let rows = try context.fetch(
            FetchDescriptor<StoredNativeLedgerReview>(predicate: #Predicate { $0.operationID == id }))
        guard rows.count <= 1 else { throw LedgerPersistenceError.invalidArchive }
        guard let row = rows.first else { return nil }
        try require(.init(row.spaceID))
        return row
    }

    private nonisolated func makeContext() -> ModelContext {
        let context = ModelContext(container); context.autosaveEnabled = false
        return context
    }

    private nonisolated func save(_ context: ModelContext) throws {
        do { try context.save() } catch { context.rollback(); throw error }
    }
}
