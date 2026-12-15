#if DEBUG
    import AppKit
#endif
import Foundation
import Security
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiPresentation

struct MacBookStore: Sendable {
    let root: URL
    let deviceID: UUID
    let owner: LocalIdentity
    let registry: SwiftDataLocalDataRegistry
    let cloudAvailable: Bool
    let currency: SwiftDataCurrencyStore

    static func currencyURL(root: URL) -> URL { root.appending(path: "currency.sqlite") }

    static func location() throws -> (root: URL, test: Bool) {
        let support = try FileManager.default.url(
            for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        if let key = ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] {
            #if DEBUG
                guard let id = UUID(uuidString: key) else { throw DomainValidationError.invalidValue("test book") }
                return (support.appending(path: "Veyrandi/UITests").appending(path: id.uuidString), true)
            #else
                throw DomainValidationError.invalidState("test book requires Debug")
            #endif
        }
        return (support.appending(path: "Veyrandi/Personal", directoryHint: .isDirectory), false)
    }

    @concurrent static func open() async throws -> Self {
        let (root, test) = try location()
        let available = hasCloudEntitlement && !test
        let identity = try NativeLocalStoreIdentity.loadOrCreate(root: root)
        let owner = try LocalIdentity(id: .init(identity.ownerID), displayName: "Personal")
        let registry = try SwiftDataLocalDataRegistry(
            rootURL: root, currentLedgerURL: root.appending(path: "ledger.sqlite"),
            currentSpaceID: SpaceID(identity.spaceID), owner: owner)
        #if DEBUG
            if test, ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_SECOND_BOOK"] != nil,
                try await registry.read().books.count == 1
            {
                _ = try await registry.create(try await registry.prepareCreation(name: "Second book"), at: Date())
            }
        #endif
        return Self(
            root: root, deviceID: identity.deviceID, owner: owner, registry: registry, cloudAvailable: available,
            currency: try SwiftDataCurrencyStore(storeURL: currencyURL(root: root)))
    }

    private static var hasCloudEntitlement: Bool {
        guard let task = SecTaskCreateFromSelf(nil),
            let services = SecTaskCopyValueForEntitlement(task, "com.apple.developer.icloud-services" as CFString, nil)
                as? [String],
            let containers = SecTaskCopyValueForEntitlement(
                task, "com.apple.developer.icloud-container-identifiers" as CFString, nil) as? [String]
        else { return false }
        return services.contains("CloudKit") && containers.contains(CloudKitSyncTransport.containerIdentifier)
    }

    struct Mount: Sendable {
        let repository: SwiftDataLedgerRepository
        let read: FinancialEngineRead
        let engine: NativeSyncEngine?
        let session: NativeLedgerSession
        let commands: NativeBookCommands
        let pending: NativeReviewedLedgerCommand?
        let attachments: SwiftDataAttachmentStore?
    }

    @concurrent func mount(_ book: NativeLocalBook) async throws -> Mount {
        let repository = try await self.repository(for: book)
        let current = try await repository.read(spaceID: book.spaceID)
        let engine = try self.engine(for: book.spaceID, repository: repository)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: book.storeURL(.reviews, in: root), spaceID: book.spaceID)
        let executor = SwiftDataReviewedCommandExecutor(ledger: repository, reviews: reviews)
        let commands = NativeBookCommands(repository: repository, reviews: reviews, executor: executor)
        let drafts = try SwiftDataEntryDraftStore(
            storeURL: book.storeURL(.entryDrafts, in: root), spaceID: book.spaceID)
        let planning = try SwiftDataPlanningDraftStore(
            storeURL: book.storeURL(.planningDrafts, in: root), spaceID: book.spaceID)
        let defaults = try SwiftDataEntryDefaultsStore(storeURL: root.appending(path: "entry-defaults.sqlite"))
        let session = await NativeLedgerSession(
            repository: repository, draftStore: drafts, entryDefaultsStore: defaults, reviewStore: reviews,
            planningDraftStore: planning, executor: executor, spaceID: book.spaceID, deviceID: deviceID, now: Date.init)
        try await session.acceptExternalRead(current)
        let pending = try await commands.pendingEntry(in: current)
        return Mount(
            repository: repository, read: current, engine: engine, session: session, commands: commands,
            pending: pending, attachments: attachments(for: book, repository: repository))
    }

    private func attachments(for book: NativeLocalBook, repository: SwiftDataLedgerRepository)
        -> SwiftDataAttachmentStore?
    {
        do {
            let source =
                cloudAvailable
                ? try NativePersonalSyncComposition.attachmentSource(spaceID: book.spaceID, root: root) : nil
            return try SwiftDataAttachmentStore(
                storeURL: book.storeURL(.attachments, in: root), spaceID: book.spaceID,
                downloader: source, ledger: repository)
        } catch {
            NativeFailureLog.record("mac attachment store", error)
            return nil
        }
    }

    @concurrent func repository(for book: NativeLocalBook) async throws -> SwiftDataLedgerRepository {
        try SwiftDataLedgerRepository(
            storeURL: book.ledgerURL(in: root), spaceID: book.spaceID, localOwner: owner,
            access: NativeSpaceAccessDisk(root: root), attachmentsURL: book.storeURL(.attachments, in: root),
            syncRoot: root, clock: Date.init)
    }

    func engine(for space: SpaceID, repository: SwiftDataLedgerRepository?) throws -> NativeSyncEngine? {
        #if DEBUG
            if syntheticSync != nil {
                return NativeSyncSyntheticScene.engine(
                    spaceID: space, ledger: repository, root: root, deviceID: deviceID, name: "Mac")
            }
        #endif
        guard cloudAvailable else { return nil }
        return try NativePersonalSyncComposition.engine(
            spaceID: space, repository: repository, root: root, deviceID: deviceID, name: "Mac")
    }

    #if DEBUG
        var syntheticSync: NativeSyncSyntheticScene.Stage? {
            ProcessInfo.processInfo.environment["VEYRANDI_MAC_TEST_BOOK"] == nil ? nil : NativeSyncSyntheticScene.stage
        }

        func prepareSynthetic(_ engine: NativeSyncEngine?) async {
            guard let engine, let stage = syntheticSync else { return }
            do {
                if let code = try await NativeSyncSyntheticScene.prepare(engine, stage: stage) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                }
            } catch {
                NativeFailureLog.record("synthetic sync scene", error)
            }
        }
    #endif
}
