import CryptoKit
public import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

@Model final class StoredNativeDeferredDelivery {
    @Attribute(.unique) var artifactKey: String
    var contextBytes: Data
    var sealedBytes: Data?
    var payloadDigest: Data
    var keyCleanupPending: Bool
    var retirementOperationID: UUID?
    var completed: Bool
    init(artifactID: UUID, context: Data, sealed: Data?, digest: Data, completed: Bool) {
        artifactKey = artifactID.uuidString
        contextBytes = context
        sealedBytes = sealed
        payloadDigest = digest
        keyCleanupPending = false
        retirementOperationID = nil
        self.completed = completed
    }
}

public actor SwiftDataDeferredDeliveryStore: NativeDeferredDataDeliveryStore, NativeDeferredDeliveryRetiring {
    let root: URL
    let owner: LocalIdentity
    let protection: any NativeDataOperationalProtection
    let allowsSave: Bool
    let observer: (@Sendable (LedgerCommitStage) throws -> Void)?
    public init(
        rootURL: URL, owner: LocalIdentity, protection: any NativeDataOperationalProtection,
        storageAllowsSave: Bool = true, commitObserver: (@Sendable (LedgerCommitStage) throws -> Void)? = nil
    ) {
        root = rootURL.standardizedFileURL.resolvingSymlinksInPath(); self.owner = owner
        self.protection = protection; allowsSave = storageAllowsSave; observer = commitObserver
    }
    public func read(artifactID: UUID) async throws -> NativeDeferredDataDelivery? {
        let stored = try locked { current in
            let context = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            guard
                let row = try NativeDeferredDeliveryDisk.rows(context).first(where: {
                    $0.artifactKey == artifactID.uuidString
                })
            else { return nil as NativeDeliveryProtectedRow? }
            let value = try NativeDeferredDeliveryDisk.value(row)
            try NativeDeferredDeliveryDisk.requireIdentity(value.context.registry, current: current)
            guard value.sealed != nil else { return nil }
            let deletions = try NativeLocalRegistryDisk.contents(root: root).deletions
            guard !deletions.contains(where: { $0.retires(value.context) }) else {
                throw DomainValidationError.scopeMismatch
            }
            return value
        }
        guard let stored, let sealed = stored.sealed else { return nil }
        let plaintext = try await protection.open(sealed, context: stored.context)
        let wire = try JSONDecoder().decode(NativeDeferredDeliveryWire.self, from: plaintext)
        let value = try wire.value()
        let decodedContext = try value.context
        guard try NativeDeferredDeliveryDisk.encode(wire) == plaintext, decodedContext == stored.context else {
            throw LedgerPersistenceError.invalidArchive
        }
        return try locked { current in
            try NativeDeferredDeliveryDisk.requireSources(value, current: current, root: root, owner: owner)
            let context = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            guard
                let row = try NativeDeferredDeliveryDisk.rows(context).first(where: {
                    $0.artifactKey == artifactID.uuidString
                }),
                try NativeDeferredDeliveryDisk.value(row) == stored,
                row.payloadDigest == Data(SHA256.hash(data: plaintext)),
                row.completed == (value.state == .completed)
            else { throw DomainValidationError.conflict }
            return value
        }
    }
    public func pending() async throws -> [NativeDeferredDataDelivery] {
        let identities = try locked { current in
            let books = Set(current.books.map(\.spaceID))
            let deletions = try NativeLocalRegistryDisk.contents(root: root).deletions
            return try NativeDeferredDeliveryDisk.rows(
                NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            )
            .compactMap { row -> UUID? in
                let value = try NativeDeferredDeliveryDisk.value(row)
                try NativeDeferredDeliveryDisk.requireIdentity(value.context.registry, current: current)
                guard value.sealed != nil, !row.completed, books.isSuperset(of: value.context.sourceSpaceIDs),
                    !deletions.contains(where: { $0.retires(value.context) })
                else { return nil }
                return value.context.artifactID
            }
        }
        var values: [NativeDeferredDataDelivery] = []
        for identity in identities {
            if let value = try await read(artifactID: identity), value.state != .completed { values.append(value) }
        }
        return values.sorted { $0.prepared.id.uuidString < $1.prepared.id.uuidString }
    }
    public func discard(artifactID: UUID) async throws {
        let discarded = try locked { current in
            let disk = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            guard
                let row = try NativeDeferredDeliveryDisk.rows(disk).first(where: {
                    $0.artifactKey == artifactID.uuidString
                }), !row.completed
            else { throw DomainValidationError.conflict }
            let value = try NativeDeferredDeliveryDisk.value(row)
            try NativeDeferredDeliveryDisk.requireIdentity(value.context.registry, current: current)
            row.sealedBytes = nil
            do { try disk.save() } catch { disk.rollback(); throw error }
            return value.context
        }
        try await protection.removeKey(context: discarded)
    }
    public func pendingKeyCleanup() async throws -> [UUID] {
        try locked { current in
            let contents = try NativeLocalRegistryDisk.contents(root: root)
            let context = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            var operations: Set<UUID> = []
            for row in try NativeDeferredDeliveryDisk.rows(context) {
                let value = try NativeDeferredDeliveryDisk.value(row)
                try NativeDeferredDeliveryDisk.requireIdentity(value.context.registry, current: current)
                if row.keyCleanupPending, let original = row.retirementOperationID { operations.insert(original) }
                if value.sealed != nil || row.keyCleanupPending || row.retirementOperationID == nil {
                    for deletion in contents.deletions where deletion.retires(value.context) {
                        operations.insert(deletion.receipt.operationID)
                    }
                }
            }
            return operations.sorted { $0.uuidString < $1.uuidString }
        }
    }
    public func retire(
        operationID: UUID, expected: NativeLocalRegistryBasis
    ) async throws -> NativeDataDeliveryKeyCleanup {
        let pending = try prepareRetirement(operationID: operationID, expected: expected)
        var failed = false
        for pendingKey in pending {
            let context = pendingKey.context
            do {
                try await protection.removeKey(context: context)
                try locked { current in
                    guard current.basis.storeID == expected.storeID, current.basis.principal == expected.principal
                    else { throw DomainValidationError.conflict }
                    let disk = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
                    guard
                        let row = try NativeDeferredDeliveryDisk.rows(disk).first(where: {
                            $0.artifactKey == context.artifactID.uuidString
                        }),
                        row.sealedBytes == nil, row.retirementOperationID == pendingKey.operationID
                    else { throw DomainValidationError.conflict }
                    row.keyCleanupPending = false
                    do { try disk.save() } catch { disk.rollback(); throw error }
                }
            } catch { failed = true }
        }
        return failed ? .deferred : .complete
    }
    private func prepareRetirement(
        operationID: UUID, expected: NativeLocalRegistryBasis
    ) throws -> [NativeDeferredKeyRetirement] {
        try locked { current in
            let contents = try NativeLocalRegistryDisk.contents(root: root)
            guard current.basis == expected,
                let deletion = contents.deletions.first(where: { $0.receipt.operationID == operationID }),
                !current.books.contains(where: { $0.storeID == deletion.receipt.deletedStoreID })
            else { throw DomainValidationError.conflict }
            let context = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            var pending: [NativeDeferredKeyRetirement] = []
            for row in try NativeDeferredDeliveryDisk.rows(context) {
                let value = try NativeDeferredDeliveryDisk.value(row)
                try NativeDeferredDeliveryDisk.requireIdentity(value.context.registry, current: current)
                let originalOrReserved = value.sealed != nil || row.retirementOperationID == nil
                if originalOrReserved, deletion.retires(value.context) {
                    row.sealedBytes = nil; row.retirementOperationID = operationID; row.keyCleanupPending = true
                }
                guard row.keyCleanupPending, deletion.retires(value.context),
                    let original = row.retirementOperationID
                else { continue }
                pending.append(.init(context: value.context, operationID: original))
            }
            do { try Task.checkCancellation(); try context.save() } catch { context.rollback(); throw error }
            return pending
        }
    }
    func locked<Value: Sendable>(_ body: (NativeLocalRegistryRead) throws -> Value) throws -> Value {
        let registryURL = root.appending(path: "local-registry.sqlite")
        let registry = try LedgerStoreGate.withOrderedStores([registryURL]) {
            try NativeDeferredDeliveryDisk.registry(root: root)
        }
        let urls =
            registry.books.map { $0.ledgerURL(in: root) } + [registryURL, root.appending(path: "delivery-jobs.sqlite")]
        return try LedgerStoreGate.withOrderedStores(urls) {
            let current = try NativeDeferredDeliveryDisk.registry(root: root)
            guard current == registry, current.basis.principal == owner.id else { throw DomainValidationError.conflict }
            return try body(current)
        }
    }
}

struct NativeDeferredKeyRetirement: Sendable {
    let context: NativeDataOperationalContext
    let operationID: UUID
}
