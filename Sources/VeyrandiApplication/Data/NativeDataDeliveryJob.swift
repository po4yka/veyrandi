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

/// One local artifact's reviewed delivery lifecycle. Platform acknowledgement is supplied separately.
public actor NativeDataDeliveryJob {
    private let prepared: NativePreparedDataDelivery
    private var state: NativeDataDeliveryState = .awaitingReview
    private var attemptID: UUID?
    public init(prepared: NativePreparedDataDelivery) { self.prepared = prepared }
    public func snapshot() -> NativeDataDeliverySnapshot {
        .init(prepared: prepared, state: state, attemptID: attemptID)
    }
    public func approveReadableDisclosure(operationID: UUID) throws {
        try requireReview(operationID)
        guard case .json = prepared.payload else { throw DomainValidationError.scopeMismatch }
        state = .ready
    }
    public func confirmRecoveryCode(_ code: NativeBackupRecoveryCode, operationID: UUID) throws {
        try requireReview(operationID)
        guard case .protectedBackup(let backup) = prepared.payload else { throw DomainValidationError.scopeMismatch }
        guard code == backup.recoveryCode else { throw NativeBackupProtectionError.invalidRecoveryCode }
        state = .ready
    }
    public func begin(operationID: UUID) throws -> NativeDataDeliveryAttempt {
        try requireOperation(operationID)
        guard state == .ready else { throw DomainValidationError.invalidState("unreviewed local artifact") }
        let identity = UUID()
        attemptID = identity; state = .delivering
        return .init(id: identity, artifactID: prepared.id, bytes: prepared.payload.bytes)
    }
    public func record(_ outcome: NativeDataDeliveryOutcome, operationID: UUID, attemptID: UUID) throws {
        try requireOperation(operationID)
        guard state == .delivering else {
            throw DomainValidationError.invalidState("delivery callback no longer pending")
        }
        guard self.attemptID == attemptID else { throw DomainValidationError.conflict }
        switch outcome {
        case .complete: state = .completed
        case .failed: state = .failed
        case .unknown: state = .unknown
        case .cancelled: state = .cancelled
        }
        self.attemptID = nil
    }
    public func retry(operationID: UUID) throws {
        try requireOperation(operationID)
        guard state == .failed || state == .unknown || state == .cancelled else {
            throw DomainValidationError.invalidState("delivery retry unavailable")
        }
        state = .ready
    }
    private func requireOperation(_ operationID: UUID) throws {
        guard operationID == prepared.id else { throw DomainValidationError.conflict }
    }
    private func requireReview(_ operationID: UUID) throws {
        try requireOperation(operationID)
        guard state == .awaitingReview || state == .ready else {
            throw DomainValidationError.invalidState("review no longer pending")
        }
    }

}

extension NativeDataDeliveryAttempt: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<local delivery attempt>" }
    public var customMirror: Mirror { Mirror(self, children: ["artifact": "<redacted>"]) }
}
