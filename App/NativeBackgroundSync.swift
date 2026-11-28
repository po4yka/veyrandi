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

@MainActor
enum NativeBackgroundSync {
    nonisolated static let refreshIdentifier = "dev.po4yka.veyrandi.sync"

    @concurrent nonisolated static func scheduleRefresh() async {
        guard (try? NativeStoreConfiguration.current())?.isolatedNamespace == nil else { return }
        let request = BGAppRefreshTaskRequest(identifier: refreshIdentifier)
        request.earliestBeginDate = NativeSyncSchedule.nextBackgroundRefresh(after: Date())
        try? await BGTaskScheduler.shared.submitTaskRequest(request)
    }

    @discardableResult
    static func run() async -> UIBackgroundFetchResult {
        guard !ProcessInfo.processInfo.isLowPowerModeEnabled else { return .noData }
        let base: NativeStoreConfiguration
        let books: [NativeLocalBook]
        do {
            base = try NativeStoreConfiguration.current(readOnly: true)
            guard base.isolatedNamespace == nil else { return .noData }
            books = try await base.registry(readOnly: true).read().books
        } catch LedgerPersistenceError.readOnly {
            return .noData
        } catch {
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
                access: NativeSpaceAccessDisk(root: base.rootURL),
                attachmentsURL: book.storeURL(.attachments, in: base.rootURL), syncRoot: base.rootURL)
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

    @MainActor @Observable
    final class Signal {
        static let shared = Signal()
        fileprivate(set) var changed = 0
    }

    static func subscribe() async {
        guard (try? NativeStoreConfiguration.current())?.isolatedNamespace == nil else { return }
        try? await CloudKitSyncTransport().subscribeToChanges()
    }
}

extension View {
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
