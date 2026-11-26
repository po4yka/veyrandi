import Foundation
import UIKit
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

@MainActor
enum NativeSyncComposition {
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
        let sharedZone = try? NativeSpaceAccessDisk(root: configuration.rootURL).read(spaceID: spaceID)?.sharedZone
        let sharing = sharing(configuration)
        let participant = NativeSyncParticipantCache(spaceID: spaceID, sharing: sharing)
        return NativeSyncEngine(
            spaceID: spaceID,
            services: .init(
                ledger: repository, transport: CloudKitSyncTransport(sharedZone: sharedZone),
                crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: configuration.rootURL), access: sharing,
                device: .init(
                    id: configuration.deviceID, name: UIDevice.current.model,
                    participant: { await participant.value() })))
    }

    private static func sharing(_ configuration: NativeStoreConfiguration) -> NativeSharingService {
        NativeSharingService(
            services: .init(
                authority: CloudKitSharingAuthority(), crypto: CryptoKitSyncCrypto(), keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: configuration.rootURL),
                access: NativeSpaceAccessDisk(root: configuration.rootURL)))
    }

    static func sharingSession(
        _ registry: SwiftDataLocalDataRegistry,
        _ configurations: (base: NativeStoreConfiguration, selected: NativeStoreConfiguration),
        bookName: String, _ example: (() async throws -> Void)?,
        open: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) -> NativeSharingSession? {
        let selected = configurations.selected
        guard example == nil else { return nil }
        let service: NativeSharingService
        if selected.isolatedNamespace == nil {
            service = sharing(configurations.base)
        } else {
            #if DEBUG
                guard let synthetic = syntheticViewer(selected) else { return nil }
                service = synthetic
            #else
                return nil
            #endif
        }
        let session = NativeSharingSession(
            spaceID: selected.activeSpaceID, bookName: bookName, service: service
        ) { link in
            await joinSharedBook(link, service: service, registry: registry, open: open)
        }
        #if DEBUG
            if selected.isolatedNamespace != nil {
                Task {
                    _ = try? await service.prepareSync(spaceID: selected.activeSpaceID, at: Date())
                    await session.reloadAccess()
                }
            }
        #endif
        return session
    }

    private static func joinSharedBook(
        _ link: NativeSharingInvitationLink, service: NativeSharingService, registry: SwiftDataLocalDataRegistry,
        open: @escaping @MainActor (NativeLocalRegistryRead) async -> Void
    ) async -> NativeSharingError? {
        do {
            try await service.join(link, at: Date())
        } catch {
            return error as? NativeSharingError ?? .transport
        }
        do {
            let books = try await registry.read()
            if books.books.contains(where: { $0.spaceID == link.spaceID }) {
                await open(books)
            } else {
                let review = try await registry.prepareSyncedCreation(spaceID: link.spaceID, name: link.bookName)
                await open(try await registry.create(review, at: Date()).registry)
            }
            return nil
        } catch {
            try? await service.leave(spaceID: link.spaceID, at: Date())
            return .transport
        }
    }

    static func copyDeletion(
        _ configuration: NativeStoreConfiguration, isExample: Bool
    ) -> NativeSyncCopyDeletionService? {
        guard !isExample else { return nil }
        let transport: any NativeSyncTransport
        if configuration.isolatedNamespace == nil {
            transport = CloudKitSyncTransport()
        } else {
            #if DEBUG
                guard ProcessInfo.processInfo.arguments.contains("-native-test-icloud-deletion") else { return nil }
                transport = NativeSyncSyntheticCloud.shared
            #else
                return nil
            #endif
        }
        return NativeSyncCopyDeletionService(
            services: .init(
                transport: transport, keys: NativeSyncKeychain(),
                state: NativeSyncStateDisk(root: configuration.rootURL),
                store: NativeSyncCopyDeletionDisk(root: configuration.rootURL),
                access: NativeSpaceAccessDisk(root: configuration.rootURL)))
    }

    static func joinOtherBook(
        _ kit: NativeSyncRecoveryKit, registry: SwiftDataLocalDataRegistry, configuration: NativeStoreConfiguration
    ) async -> Result<NativeLocalRegistryRead, NativeSyncError> {
        do {
            guard try await !registry.read().books.contains(where: { $0.spaceID == kit.spaceID }) else {
                return .failure(.bookOnThisDevice)
            }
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

#if DEBUG
    extension NativeSyncComposition {
        fileprivate static func syntheticViewer(_ configuration: NativeStoreConfiguration) -> NativeSharingService? {
            let arguments = ProcessInfo.processInfo.arguments
            guard arguments.contains("-native-test-shared-viewer") else { return nil }
            let now = arguments.firstIndex(of: "-native-test-shared-now").flatMap { index in
                arguments.indices.contains(index + 1) ? arguments[index + 1] : nil
            }
            let access = NativeSpaceAccessDisk(root: configuration.rootURL)
            if (try? access.read(spaceID: configuration.activeSpaceID)) == nil {
                try? access.save(
                    .init(
                        spaceID: configuration.activeSpaceID, role: .viewer, issuedAt: Date(),
                        sharedZone: .init(owner: "synthetic", name: "synthetic-book"),
                        invitationID: UUID()))
            }
            return NativeSharingService(
                services: .init(
                    authority: NativeSharingSyntheticAuthority(
                        role: now == "removed" ? nil : now.flatMap(NativeSpaceRole.init(rawValue:)) ?? .viewer),
                    crypto: CryptoKitSyncCrypto(),
                    keys: NativeSyncKeychain(), state: NativeSyncStateDisk(root: configuration.rootURL), access: access)
            )
        }
    }

    private struct NativeSharingSyntheticAuthority: NativeSharingAuthority {
        let role: NativeSpaceRole?
        func participants(spaceID: SpaceID) -> [NativeShareParticipant] { [] }
        func addParticipant(
            _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
        ) throws -> (participantID: String, shareURL: URL) { throw NativeSharingError.notAllowed }
        func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) {}
        func removeParticipant(_ participantID: String, spaceID: SpaceID) {}
        func directory(spaceID: SpaceID, sharedZone: NativeSharedZone?) -> NativeShareDirectory? { nil }
        func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) {}
        func preview(shareURL: URL) throws -> NativeSharePreview { throw NativeSharingError.revoked }
        func accept(shareURL: URL) throws -> NativeSharedZone { throw NativeSharingError.revoked }
        func currentRole(spaceID: SpaceID, sharedZone: NativeSharedZone) -> NativeSpaceRole? { role }
        func leave(spaceID: SpaceID, sharedZone: NativeSharedZone) {}
    }

    private actor NativeSyncSyntheticCloud: NativeSyncTransport {
        static let shared = NativeSyncSyntheticCloud()
        private var holdsCopy = true
        func accountAvailable() -> Bool { true }
        func accountIdentity() -> String? { "synthetic" }
        func keyRecord(spaceID: SpaceID) -> NativeSyncKeyRecord? {
            .init(salt: Data(repeating: 1, count: 32), sealed: Data([1]))
        }
        func createKeyRecord(_ record: NativeSyncKeyRecord, spaceID: SpaceID) throws { throw NativeSyncError.transport }
        func upload(_ envelopes: [NativeSyncEnvelope], spaceID: SpaceID) -> Set<UUID> { [] }
        func fetch(spaceID: SpaceID, after token: Data?) throws -> (envelopes: [NativeSyncEnvelope], token: Data?) {
            throw NativeSyncError.transport
        }
        func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) throws {
            holdsCopy = false
            throw NativeSyncCopyFailure.unknown
        }
        func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) -> Bool { holdsCopy }
    }
#endif

@MainActor
enum NativeLedgerComposition {
    static func session(
        _ repository: NativeLocalServices, preferences: NativePersonServices, configuration: NativeStoreConfiguration
    ) -> NativeLedgerSession {
        NativeLedgerSession(
            repository: repository.ledger,
            draftStore: NativeEntryDraftReadComposition.store(repository.drafts, configuration: configuration),
            entryDefaultsStore: preferences.entryDefaults, reviewStore: repository.reviews,
            planningDraftStore: NativePlanningDraftWriteComposition.store(
                repository.planningDrafts, configuration: configuration),
            executor: repository.executor,
            spaceID: configuration.activeSpaceID, deviceID: configuration.deviceID)
    }

    static func exportServices(deliveries: SwiftDataDeferredDeliveryStore) -> NativeDataExportServices {
        .init(
            preparation: NativeDataDeliveryPreparation(
                encoder: NativeDataArchiveEncoder(), protection: CryptoKitNativeBackupProtection(),
                recordCSV: NativeRecordCSVEncoder()),
            verification: NativeLocalDataDeliveryVerifier(), deliveryStore: deliveries)
    }
}

actor NativeSyncParticipantCache {
    private let spaceID: SpaceID
    private let sharing: NativeSharingService
    private var cached: (value: String?, at: Date)?

    init(spaceID: SpaceID, sharing: NativeSharingService) {
        self.spaceID = spaceID
        self.sharing = sharing
    }

    func value() async -> String? {
        if let cached, Date().timeIntervalSince(cached.at) < 3600 { return cached.value }
        let overview = try? await sharing.overview(spaceID: spaceID, at: Date())
        let value = overview?.members.first(where: \.isCurrentUser)?.id
        cached = (value, Date())
        return value
    }
}
