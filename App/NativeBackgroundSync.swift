import BackgroundTasks
import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

/// Sync while the app is in the background: a refresh task that the system runs about every 15 minutes or later,
/// and a silent push that iCloud sends when another device saves. Each run syncs every book with sync on. Low
/// Power Mode skips the run. Isolated test stores never sync.
@MainActor
enum NativeBackgroundSync {
    static let refreshIdentifier = "dev.po4yka.veyrandi.sync"

    static func scheduleRefresh() {
        guard (try? NativeStoreConfiguration.current())?.isolatedNamespace == nil else { return }
        let request = BGAppRefreshTaskRequest(identifier: refreshIdentifier)
        request.earliestBeginDate = NativeSyncSchedule.nextBackgroundRefresh(after: Date())
        try? BGTaskScheduler.shared.submit(request)
    }

    /// Returns true when at least one book received or sent changes without a failure.
    @discardableResult
    static func run() async -> Bool {
        guard let base = try? NativeStoreConfiguration.current(), base.isolatedNamespace == nil,
            let registry = try? await base.registry(), let books = try? await registry.read().books
        else { return false }
        let state = NativeSyncStateDisk(root: base.rootURL)
        var syncing: Set<SpaceID> = []
        for book in books where (try? await state.read(spaceID: book.spaceID)) != nil { syncing.insert(book.spaceID) }
        let selected = NativeSyncSchedule.backgroundBooks(
            books.map(\.spaceID), syncing: syncing, lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled)
        var synced = false
        for spaceID in selected {
            guard let book = books.first(where: { $0.spaceID == spaceID }) else { continue }
            var configuration = base
            configuration.selectedBook = book
            guard
                let repository = try? SwiftDataLedgerRepository(
                    storeURL: configuration.activeURL, spaceID: spaceID, localOwner: base.localOwner,
                    access: NativeSpaceAccessDisk(root: base.rootURL))
            else { continue }
            let engine = NativeSyncComposition.engine(
                spaceID: spaceID, repository: repository, configuration: configuration)
            if (try? await engine.sync()) != nil { synced = true }
        }
        return synced
    }

    /// Asks iCloud to send a silent push when a zone of the private database changes.
    static func subscribe() async {
        guard (try? NativeStoreConfiguration.current())?.isolatedNamespace == nil else { return }
        try? await CloudKitSyncTransport().subscribeToChanges()
    }
}
