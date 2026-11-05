public import Foundation
public import VeyrandiCore

/// What iCloud holds after the deletion of a space on this device.
public enum NativeSyncCopyOutcome: String, Hashable, Sendable {
    /// The person kept any iCloud copy.
    case kept
    /// iCloud still holds the copy, or no request reached it. A retry is safe.
    case waiting
    /// The iCloud account is not available or does not allow the request.
    case denied
    /// Another iCloud account is signed in now. Its empty zone says nothing about the copy, so nothing was sent.
    case otherAccount
    /// iCloud refused the request, so the copy remains.
    case failed
    /// A request may have reached iCloud. Check iCloud before any retry.
    case unknown
    /// iCloud has no copy.
    case confirmed
}

/// Why iCloud did not confirm a request. It maps to the outcome that the person sees.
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

/// The copies that one local deletion receipt still has to settle. Other devices are not listed: this construction
/// has no device registry and no device acknowledgement, so no outcome for them can be known.
public struct NativeSyncCopyDeletion: Hashable, Sendable {
    public let operationID: UUID
    public let spaceID: SpaceID
    /// The name of the deleted space, so that a pending row can state its exact scope. It stays on this device.
    public let spaceName: String
    /// The iCloud account that holds the copy. Nil until an account was read.
    public var account: String?
    public var iCloud: NativeSyncCopyOutcome
    /// The sync key, the recovery kit and the sync state of the space left this device.
    public var localSyncRemoved: Bool

    public init(
        operationID: UUID, spaceID: SpaceID, spaceName: String, account: String?, iCloud: NativeSyncCopyOutcome,
        localSyncRemoved: Bool
    ) {
        self.operationID = operationID
        self.spaceID = spaceID
        self.spaceName = spaceName
        self.account = account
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

/// Settles the sync copies of a deleted space. Each operation needs the durable local receipt, so a space that this
/// device still holds never loses its iCloud copy. Only an explicit request reaches iCloud, and the service never
/// deletes data on other devices.
public actor NativeSyncCopyDeletionService {
    public struct Services: Sendable {
        let transport: any NativeSyncTransport
        let keys: any NativeSyncKeyStore
        let state: any NativeSyncStateStore
        let store: any NativeSyncCopyDeletionStore
        /// Tells a member's copy from the owner's: the zone of a shared book stays with its owner.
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
    /// Operations with a running iCloud request or read, so that a second tap cannot send another one.
    private var inFlight: Set<UUID> = []

    public init(services: Services) {
        self.services = services
    }

    /// Reads only local state, so a book with sync off does not touch iCloud. A state file that cannot be read
    /// still shows that sync was on.
    public func syncIsOn(spaceID: SpaceID) async -> Bool {
        do { return try await services.state.read(spaceID: spaceID) != nil } catch { return true }
    }

    /// Saves the scope before the local deletion, so an interruption after that deletion cannot lose it.
    public func begin(
        operationID: UUID, spaceID: SpaceID, spaceName: String, deleteCloudCopy: Bool
    ) async throws -> NativeSyncCopyDeletion {
        if let existing = try await services.store.all().first(where: { $0.operationID == operationID }) {
            return existing
        }
        let isMember = (try? services.access?.read(spaceID: spaceID))??.isMember == true
        let deleteCloudCopy = deleteCloudCopy && !isMember
        // Without a network the account stays nil, and the first account that a request sees is taken as the owner.
        let account = deleteCloudCopy ? (try? await services.transport.accountIdentity()) ?? nil : nil
        let deletion = NativeSyncCopyDeletion(
            operationID: operationID, spaceID: spaceID, spaceName: spaceName, account: account,
            iCloud: deleteCloudCopy ? .waiting : .kept, localSyncRemoved: false)
        try await services.store.save(deletion)
        return deletion
    }

    /// The local deletion did not happen.
    public func cancel(operationID: UUID) async throws {
        try await services.store.remove(operationID: operationID)
    }

    public func pending() async throws -> [NativeSyncCopyDeletion] {
        try await services.store.all()
    }

    /// Removes the sync key, recovery kit and sync state of the deleted space. It sends nothing to iCloud.
    public func retireLocalSync(_ receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard let deletion = try await record(for: receipt) else { return nil }
        return try await keep(await retireLocal(deletion))
    }

    /// Sends the request when no earlier request can be in flight. An unknown outcome stays until `checkCloudCopy`.
    public func deleteCloudCopy(_ receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard inFlight.insert(receipt.operationID).inserted else { return try await record(for: receipt) }
        defer { inFlight.remove(receipt.operationID) }
        guard var deletion = try await record(for: receipt) else { return nil }
        deletion = await retireLocal(deletion)
        switch deletion.iCloud {
        case .kept, .confirmed, .unknown: return try await keep(deletion)
        case .waiting, .denied, .otherAccount, .failed: break
        }
        do {
            guard let current = try await services.transport.accountIdentity() else {
                deletion.iCloud = .denied
                return try await keep(deletion)
            }
            guard deletion.account == nil || deletion.account == current else {
                deletion.iCloud = .otherAccount
                return try await keep(deletion)
            }
            deletion.account = current
        } catch {
            deletion.iCloud = .waiting
            return try await keep(deletion)
        }
        // An interruption from here on cannot prove that the request stayed on this device.
        deletion.iCloud = .unknown
        try await services.store.save(deletion)
        do {
            try await services.transport.deleteCloudCopy(spaceID: receipt.deletedSpaceID)
            deletion.iCloud = .confirmed
        } catch {
            deletion.iCloud = (error as? NativeSyncCopyFailure)?.outcome ?? .unknown
        }
        return try await keep(deletion)
    }

    /// Resolves an unknown outcome by reading iCloud. It never sends a new delete request. A read that cannot answer
    /// throws and keeps the outcome: another signed-in account has no answer about this copy.
    public func checkCloudCopy(_ receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard inFlight.insert(receipt.operationID).inserted else { return try await record(for: receipt) }
        defer { inFlight.remove(receipt.operationID) }
        guard var deletion = try await record(for: receipt) else { return nil }
        guard deletion.iCloud == .unknown else { return deletion }
        guard try await services.transport.accountIdentity() == deletion.account else {
            throw NativeSyncCopyFailure.denied
        }
        deletion.iCloud =
            try await services.transport.holdsCloudCopy(spaceID: receipt.deletedSpaceID)
            ? .waiting : .confirmed
        return try await keep(deletion)
    }

    private func record(for receipt: NativeLocalBookDeletionReceipt) async throws -> NativeSyncCopyDeletion? {
        guard let deletion = try await services.store.all().first(where: { $0.operationID == receipt.operationID })
        else { return nil }
        guard deletion.spaceID == receipt.deletedSpaceID else { throw DomainValidationError.conflict }
        return deletion
    }

    /// A failure keeps the flag off for a later retry and does not stop the iCloud step.
    private func retireLocal(_ current: NativeSyncCopyDeletion) async -> NativeSyncCopyDeletion {
        guard !current.localSyncRemoved else { return current }
        var deletion = current
        do {
            try await services.keys.remove(spaceID: current.spaceID)
            try await services.state.remove(spaceID: current.spaceID)
            try services.access?.remove(spaceID: current.spaceID)
            deletion.localSyncRemoved = true
        } catch {}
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
