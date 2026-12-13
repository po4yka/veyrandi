public import Foundation
public import VeyrandiApplication

public extension SwiftDataLocalDataRegistry {
    func joinSyncedBook(
        _ kit: NativeSyncRecoveryKit, using engine: NativeSyncEngine, now: @Sendable () -> Date
    ) async throws -> NativeLocalRegistryRead {
        guard try await !read().books.contains(where: { $0.spaceID == kit.spaceID }) else {
            throw NativeSyncError.bookOnThisDevice
        }
        let review = try await prepareSyncedCreation(spaceID: kit.spaceID, name: "iCloud")
        try await engine.join(kit, newBook: true)
        do {
            return try await createSyncedBook(review, at: now()).registry
        } catch {
            let current: NativeLocalRegistryRead
            do {
                current = try await read()
            } catch let readError {
                NativeFailureLog.record("Read the registry after a failed join", readError)
                throw error
            }
            if current.books.contains(where: { $0.spaceID == kit.spaceID }) { return current }
            try await engine.disable()
            throw error
        }
    }
}
