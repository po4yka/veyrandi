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
    ) throws -> NativeSyncSession? {
        let selected = configurations.selected
        #if DEBUG
            if let ledger = ledgers.session, selected.isolatedNamespace != nil,
                let stage = NativeSyncSyntheticScene.stage
            {
                return synthetic(stage, ledger: ledger, repository: ledgers.services.ledger, configuration: selected)
            }
        #endif
        guard let ledger = ledgers.session, example == nil, selected.isolatedNamespace == nil else { return nil }
        return NativeSyncSession(
            engine: try engine(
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
    ) throws -> NativeSyncEngine {
        try NativePersonalSyncComposition.engine(
            spaceID: spaceID, repository: repository, root: configuration.rootURL,
            deviceID: configuration.deviceID, name: deviceName)
    }

    private static var deviceName: String { UIDevice.current.model }

    private static func sharing(_ configuration: NativeStoreConfiguration) -> NativeSharingService {
        NativePersonalSyncComposition.sharing(root: configuration.rootURL)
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
            spaceID: selected.activeSpaceID, bookName: bookName, service: service, now: Date.init
        ) { link in
            await joinSharedBook(link, service: service, registry: registry, open: open)
        }
        #if DEBUG
            if selected.isolatedNamespace != nil {
                Task {
                    do {
                        _ = try await service.prepareSync(spaceID: selected.activeSpaceID, at: Date())
                    } catch {
                        NativeFailureLog.record("synthetic viewer prepare sync", error)
                    }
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
        let creation: NativeReviewedLocalBookCreation?
        let joinedCloud: Bool
        do {
            let held = try await registry.read().books.contains { $0.spaceID == link.spaceID }
            creation =
                held
                ? nil
                : try await registry.prepareSyncedCreation(
                    spaceID: link.spaceID, name: link.bookName)
            joinedCloud = try await service.join(link, localBook: held, at: Date())
        } catch {
            return error as? NativeSharingError ?? .transport
        }
        do {
            let books = try await registry.read()
            if books.books.contains(where: { $0.spaceID == link.spaceID }) {
                await open(books)
            } else if let creation {
                await open(try await registry.createSyncedBook(creation, at: Date()).registry)
            } else {
                throw DomainValidationError.conflict
            }
            return nil
        } catch {
            do {
                let current = try await registry.read()
                if current.books.contains(where: { $0.spaceID == link.spaceID }) {
                    await open(current)
                    return nil
                }
                try await service.discardJoin(link, leaveCloud: joinedCloud)
            } catch {
                NativeFailureLog.record("leave after failed join", error)
            }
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
            let engine = try engine(spaceID: kit.spaceID, repository: nil, configuration: configuration)
            return .success(try await registry.joinSyncedBook(kit, using: engine, now: Date.init))
        } catch {
            return .failure(error as? NativeSyncError ?? .transport)
        }
    }
}

#if DEBUG
    extension NativeSyncComposition {
        fileprivate static func synthetic(
            _ stage: NativeSyncSyntheticScene.Stage, ledger: NativeLedgerSession,
            repository: SwiftDataLedgerRepository?, configuration: NativeStoreConfiguration
        ) -> NativeSyncSession {
            let engine = NativeSyncSyntheticScene.engine(
                spaceID: configuration.activeSpaceID, ledger: repository, root: configuration.rootURL,
                deviceID: configuration.deviceID, name: deviceName)
            let session = NativeSyncSession(engine: engine, ledger: ledger) { _ in .notContinued }
            Task {
                do {
                    if let code = try await NativeSyncSyntheticScene.prepare(engine, stage: stage) {
                        UIPasteboard.general.setItems(
                            [[UIPasteboard.typeAutomatic: code]],
                            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(600)])
                    }
                } catch {
                    NativeFailureLog.record("synthetic sync scene", error)
                }
                await session.load()
            }
            return session
        }

        fileprivate static func syntheticViewer(_ configuration: NativeStoreConfiguration) -> NativeSharingService? {
            let arguments = ProcessInfo.processInfo.arguments
            guard arguments.contains("-native-test-shared-viewer") else { return nil }
            let now = arguments.firstIndex(of: "-native-test-shared-now").flatMap { index in
                arguments.indices.contains(index + 1) ? arguments[index + 1] : nil
            }
            let access = NativeSpaceAccessDisk(root: configuration.rootURL)
            do {
                if try access.read(spaceID: configuration.activeSpaceID) == nil {
                    try access.save(
                        .init(
                            spaceID: configuration.activeSpaceID, role: .viewer, issuedAt: Date(),
                            sharedZone: .init(owner: "synthetic", name: "synthetic-book"),
                            invitationID: UUID()))
                }
            } catch {
                preconditionFailure("fixture: \(error)")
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
        func isCurrentCopy(salt: Data, spaceID: SpaceID) -> Bool { false }
        func participants(spaceID: SpaceID, sharedZone: NativeSharedZone?) -> [NativeShareParticipant] { [] }
        func addParticipant(
            _ contact: NativeSharingContact, role: NativeSpaceRole, spaceID: SpaceID
        ) throws -> String { throw NativeSharingError.notAllowed }
        func setRole(_ role: NativeSpaceRole, participantID: String, spaceID: SpaceID) {}
        func removeParticipant(_ participantID: String, spaceID: SpaceID) {}
        func directory(spaceID: SpaceID, sharedZone: NativeSharedZone?) -> NativeShareDirectory? { nil }
        func saveDirectory(_ directory: NativeShareDirectory, spaceID: SpaceID) {}
        func preview(shareURL: URL) throws -> NativeSharePreview { throw NativeSharingError.revoked }
        func accept(shareURL: URL) throws -> NativeSharedZone { throw NativeSharingError.revoked }
        func currentRole(spaceID: SpaceID, sharedZone: NativeSharedZone) -> NativeSpaceRole? { role }
        func leave(spaceID: SpaceID, sharedZone: NativeSharedZone) {}
        func openReply(
            invitationID: UUID, participantID: String, spaceID: SpaceID
        ) throws -> (shareURL: URL, replyURL: URL) { throw NativeSharingError.notAllowed }
        func replies(spaceID: SpaceID) -> [NativeShareReply] { [] }
        func closeReplies(_ invitations: Set<UUID>, spaceID: SpaceID) {}
        func acceptReply(replyURL: URL, invitationID: UUID, sharedZone: NativeSharedZone) throws {
            throw NativeSharingError.revoked
        }
        func reply(invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone) -> Data? { nil }
        func sendReply(_ sealedKey: Data, invitationID: UUID, spaceID: SpaceID, sharedZone: NativeSharedZone) {}
    }

    private actor NativeSyncSyntheticCloud: NativeSyncTransport {
        static let shared = NativeSyncSyntheticCloud()
        private var holdsCopy = true
        func accountAvailable() -> Bool { true }
        func accountIdentity() -> String? { "synthetic" }
        func accountKeyRecord(spaceID: SpaceID) -> NativeSyncAccountRecord? {
            .init(key: .init(salt: Data(repeating: 1, count: 32), sealed: Data([1])), phase: .active, version: Data())
        }
        func saveAccountKeyRecord(
            _ key: NativeSyncKeyRecord, phase: NativeSyncPhase, over read: NativeSyncAccountRecord?, spaceID: SpaceID
        ) throws { throw NativeSyncError.transport }
        func zoneSalts(spaceID: SpaceID) -> [Data] { [] }
        func makeZone(salt: Data, spaceID: SpaceID) throws { throw NativeSyncError.transport }
        func zoneKeyRecord(salt: Data, spaceID: SpaceID) -> NativeSyncZoneRead { .noZone }
        func writeZoneKeyRecord(_ record: NativeSyncZoneKeyRecord, spaceID: SpaceID) throws {
            throw NativeSyncError.transport
        }
        func grant(for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) -> NativeSyncGrant? { nil }
        func deleteZones(salts: [Data], spaceID: SpaceID) throws { throw NativeSyncError.transport }
        func writeGrant(_ grant: NativeSyncGrant, for syncID: NativeSyncID, salt: Data, spaceID: SpaceID) throws {
            throw NativeSyncError.transport
        }
        func upload(_ envelopes: [NativeSyncEnvelope], salt: Data?, spaceID: SpaceID) -> NativeSyncUpload {
            .init(written: [])
        }
        func stored(_ objectID: UUID, salt: Data?, spaceID: SpaceID) -> NativeSyncStored? { nil }
        func replace(_ envelope: NativeSyncEnvelope, over stored: NativeSyncStored?, salt: Data?, spaceID: SpaceID)
            -> Bool
        { false }
        func fetch(salt: Data?, spaceID: SpaceID, after token: Data?) throws
            -> (envelopes: [NativeSyncEnvelope], deleted: Set<UUID>, token: Data?)
        { throw NativeSyncError.transport }
        func deleteCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget) throws {
            holdsCopy = false
            throw NativeSyncCopyFailure.unknown
        }
        func holdsCloudCopy(spaceID: SpaceID, target: NativeCloudCopyTarget, includingRecoveryKey: Bool) -> Bool {
            holdsCopy
        }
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
            spaceID: configuration.activeSpaceID, deviceID: configuration.deviceID, now: Date.init)
    }

    static func exportServices(deliveries: SwiftDataDeferredDeliveryStore) -> NativeDataExportServices {
        .init(
            preparation: NativeDataDeliveryPreparation(
                encoder: NativeDataArchiveEncoder(), protection: CryptoKitNativeBackupProtection(),
                recordCSV: NativeRecordCSVEncoder()),
            verification: NativeLocalDataDeliveryVerifier(), deliveryStore: deliveries)
    }
}
