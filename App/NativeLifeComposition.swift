import VeyrandiPersistence
import VeyrandiUI

/// Opens the life tools session of the selected book with its first read.
enum NativeLifeComposition {
    @MainActor
    static func session(_ store: SwiftDataLifeBookStore) async -> NativeLifeSession {
        let session = NativeLifeSession(store: store)
        await session.load()
        return session
    }
}
