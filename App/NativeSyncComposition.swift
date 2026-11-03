import Foundation
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// iCloud sync of a person's own book. The example book and isolated test stores never sync.
@MainActor
enum NativeSyncComposition {
    /// `open` mounts the registry after a join added a book for another book in iCloud.
    static func session(
        _ ledgers: (session: NativeLedgerSession?, services: NativeLocalServices),
        _ registry: SwiftDataLocalDataRegistry,
        _ configurations: (base: NativeStoreConfiguration, selected: NativeStoreConfiguration),
        _ example: (() async throws -> Void)?, open: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) -> NativeSyncSession? {
        let selected = configurations.selected
        guard let ledger = ledgers.session, example == nil, selected.isolatedNamespace == nil else { return nil }
        return NativeSyncSession(
            engine: engine(
                spaceID: selected.activeSpaceID, repository: ledgers.services.ledger, configuration: selected),
            ledger: ledger
        ) { kit in
            switch await joinOtherBook(kit, registry: registry, configuration: configurations.base) {
            case .success(let books):
                await open(books)
                return nil
            case .failure(let error): return error
            }
        }
    }

    static func engine(
        spaceID: SpaceID, repository: SwiftDataLedgerRepository?, configuration: NativeStoreConfiguration
    ) -> NativeSyncEngine {
        NativeSyncEngine(
            spaceID: spaceID,
            services: .init(
                ledger: repository, transport: CloudKitSyncTransport(), crypto: CryptoKitSyncCrypto(),
                keys: NativeSyncKeychain(), state: NativeSyncStateDisk(root: configuration.rootURL)))
    }

    /// Checks that the kit opens the book key in iCloud and saves the key before it creates the local book, so a
    /// wrong kit or a failure leaves no empty book behind. The new book is empty, so it needs no rebuild check.
    static func joinOtherBook(
        _ kit: NativeSyncRecoveryKit, registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration
    ) async -> Result<NativeLocalRegistryRead, NativeSyncError> {
        do {
            guard try await !registry.read().books.contains(where: { $0.spaceID == kit.spaceID }) else {
                return .failure(.bookOnThisDevice)
            }
            // The new book is not open yet; joining needs only iCloud, the keys, and the sync state.
            let engine = engine(spaceID: kit.spaceID, repository: nil, configuration: configuration)
            try await engine.join(kit, newBook: true)
            do {
                let review = try await registry.prepareSyncedCreation(spaceID: kit.spaceID, name: "iCloud")
                return .success(try await registry.create(review, at: Date()).registry)
            } catch {
                try? await engine.disable()
                throw error
            }
        } catch {
            return .failure(error as? NativeSyncError ?? .transport)
        }
    }
}
