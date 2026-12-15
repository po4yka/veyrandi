import BackgroundTasks
import Foundation
import os
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

enum NativeAutomaticBackupComposition {
    static let taskIdentifier = "dev.po4yka.veyrandi.backup"

    private static let services = OSAllocatedUnfairLock<[URL: NativeAutomaticBackupService]>(initialState: [:])

    static func service(_ configuration: NativeStoreConfiguration) -> NativeAutomaticBackupService {
        let folder = configuration.rootURL.standardizedFileURL
        return services.withLock { known in
            if let service = known[folder] { return service }
            let service = makeService(configuration)
            known[folder] = service
            return service
        }
    }

    private static func makeService(_ configuration: NativeStoreConfiguration) -> NativeAutomaticBackupService {
        let disk = NativeAutomaticBackupDisk(
            directory: configuration.rootURL.appending(path: "automatic-backups", directoryHint: .isDirectory),
            codes: NativeBackupCodeKeychain())
        return NativeAutomaticBackupService(
            store: disk, seal: { instant in try await seal(configuration, at: instant) },
            copyOutside: { await fileSync(configuration).uploadIfDue(calendar: .current) },
            keptBefore: { try await lastUnopenedRestore(configuration) })
    }

    @concurrent
    private static func seal(_ configuration: NativeStoreConfiguration, at instant: Date) async throws
        -> NativeProtectedBackup
    {
        let archive = try await ownArchive(configuration, at: instant)
        let prepared = try NativeDataDeliveryPreparation(
            encoder: NativeDataArchiveEncoder(), protection: CryptoKitNativeBackupProtection(),
            recordCSV: NativeRecordCSVEncoder()
        ).prepare(archive, format: .protectedBackup)
        guard case .protectedBackup(let backup) = prepared.payload else {
            throw NativeBackupProtectionError.invalidEnvelope
        }
        return backup
    }

    private static func lastUnopenedRestore(_ configuration: NativeStoreConfiguration) async throws -> Date? {
        try await configuration.registry().unopenedSpaces().values.max()
    }

    @MainActor private static var fileSyncs: [URL: NativeFileSyncSession] = [:]

    @MainActor static func fileSync(_ configuration: NativeStoreConfiguration) -> NativeFileSyncSession {
        let root = configuration.rootURL.standardizedFileURL
        if let session = fileSyncs[root] { return session }
        let session = makeFileSync(configuration)
        fileSyncs[root] = session
        return session
    }

    @MainActor private static func makeFileSync(_ configuration: NativeStoreConfiguration) -> NativeFileSyncSession {
        let vault: any NativeBackupCodeVault = NativeBackupCodeKeychain()
        let codeID = UUID(uuid: (0x6F, 0x1B, 0x3C, 0x2A, 0, 0, 0x40, 0, 0x80, 0, 0xF1, 0x1E, 0x5C, 0x0D, 0xE0, 0x01))
        return NativeFileSyncSession(
            services: .init(
                files: NativeSelectedFiles(), stage: NativeRestoreStaging.copy,
                seal: { code in try await sealFile(configuration, code: code) },
                code: {
                    if let code = try await vault.code(id: codeID) { return code }
                    let code = try NativeBackupRecoveryCode(
                        keyMaterial: Data((0..<32).map { _ in UInt8.random(in: 0...255) }))
                    try await vault.save(code, id: codeID)
                    return code
                },
                keptBefore: { try await lastUnopenedRestore(configuration) }),
            preferences: NativeDevicePreferenceComposition.shared.store, now: Date.init)
    }

    @concurrent
    private static func sealFile(_ configuration: NativeStoreConfiguration, code: NativeBackupRecoveryCode) async throws
        -> Data
    {
        let archive = try await ownArchive(configuration, at: Date())
        let bytes = try NativeDataArchiveEncoder().encode(archive)
        let protection = CryptoKitNativeBackupProtection()
        let sealed = try protection.seal(bytes, recoveryCode: code)
        let opened = try protection.open(sealed.bytes, recoveryCode: code)
        guard opened.plaintext == bytes else { throw NativeBackupProtectionError.failedAuthentication }
        return sealed.bytes
    }

    private static func ownArchive(_ configuration: NativeStoreConfiguration, at instant: Date) async throws
        -> NativeDataArchive
    {
        let registry = try await configuration.registry()
        let access = NativeSpaceAccessDisk(root: configuration.rootURL)
        let unopened = try await registry.unopenedSpaces()
        var books: [NativeLocalBook] = []
        for book in try await registry.read().books where try access.read(spaceID: book.spaceID)?.isMember != true {
            if unopened[book.spaceID] != nil, try await !opens(book, configuration) { continue }
            books.append(book)
        }
        guard !books.isEmpty else { throw DomainValidationError.invalidState("no own book") }
        let capture = try await configuration.dataCapture(
            registry: registry, books: books, preferences: try await configuration.personServices(),
            deliveries: try configuration.deliveryStore())
        return try await capture.service.capture(
            spaceIDs: books.map(\.spaceID), at: instant, format: .protectedBackup)
    }

    private static func opens(_ book: NativeLocalBook, _ configuration: NativeStoreConfiguration) async throws -> Bool {
        var selected = configuration
        selected.selectedBook = book
        do {
            _ = try await selected.open()
            return true
        } catch {
            try Task.checkCancellation()
            return false
        }
    }

    @concurrent static func schedule() async {
        guard liveConfiguration() != nil else { return }
        let request = BGProcessingTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = NativeAutomaticBackupSchedule.nextRun(after: Date(), calendar: .current)
        request.requiresNetworkConnectivity = false
        do {
            try await BGTaskScheduler.shared.submitTaskRequest(request)
        } catch {
            NativeFailureLog.record("automatic backup schedule", error)
        }
    }

    private static func liveConfiguration() -> NativeStoreConfiguration? {
        do {
            let configuration = try NativeStoreConfiguration.current()
            return configuration.isolatedNamespace == nil ? configuration : nil
        } catch {
            NativeFailureLog.record("automatic backup configuration", error)
            return nil
        }
    }

    static func runIfDue() async {
        guard let configuration = liveConfiguration() else { return }
        do {
            _ = try await service(configuration).runIfDue(at: Date(), calendar: .current)
        } catch {
            NativeFailureLog.record("automatic backup run", error)
        }
    }
}
