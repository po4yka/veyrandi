import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// Reads the spaces that are not open, so that a widget can show its configured space. A space that cannot be read
/// is left out, and a widget for it then shows the current space.
struct SystemSurfaceOtherSpaces: Sendable {
    let registry: SwiftDataLocalDataRegistry
    let configuration: NativeStoreConfiguration
    let mounted: SpaceID

    func read() async -> [SystemSurfaceSnapshotBuilder.OtherSpace] {
        guard let books = try? await registry.read().books else { return [] }
        var result: [SystemSurfaceSnapshotBuilder.OtherSpace] = []
        for book in books where book.spaceID != mounted {
            var selected = configuration
            selected.selectedBook = book
            guard let services = try? await selected.open(),
                let read = try? await services.ledger.read(spaceID: book.spaceID)
            else { continue }
            let overview = try? await services.overview.read(
                scope: .init(ownerID: read.basis.principal, spaceID: read.basis.spaceID))
            result.append(.init(read: read, spaceName: book.name, overview: overview))
        }
        return result
    }
}
