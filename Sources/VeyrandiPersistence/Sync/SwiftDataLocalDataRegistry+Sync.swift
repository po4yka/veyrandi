import Foundation
public import VeyrandiApplication

public extension SwiftDataLocalDataRegistry {
    func joinSyncedBook(
        _ kit: NativeSyncRecoveryKit, using engine: NativeSyncEngine
    ) async throws -> NativeLocalRegistryRead {
        guard try await !read().books.contains(where: { $0.spaceID == kit.spaceID }) else {
            throw NativeSyncError.bookOnThisDevice
        }
        try await engine.join(kit, newBook: true)
        do {
            let review = try await prepareSyncedCreation(spaceID: kit.spaceID, name: "iCloud")
            return try await create(review, at: Date()).registry
        } catch {
            if let current = try? await read() {
                if current.books.contains(where: { $0.spaceID == kit.spaceID }) { return current }
                try await engine.disable()
            }
            throw error
        }
    }
}
