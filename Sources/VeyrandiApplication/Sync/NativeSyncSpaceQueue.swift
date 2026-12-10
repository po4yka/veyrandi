import Foundation
import Synchronization
import VeyrandiCore

actor NativeSyncSpaceQueue {
    private struct Key: Hashable {
        let spaceID: SpaceID
        let device: UUID?
    }

    private final class QueueReference {
        weak var value: NativeSyncSpaceQueue?
        init(_ value: NativeSyncSpaceQueue) { self.value = value }
    }

    private static let registry = Mutex<[Key: QueueReference]>([:])
    private var tail: Task<Void, Never>?
    private var interruptible = false
    private var interruption: Task<Void, any Error>?

    static func forSpace(_ spaceID: SpaceID, device: UUID?) -> NativeSyncSpaceQueue {
        let key = Key(spaceID: spaceID, device: device)
        return registry.withLock { values in
            if let existing = values[key]?.value { return existing }
            values = values.filter { $0.value.value != nil }
            let created = NativeSyncSpaceQueue()
            values[key] = QueueReference(created)
            return created
        }
    }

    func run<Value: Sendable>(
        allowingStop: Bool = false, _ work: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        let previous = tail
        let task = Task<Value, any Error> {
            await previous?.value
            try Task.checkCancellation()
            interruptible = allowingStop
            do {
                let result = try await work()
                await finishTurn()
                return result
            } catch {
                await finishTurn()
                throw error
            }
        }
        tail = Task { _ = await task.result }
        return try await withTaskCancellationHandler {
            try await task.value
        } onCancel: {
            task.cancel()
        }
    }

    func stop(_ work: @escaping @Sendable () async throws -> Void) async throws {
        guard interruptible else { return try await run(work) }
        if let interruption { return try await interruption.value }
        let interruption = Task { try await work() }
        self.interruption = interruption
        try await interruption.value
    }

    private func finishTurn() async {
        interruptible = false
        _ = await interruption?.result
        interruption = nil
    }
}
