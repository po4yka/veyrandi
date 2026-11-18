public import Foundation
import VeyrandiCore

public enum NativeDataDeliveryState: String, Hashable, Sendable {
    case awaitingReview, ready, delivering, completed, failed, unknown, cancelled
}
public enum NativeDataDeliveryOutcome: String, Hashable, Sendable { case complete, failed, unknown, cancelled }
public struct NativeDataDeliveryAttempt: Hashable, Sendable {
    public let id: UUID
    public let artifactID: UUID
    public let bytes: Data
}

public struct NativeDataDeliverySnapshot: Hashable, Sendable {
    public let prepared: NativePreparedDataDelivery
    public let state: NativeDataDeliveryState
    public let attemptID: UUID?
}

/// Explicit retained local delivery; loading it never starts platform presentation or background execution.
public actor NativeDataDeliveryJob {
    let store: any NativeDeferredDataDeliveryStore
    var value: NativeDeferredDataDelivery
    private init(store: any NativeDeferredDataDeliveryStore, value: NativeDeferredDataDelivery) {
        self.store = store; self.value = value
    }
    public static func retain(
        prepared: NativePreparedDataDelivery, registry: NativeLocalRegistryBasis,
        store: any NativeDeferredDataDeliveryStore
    ) async throws -> NativeDataDeliveryJob {
        let value = try await store.save(.init(prepared: prepared, registry: registry), expectedRevision: nil)
        return .init(store: store, value: value)
    }
    public static func resume(
        artifactID: UUID, store: any NativeDeferredDataDeliveryStore
    ) async throws -> NativeDataDeliveryJob {
        guard let original = try await store.read(artifactID: artifactID) else { throw DomainValidationError.conflict }
        var recovered = original
        if original.state == .delivering {
            recovered = try await store.save(
                .init(
                    prepared: original.prepared, registry: original.registry,
                    revision: original.revision, state: .unknown, unknownAttemptID: original.attemptID),
                expectedRevision: original.revision)
        }
        return .init(store: store, value: recovered)
    }
    public func snapshot() async throws -> NativeDataDeliverySnapshot {
        let read = try await original(value.prepared.id)
        value = read
        return .init(prepared: read.prepared, state: read.state, attemptID: read.attemptID)
    }
    public func approveReadableDisclosure(operationID: UUID) async throws {
        let current = try await original(operationID)
        guard current.state == .awaitingReview || current.state == .ready,
            current.prepared.payload.requiresReadableReview
        else {
            throw DomainValidationError.invalidState("readable delivery review unavailable")
        }
        try await change(current, state: .ready)
    }
    public func confirmRecoveryCode(_ code: NativeBackupRecoveryCode, operationID: UUID) async throws {
        let current = try await original(operationID)
        guard current.state == .awaitingReview || current.state == .ready,
            case .protectedBackup(let backup) = current.prepared.payload
        else { throw DomainValidationError.scopeMismatch }
        guard backup.recoveryCode == code else { throw NativeBackupProtectionError.invalidRecoveryCode }
        try await change(current, state: .ready)
    }
    public func begin(operationID: UUID) async throws -> NativeDataDeliveryAttempt {
        let current = try await original(operationID)
        guard current.state == .ready else { throw DomainValidationError.invalidState("unreviewed local artifact") }
        let identity = UUID()
        try await change(current, state: .delivering, attemptID: identity)
        return .init(id: identity, artifactID: operationID, bytes: current.prepared.payload.bytes)
    }
    public func record(_ outcome: NativeDataDeliveryOutcome, operationID: UUID, attemptID: UUID) async throws {
        let current = try await original(operationID)
        if current.state == .unknown, current.unknownAttemptID == attemptID, outcome != .complete {
            // The attempt that a resume marked unknown can still report: the exporter was open when the resume
            // came. A failure or a cancel of that attempt is then known; "unknown" changes nothing.
            if outcome != .unknown { try await change(current, state: outcome == .failed ? .failed : .cancelled) }
            return
        }
        if current.state == .unknown || current.state == .ready {
            guard outcome == .complete, current.unknownAttemptID == attemptID else {
                throw DomainValidationError.conflict
            }
            try await change(current, state: .completed)
            return
        }
        guard current.state == .delivering, current.attemptID == attemptID else { throw DomainValidationError.conflict }
        let state: NativeDataDeliveryState
        switch outcome {
        case .complete: state = .completed
        case .failed: state = .failed
        case .unknown: state = .unknown
        case .cancelled: state = .cancelled
        }
        try await change(current, state: state, unknownAttemptID: outcome == .unknown ? attemptID : nil)
    }
    public func retry(operationID: UUID) async throws {
        let current = try await original(operationID)
        guard current.state == .failed || current.state == .unknown || current.state == .cancelled else {
            throw DomainValidationError.invalidState("delivery retry unavailable")
        }
        try await change(current, state: .ready, unknownAttemptID: current.unknownAttemptID)
    }
    public func unknownAttempt() async throws -> NativeDataDeliveryAttempt? {
        let current = try await original(value.prepared.id)
        guard let identity = current.unknownAttemptID, current.state == .unknown || current.state == .ready else {
            return nil
        }
        return .init(id: identity, artifactID: current.prepared.id, bytes: current.prepared.payload.bytes)
    }
    private func original(_ operationID: UUID) async throws -> NativeDeferredDataDelivery {
        guard operationID == value.prepared.id, let current = try await store.read(artifactID: operationID),
            current.prepared == value.prepared, current.registry == value.registry
        else { throw DomainValidationError.conflict }
        return current
    }
    private func change(
        _ current: NativeDeferredDataDelivery, state: NativeDataDeliveryState,
        attemptID: UUID? = nil, unknownAttemptID: UUID? = nil
    ) async throws {
        value = try await store.save(
            .init(
                prepared: current.prepared, registry: current.registry,
                revision: current.revision, state: state, attemptID: attemptID, unknownAttemptID: unknownAttemptID),
            expectedRevision: current.revision)
    }
}

extension NativeDataDeliveryAttempt: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<local delivery attempt>" }
    public var customMirror: Mirror { Mirror(self, children: ["artifact": "<redacted>"]) }
}
