import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct SystemSurfaceOtherSpaces: Sendable {
    let registry: SwiftDataLocalDataRegistry
    let configuration: NativeStoreConfiguration
    let mounted: SpaceID

    func read() async -> [SystemSurfaceSnapshotBuilder.OtherSpace] {
        let books: [NativeLocalBook]
        do {
            books = try await registry.read().books
        } catch {
            NativeFailureLog.record("system surface other spaces registry", error)
            return []
        }
        var result: [SystemSurfaceSnapshotBuilder.OtherSpace] = []
        for book in books where book.spaceID != mounted {
            if Task.isCancelled { break }
            var selected = configuration
            selected.selectedBook = book
            let services: (ledger: SwiftDataLedgerRepository, overview: SwiftDataOverviewStore)
            let read: FinancialEngineRead
            do {
                services = try await selected.openOverview()
                read = try await services.ledger.read(spaceID: book.spaceID)
            } catch {
                NativeFailureLog.record("system surface other space open", error)
                continue
            }
            let overview: NativeOverviewState?
            do {
                overview = try await services.overview.read(
                    scope: .init(ownerID: read.basis.principal, spaceID: read.basis.spaceID))
            } catch {
                NativeFailureLog.record("system surface other space overview", error)
                overview = nil
            }
            result.append(.init(read: read, spaceName: book.name, overview: overview))
        }
        return result
    }
}
