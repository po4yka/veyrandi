import Foundation
import Synchronization
import VeyrandiCore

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
