import BackgroundTasks
import Foundation
import Observation
import SwiftUI
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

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

    /// The system records new data only when a local book actually receives a change.
    @discardableResult
    static func run() async -> UIBackgroundFetchResult {
        guard let base = try? NativeStoreConfiguration.current() else { return .failed }
        guard base.isolatedNamespace == nil, !ProcessInfo.processInfo.isLowPowerModeEnabled else { return .noData }
        guard let registry = try? await base.registry(), let books = try? await registry.read().books else {
            return .failed
        }
        let state = NativeSyncStateDisk(root: base.rootURL)
        var syncing: Set<SpaceID> = []
        for book in books where (try? await state.read(spaceID: book.spaceID)) != nil { syncing.insert(book.spaceID) }
        let selected = NativeSyncSchedule.backgroundBooks(
            books.map(\.spaceID), syncing: syncing, lowPower: false)
        var changed = false
        var failed = false
        for book in books where selected.contains(book.spaceID) {
            let result = await syncBook(book, base: base)
            changed = changed || result.changed
            failed = failed || result.failed
        }
        switch NativeSyncSchedule.backgroundOutcome(changed: changed, failed: failed) {
        case .newData:
            Signal.shared.changed += 1
            return .newData
        case .noData: return .noData
        case .failed: return .failed
        }
    }

    private static func syncBook(
        _ book: NativeLocalBook, base: NativeStoreConfiguration
    ) async -> (changed: Bool, failed: Bool) {
        let spaceID = book.spaceID
        var configuration = base
        configuration.selectedBook = book
        do {
            try Task.checkCancellation()
            let repository = try SwiftDataLedgerRepository(
                storeURL: configuration.activeURL, spaceID: spaceID, localOwner: base.localOwner,
                access: NativeSpaceAccessDisk(root: base.rootURL))
            let before = try await repository.read(spaceID: spaceID).basis
            let engine = NativeSyncComposition.engine(
                spaceID: spaceID, repository: repository, configuration: configuration)
            var failed = false
            do { _ = try await engine.sync() } catch { failed = true }
            let after = try await repository.read(spaceID: spaceID).basis
            return (before != after, failed)
        } catch {
            return (false, true)
        }
    }

    /// Counts the runs that changed a book. A run uses its own repository, so the mounted sessions read again.
    @MainActor @Observable
    final class Signal {
        static let shared = Signal()
        fileprivate(set) var changed = 0
    }

    /// Asks iCloud to send a silent push when a zone of the private database changes.
    static func subscribe() async {
        guard (try? NativeStoreConfiguration.current())?.isolatedNamespace == nil else { return }
        try? await CloudKitSyncTransport().subscribeToChanges()
    }
}

extension View {
    /// Reads the open book and its sync state again after a background run changed a book. Without it the screen
    /// would show the earlier records until the next sync of the session, up to two minutes later.
    @MainActor
    func nativeBackgroundSyncReload(ledger: NativeLedgerSession?, sync: NativeSyncSession?) -> some View {
        onChange(of: NativeBackgroundSync.Signal.shared.changed) {
            Task {
                await ledger?.load()
                await sync?.load()
            }
        }
    }
}
