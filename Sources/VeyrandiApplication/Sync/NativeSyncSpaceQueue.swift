import Synchronization
import VeyrandiCore

/// One queue for each book in this process. The engine of the app session and the engine of a background push read
/// the sync state, wait on iCloud, and write the whole state back, so their runs must not interleave.
actor NativeSyncSpaceQueue {
    private static let registry = Mutex<[SpaceID: NativeSyncSpaceQueue]>([:])
    private var tail: Task<Void, Never>?

    static func forSpace(_ spaceID: SpaceID) -> NativeSyncSpaceQueue {
        registry.withLock { values in
            if let existing = values[spaceID] { return existing }
            let created = NativeSyncSpaceQueue()
            values[spaceID] = created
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
