import BackgroundTasks
import Foundation
import os
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

/// The nightly encrypted backup of the books that this person owns on this device. A shared book of another person
/// is that person's to back up. Isolated test stores use their own folder and never schedule a task.
enum NativeAutomaticBackupComposition {
    static let taskIdentifier = "dev.po4yka.veyrandi.backup"

    /// One service for each store folder. The night task and the session of Settings use the same one, so two due
    /// runs never both make a backup.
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
        return NativeAutomaticBackupService(store: disk) { instant in
            try await seal(configuration, at: instant)
        }
    }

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

    /// File sync seals the same archive under the one code that the person keeps for it.
    @MainActor static func fileSync(_ configuration: NativeStoreConfiguration) -> NativeFileSyncSession {
        let vault: any NativeBackupCodeVault = NativeBackupCodeKeychain()
        /// One fixed identity: file sync has one code on each device.
        let codeID = UUID(uuid: (0x6F, 0x1B, 0x3C, 0x2A, 0, 0, 0x40, 0, 0x80, 0, 0xF1, 0x1E, 0x5C, 0x0D, 0xE0, 0x01))
        return NativeFileSyncSession(
            services: .init(
                seal: { code in
                    let archive = try await ownArchive(configuration, at: Date())
                    let bytes = try NativeDataArchiveEncoder().encode(archive)
                    let sealed = try CryptoKitNativeBackupProtection().seal(bytes, recoveryCode: code)
                    let opened = try CryptoKitNativeBackupProtection().open(sealed.bytes, recoveryCode: code)
                    guard opened.plaintext == bytes else { throw NativeBackupProtectionError.failedAuthentication }
                    return sealed.bytes
                },
                code: {
                    if let code = try await vault.code(id: codeID) { return code }
                    let code = try NativeBackupRecoveryCode(
                        keyMaterial: Data((0..<32).map { _ in UInt8.random(in: 0...255) }))
                    try await vault.save(code, id: codeID)
                    return code
                }))
    }

    private static func ownArchive(_ configuration: NativeStoreConfiguration, at instant: Date) async throws
        -> NativeDataArchive
    {
        let registry = try await configuration.registry()
        let access = NativeSpaceAccessDisk(root: configuration.rootURL)
        let books = try await registry.read().books.filter { (try? access.read(spaceID: $0.spaceID))?.isMember != true }
        guard !books.isEmpty else { throw DomainValidationError.invalidState("no own book") }
        let capture = try await configuration.dataCapture(
            registry: registry, books: books, preferences: try await configuration.personServices(),
            deliveries: try configuration.deliveryStore())
        return try await capture.service.capture(
            spaceIDs: books.map(\.spaceID), at: instant, format: .protectedBackup)
    }

    /// Registers the nightly task. It runs only when the switch is on and the backup of the night is missing.
    static func register() {
        BGTaskScheduler.shared.register(forTaskWithIdentifier: taskIdentifier, using: nil) { task in
            /// The system gives the task to this handler only; one work item completes it.
            nonisolated(unsafe) let task = task
            let work = Task {
                let finished = await runIfDue()
                schedule()
                task.setTaskCompleted(success: finished)
            }
            task.expirationHandler = { work.cancel() }
        }
    }

    static func schedule() {
        guard let configuration = try? NativeStoreConfiguration.current(), configuration.isolatedNamespace == nil else {
            return
        }
        let request = BGProcessingTaskRequest(identifier: taskIdentifier)
        request.earliestBeginDate = NativeAutomaticBackupSchedule.nextRun(after: Date(), calendar: .current)
        request.requiresNetworkConnectivity = false
        try? BGTaskScheduler.shared.submit(request)
    }

    /// False when the backup failed or the system ended the task, so the system knows that the work is not done.
    static func runIfDue() async -> Bool {
        guard let configuration = try? NativeStoreConfiguration.current(), configuration.isolatedNamespace == nil else {
            return true
        }
        return (try? await service(configuration).runIfDue(at: Date(), calendar: .current)) != nil
    }
}
