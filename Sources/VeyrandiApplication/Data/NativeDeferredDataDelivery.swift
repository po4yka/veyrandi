public import Foundation
public import VeyrandiCore

/// Imported copies of this preparation are evidence only. Only the original local store may resume it.
public struct NativeDeferredDataDelivery: Hashable, Sendable {
    public let prepared: NativePreparedDataDelivery
    public let registry: NativeLocalRegistryBasis
    public let revision: Revision
    public let state: NativeDataDeliveryState
    public let attemptID: UUID?
    public let unknownAttemptID: UUID?
    public init(
        prepared: NativePreparedDataDelivery, registry: NativeLocalRegistryBasis,
        revision: Revision = .initial, state: NativeDataDeliveryState = .awaitingReview,
        attemptID: UUID? = nil, unknownAttemptID: UUID? = nil
    ) throws {
        guard prepared.archive.books.allSatisfy({ $0.source.basis.principal == registry.principal }),
            (state == .delivering) == (attemptID != nil),
            unknownAttemptID == nil || state == .unknown || state == .ready,
            state != .unknown || unknownAttemptID != nil
        else { throw DomainValidationError.scopeMismatch }
        self.prepared = prepared; self.registry = registry; self.revision = revision
        self.state = state; self.attemptID = attemptID; self.unknownAttemptID = unknownAttemptID
    }
    public var context: NativeDataOperationalContext {
        get throws {
            try .init(
                artifactID: prepared.id, registry: registry, revision: revision,
                sourceSpaceIDs: prepared.archive.books.map { $0.source.basis.spaceID })
        }
    }
}

extension NativeDeferredDataDelivery: CustomDebugStringConvertible, CustomReflectable {
    public var debugDescription: String { "<protected deferred local delivery>" }
    public var customMirror: Mirror { Mirror(self, children: ["artifact": "<redacted>"]) }
}

public protocol NativeDeferredDataDeliveryStore: Sendable {
    func read(artifactID: UUID) async throws -> NativeDeferredDataDelivery?
    func save(_ value: NativeDeferredDataDelivery, expectedRevision: Revision?) async throws
        -> NativeDeferredDataDelivery
    func pending() async throws -> [NativeDeferredDataDelivery]
}

public enum NativeDataDeliveryKeyCleanup: Hashable, Sendable { case complete, deferred }

public protocol NativeDeferredDeliveryRetiring: Sendable {
    func pendingKeyCleanup() async throws -> [UUID]
    func retire(operationID: UUID, expected: NativeLocalRegistryBasis) async throws -> NativeDataDeliveryKeyCleanup
}
