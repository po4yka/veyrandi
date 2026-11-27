import CryptoKit
import Foundation
import SwiftData
public import VeyrandiApplication
public import VeyrandiCore

extension SwiftDataDeferredDeliveryStore {
    public func save(
        _ value: NativeDeferredDataDelivery, expectedRevision: Revision?
    ) async throws -> NativeDeferredDataDelivery {
        let prior = try await read(artifactID: value.prepared.id)
        if let expectedRevision {
            guard let prior, prior.revision == expectedRevision, value.revision == expectedRevision,
                prior.prepared == value.prepared, prior.registry == value.registry
            else { throw DomainValidationError.conflict }
        } else {
            guard prior == nil, value.revision == .initial else { throw DomainValidationError.conflict }
        }
        let saved = try NativeDeferredDataDelivery(
            prepared: value.prepared, registry: value.registry,
            revision: expectedRevision.map { try $0.advanced() } ?? .initial,
            state: value.state, attemptID: value.attemptID, unknownAttemptID: value.unknownAttemptID)
        let plaintext = try NativeDeferredDeliveryDisk.encode(NativeDeferredDeliveryWire(saved))
        let digest = Data(SHA256.hash(data: plaintext))
        if expectedRevision == nil { try reserveOriginal(saved, digest: digest) }
        let savedContext = try saved.context
        let sealed = try await protection.seal(plaintext, context: savedContext)
        return try locked { current in
            try NativeDeferredDeliveryDisk.requireSources(saved, current: current, root: root, owner: owner)
            let context = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            let row = try NativeDeferredDeliveryDisk.rows(context).first {
                $0.artifactKey == value.prepared.id.uuidString
            }
            if let row {
                let stored = try NativeDeferredDeliveryDisk.value(row)
                guard row.retirementOperationID == nil,
                    (stored.sealed != nil && stored.context.revision == expectedRevision)
                        || (expectedRevision == nil && stored.sealed == nil && stored.context == savedContext
                            && row.payloadDigest == digest)
                else {
                    throw DomainValidationError.conflict
                }
                row.contextBytes = try NativeDeferredDeliveryDisk.encode(NativeDeliveryContextWire(saved.context))
                row.sealedBytes = sealed; row.payloadDigest = digest; row.completed = saved.state == .completed
            } else {
                guard expectedRevision == nil else { throw DomainValidationError.conflict }
                context.insert(
                    StoredNativeDeferredDelivery(
                        artifactID: saved.prepared.id,
                        context: try NativeDeferredDeliveryDisk.encode(NativeDeliveryContextWire(saved.context)),
                        sealed: sealed, digest: digest, completed: saved.state == .completed))
            }
            do { try Task.checkCancellation(); try observer?(.beforeSave); try context.save() } catch {
                context.rollback(); throw error
            }
            try observer?(.afterSaveBeforeAcknowledgement)
            return saved
        }
    }
    private func reserveOriginal(_ value: NativeDeferredDataDelivery, digest: Data) throws {
        try locked { current in
            try NativeDeferredDeliveryDisk.requireSources(value, current: current, root: root, owner: owner)
            let disk = try NativeDeferredDeliveryDisk.context(root: root, allowsSave: allowsSave)
            if let existing = try NativeDeferredDeliveryDisk.rows(disk).first(where: {
                $0.artifactKey == value.prepared.id.uuidString
            }) {
                let context = try value.context
                guard existing.retirementOperationID == nil, existing.sealedBytes == nil,
                    existing.payloadDigest == digest, try NativeDeferredDeliveryDisk.value(existing).context == context
                else {
                    throw DomainValidationError.conflict
                }
                return
            }
            disk.insert(
                StoredNativeDeferredDelivery(
                    artifactID: value.prepared.id,
                    context: try NativeDeferredDeliveryDisk.encode(NativeDeliveryContextWire(value.context)),
                    sealed: nil, digest: digest, completed: false))
            do { try Task.checkCancellation(); try disk.save() } catch { disk.rollback(); throw error }
        }
    }
}
