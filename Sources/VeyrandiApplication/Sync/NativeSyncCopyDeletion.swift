public import Foundation
public import VeyrandiCore

public enum NativeSyncCopyOutcome: String, Hashable, Sendable {
    case kept
    case waiting
    case denied
    case otherAccount
    case failed
    case unknown
    case confirmed
}

public enum NativeSyncCopyFailure: Error, Equatable, Sendable {
    case waiting, denied, failed, unknown

    var outcome: NativeSyncCopyOutcome {
        switch self {
        case .waiting: .waiting
        case .denied: .denied
        case .failed: .failed
        case .unknown: .unknown
        }
    }
}

public struct NativeSyncCopyDeletion: Hashable, Sendable {
    public let operationID: UUID
    public let spaceID: SpaceID
    public let spaceName: String
    public let target: NativeCloudCopyTarget?
    public var iCloud: NativeSyncCopyOutcome
    public var localSyncRemoved: Bool

    public init(
        operationID: UUID, spaceID: SpaceID, spaceName: String, target: NativeCloudCopyTarget?,
        iCloud: NativeSyncCopyOutcome,
        localSyncRemoved: Bool
    ) {
        self.operationID = operationID
        self.spaceID = spaceID
        self.spaceName = spaceName
        self.target = target
        self.iCloud = iCloud
        self.localSyncRemoved = localSyncRemoved
    }

    public var isSettled: Bool { localSyncRemoved && (iCloud == .kept || iCloud == .confirmed) }
}

public protocol NativeSyncCopyDeletionStore: Sendable {
    func all() async throws -> [NativeSyncCopyDeletion]
    func save(_ deletion: NativeSyncCopyDeletion) async throws
    func remove(operationID: UUID) async throws
}

public actor NativeSyncCopyDeletionService {
    public struct Services: Sendable {
        let transport: any NativeSyncTransport
        let keys: any NativeSyncKeyStore
        let state: any NativeSyncStateStore
        let store: any NativeSyncCopyDeletionStore
        let access: (any NativeSpaceAccessStore)?

        public init(
            transport: any NativeSyncTransport, keys: any NativeSyncKeyStore, state: any NativeSyncStateStore,
            store: any NativeSyncCopyDeletionStore, access: (any NativeSpaceAccessStore)? = nil
        ) {
            self.transport = transport
            self.keys = keys
            self.state = state
            self.store = store
            self.access = access
        }
    }

    private let services: Services
    private var inFlight: Set<UUID> = []

    public init(services: Services) {
        self.services = services
    }

    public func syncIsOn(spaceID: SpaceID) async -> Bool {
        do { return try await services.state.read(spaceID: spaceID) != nil } catch { return true }
    }

    public func begin(
        operationID: UUID, spaceID: SpaceID, spaceName: String, deleteCloudCopy: Bool
    ) async throws -> NativeSyncCopyDeletion {
        _ = try await cancellableRemoval(spaceID)
        if let existing = try await services.store.all().first(where: { $0.operationID == operationID }) {
            return existing
        }
        let isMember = try services.access?.read(spaceID: spaceID)?.isMember == true
        let deleteCloudCopy = deleteCloudCopy && !isMember
        let target = deleteCloudCopy ? try await reviewedTarget(spaceID) : nil
        let deletion = NativeSyncCopyDeletion(
            operationID: operationID, spaceID: spaceID, spaceName: spaceName, target: target,
            iCloud: deleteCloudCopy ? .waiting : .kept, localSyncRemoved: false)
        try await services.store.save(deletion)
        return deletion
    }

    private func cancellableRemoval(_ spaceID: SpaceID) async throws -> NativeSyncPendingRemoval? {
        let pending = try await services.keys.pendingRemoval(spaceID: spaceID)
        guard pending?.stepSixStarted != true else { throw NativeSyncCopyFailure.waiting }
        return pending
    }

    private func reviewedTarget(_ spaceID: SpaceID) async throws -> NativeCloudCopyTarget {
        if let vault = try await services.keys.vault(spaceID: spaceID), let copy = vault.lastCopy {
            guard !vault.turningOn else { throw NativeSyncCopyFailure.waiting }
            return copy.target
        }
        if let enrolled = try await services.state.copyTarget(spaceID: spaceID) { return enrolled }
        guard let account = try await services.transport.accountIdentity(),
            let record = try await services.transport.accountKeyRecord(spaceID: spaceID)?.activeKey,
            try await services.transport.accountIdentity() == account
        else { throw NativeSyncCopyFailure.denied }
        return .init(account: account, generation: record.generation)
    }

    public func cancel(operationID: UUID) async throws {
        try await services.store.remove(operationID: operationID)
    }

    public func pending() async throws -> [NativeSyncCopyDeletion] {
        try await services.store.all()
    }

    public func retireLocalSync(_ receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard let deletion = try await record(for: receipt) else { return nil }
        return try await keep(await retireLocal(deletion))
    }

    public func deleteCloudCopy(_ receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard inFlight.insert(receipt.operationID).inserted else { return try await record(for: receipt) }
        defer { inFlight.remove(receipt.operationID) }
        guard var deletion = try await record(for: receipt) else { return nil }
        deletion = try await retireLocal(deletion)
        switch deletion.iCloud {
        case .kept, .confirmed, .unknown: return try await keep(deletion)
        case .waiting, .denied, .otherAccount, .failed: break
        }
        guard let target = deletion.target else { throw NativeSyncCopyFailure.denied }
        do {
            guard let current = try await services.transport.accountIdentity() else {
                deletion.iCloud = .denied
                return try await keep(deletion)
            }
            guard target.account == current else {
                deletion.iCloud = .otherAccount
                return try await keep(deletion)
            }
        } catch {
            deletion.iCloud = .waiting
            return try await keep(deletion)
        }
        deletion.iCloud = .unknown
        try await services.store.save(deletion)
        do {
            try await services.transport.deleteCloudCopy(spaceID: receipt.deletedSpaceID, target: target)
            deletion.iCloud = try await services.transport.accountIdentity() == target.account ? .confirmed : .unknown
        } catch {
            deletion.iCloud = (error as? NativeSyncCopyFailure)?.outcome ?? .unknown
        }
        return try await keep(deletion)
    }

    public func checkCloudCopy(_ receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard inFlight.insert(receipt.operationID).inserted else { return try await record(for: receipt) }
        defer { inFlight.remove(receipt.operationID) }
        guard var deletion = try await record(for: receipt) else { return nil }
        guard deletion.iCloud == .unknown else { return deletion }
        guard let target = deletion.target, try await services.transport.accountIdentity() == target.account else {
            throw NativeSyncCopyFailure.denied
        }
        deletion.iCloud =
            try await services.transport.holdsCloudCopy(
                spaceID: receipt.deletedSpaceID, target: target, includingRecoveryKey: true)
            ? .waiting : .confirmed
        guard try await services.transport.accountIdentity() == target.account else {
            throw NativeSyncCopyFailure.denied
        }
        return try await keep(deletion)
    }

    private func record(for receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard let deletion = try await services.store.all().first(where: { $0.operationID == receipt.operationID })
        else { return nil }
        guard deletion.spaceID == receipt.deletedSpaceID else { throw DomainValidationError.conflict }
        return deletion
    }

    private func retireLocal(_ current: NativeSyncCopyDeletion) async throws -> NativeSyncCopyDeletion {
        guard !current.localSyncRemoved else { return current }
        let device = try await services.state.read(spaceID: current.spaceID)?.deviceID
        let queue = NativeSyncSpaceQueue.forSpace(current.spaceID, device: device)
        return try await queue.run { try await self.retireWhileIdle(current) }
    }

    private func retireWhileIdle(_ current: NativeSyncCopyDeletion) async throws -> NativeSyncCopyDeletion {
        let pending = try await cancellableRemoval(current.spaceID)
        var deletion = current
        do {
            if let pending {
                if let salt = pending.newSalt {
                    try await services.transport.deleteZones(salts: [salt], spaceID: current.spaceID)
                }
                try await services.keys.removePendingRemoval(spaceID: current.spaceID)
            }
            try await services.keys.remove(spaceID: current.spaceID)
            try await services.state.remove(spaceID: current.spaceID, deletingBook: true)
            try await services.state.setCopyTarget(nil, spaceID: current.spaceID)
            try services.access?.remove(spaceID: current.spaceID)
            deletion.localSyncRemoved = true
        } catch {
            NativeFailureLog.record("sync copy local retire", error)
        }
        return deletion
    }

    private func keep(_ deletion: NativeSyncCopyDeletion) async throws -> NativeSyncCopyDeletion {
        if deletion.isSettled {
            try await services.store.remove(operationID: deletion.operationID)
        } else {
            try await services.store.save(deletion)
        }
        return deletion
    }
}
