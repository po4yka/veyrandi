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
    nonisolated static let pushBudget = Duration.seconds(25)

    @concurrent nonisolated static func scheduleRefresh() async {
        guard await isLive() else { return }
        let request = BGAppRefreshTaskRequest(identifier: refreshIdentifier)
        request.earliestBeginDate = NativeSyncSchedule.nextBackgroundRefresh(after: Date())
        do {
            try await BGTaskScheduler.shared.submitTaskRequest(request)
        } catch {
            NativeFailureLog.record("background sync schedule", error)
        }
    }

    @concurrent nonisolated private static func isLive() async -> Bool {
        do {
            return try NativeStoreConfiguration.current().isolatedNamespace == nil
        } catch {
            NativeFailureLog.record("background sync configuration", error)
            return false
        }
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
        let syncing = await syncingSpaces(books, base: base)
        let selected = NativeSyncSchedule.backgroundBooks(
            books.map(\.spaceID), syncing: syncing, lowPower: false)
        var changed = false
        var failed = false
        for book in books where selected.contains(book.spaceID) {
            guard !Task.isCancelled else {
                failed = true
                break
            }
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

    private static func syncingSpaces(
        _ books: [NativeLocalBook], base: NativeStoreConfiguration
    ) async -> Set<SpaceID> {
        let state = NativeSyncStateDisk(root: base.rootURL)
        var syncing: Set<SpaceID> = []
        for book in books {
            do {
                if try await state.read(spaceID: book.spaceID) != nil { syncing.insert(book.spaceID) }
            } catch {
                NativeFailureLog.record("background sync state read", error)
            }
        }
        return syncing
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
                attachmentsURL: book.storeURL(.attachments, in: base.rootURL), syncRoot: base.rootURL, clock: Date.init)
            let before = try await repository.read(spaceID: spaceID).basis
            let life = await lifeBook(of: book, ledger: repository, root: base.rootURL)
            let engine = try NativeSyncComposition.engine(
                spaceID: spaceID, repository: repository, configuration: configuration)
            var failed = false
            do { _ = try await engine.sync() } catch { failed = true }
            let after = try await repository.read(spaceID: spaceID).basis
            let changed = await life != lifeBook(of: book, ledger: repository, root: base.rootURL)
            return (before != after || changed, failed)
        } catch {
            return (false, true)
        }
    }

    private static func lifeBook(
        of book: NativeLocalBook, ledger: SwiftDataLedgerRepository, root: URL
    ) async -> NativeLifeBook? {
        do {
            return try await SwiftDataLifeBookStore(
                storeURL: book.storeURL(.life, in: root), spaceID: book.spaceID, ledger: ledger
            ).read()
        } catch {
            NativeFailureLog.record("background sync life", error)
            return nil
        }
    }

    @MainActor @Observable
    final class Signal {
        static let shared = Signal()
        fileprivate(set) var changed = 0

        func notify() { changed += 1 }
    }

    static func subscribe() async {
        guard await isLive() else { return }
        do {
            try await CloudKitSyncTransport().subscribeToChanges()
        } catch {
            NativeFailureLog.record("sync change subscription", error)
        }
    }
}

extension View {
    @MainActor
    func nativeBackgroundSyncReload(
        ledger: NativeLedgerSession?, sync: NativeSyncSession?, life: NativeLifeSession?
    ) -> some View {
        onChange(of: NativeBackgroundSync.Signal.shared.changed) {
            Task {
                await ledger?.load()
                await sync?.load()
                await life?.load()
            }
        }
        .onChange(of: sync?.status.lastSync) {
            Task { await life?.load() }
        }
    }
}
