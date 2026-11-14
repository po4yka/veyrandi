import Foundation
import Synchronization
import VeyrandiCore

/// One queue for each book and device in this process. The engine of the app session and the engine of a background
/// push of one device read the sync state, wait on iCloud, and write the whole state back, so their runs must not
/// interleave. Both use the ledger device ID of this device.
actor NativeSyncSpaceQueue {
    private struct Key: Hashable {
        let spaceID: SpaceID
        let device: UUID?
    }

    private static let registry = Mutex<[Key: NativeSyncSpaceQueue]>([:])
    private var tail: Task<Void, Never>?

    static func forSpace(_ spaceID: SpaceID, device: UUID?) -> NativeSyncSpaceQueue {
        let key = Key(spaceID: spaceID, device: device)
        return registry.withLock { values in
            if let existing = values[key] { return existing }
            let created = NativeSyncSpaceQueue()
            values[key] = created
            return created
        }
    }

    /// Runs `work` after every earlier run of this book ends. A cancelled caller cancels its own run.
    func run<Value: Sendable>(_ work: @escaping @Sendable () async throws -> Value) async throws -> Value {
        let previous = tail
        let task = Task<Value, any Error> {
            await previous?.value
            try Task.checkCancellation()
            return try await work()
        }
        tail = Task { _ = try? await task.value }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }
}
