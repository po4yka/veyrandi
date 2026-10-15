public import Foundation
public import VeyrandiCore

public enum NativeDataDeliveryOutputKind: String, Hashable, Sendable { case json, protectedBackup, recordCSV }
public struct NativeDataDeliveryOutput: Hashable, Sendable {
    public let kind: NativeDataDeliveryOutputKind
    public let bytes: Data
    public init(kind: NativeDataDeliveryOutputKind, bytes: Data) throws {
        guard !bytes.isEmpty, bytes.count <= 90 * 1024 * 1024 else { throw NativeBackupProtectionError.tooLarge }
        self.kind = kind; self.bytes = bytes
    }
}
public struct NativeDataDeliveryHistoryIdentity: Hashable, Sendable {
    public let artifactID: UUID
    public let registry: NativeLocalRegistryBasis
    public let archiveID: UUID
    public let capturedAt: Date
    public let revision: Revision
    public init(
        artifactID: UUID, registry: NativeLocalRegistryBasis, archiveID: UUID, capturedAt: Date, revision: Revision
    ) throws {
        guard capturedAt.timeIntervalSinceReferenceDate.isFinite else {
            throw DomainValidationError.invalidValue("delivery capture time")
        }
        self.artifactID = artifactID; self.registry = registry; self.archiveID = archiveID
        self.capturedAt = capturedAt; self.revision = revision
    }
}
public struct NativeDataDeliveryHistoryState: Hashable, Sendable {
    public let state: NativeDataDeliveryState
    public let attemptID: UUID?
    public let unknownAttemptID: UUID?
    public init(state: NativeDataDeliveryState, attemptID: UUID?, unknownAttemptID: UUID?) throws {
        guard (state == .delivering) == (attemptID != nil),
            unknownAttemptID == nil || state == .unknown || state == .ready,
            state != .unknown || unknownAttemptID != nil
        else { throw DomainValidationError.invalidState("delivery evidence") }
        self.state = state; self.attemptID = attemptID; self.unknownAttemptID = unknownAttemptID
    }
}
/// Read-only original facts and output. It contains no recovery code, device key or resumable grant.
public struct NativeDataDeliveryHistory: Hashable, Sendable {
    public let identity: NativeDataDeliveryHistoryIdentity
    public let facts: [FinancialEngineRead]
    public let output: NativeDataDeliveryOutput
    public let lifecycle: NativeDataDeliveryHistoryState
    public init(
        identity: NativeDataDeliveryHistoryIdentity, facts: [FinancialEngineRead],
        output: NativeDataDeliveryOutput, lifecycle: NativeDataDeliveryHistoryState
    ) throws {
        guard !facts.isEmpty, Set(facts.map { $0.basis.spaceID }).count == facts.count,
            Set(facts.map { $0.basis.storeID }).count == facts.count,
            facts.allSatisfy({ $0.basis.principal == identity.registry.principal })
        else { throw DomainValidationError.scopeMismatch }
        self.identity = identity; self.facts = facts; self.output = output; self.lifecycle = lifecycle
    }
}
extension NativeDataDeliveryHistory: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<read-only prepared file evidence>" }
    public var customMirror: Mirror { Mirror(self, children: ["file": "<redacted>"]) }
}
public protocol NativeDataDeliveryHistoryReading: Sendable {
    func history(spaceIDs: [SpaceID], registry: NativeLocalRegistryRead) async throws -> [NativeDataDeliveryHistory]
}
