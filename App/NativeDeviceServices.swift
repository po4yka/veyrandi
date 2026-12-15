import Observation
import SwiftUI
import VeyrandiIntegrations
import VeyrandiPersistence
import VeyrandiUI

@MainActor
enum NativeDevicePreferenceComposition {
    static let shared = NativeDevicePreferences(store: UserDefaultsPreferenceStore())
}

@MainActor @Observable
final class NativeDeviceServices {
    let exportedBackups = NativeExportedBackupDisk()
    private(set) var automaticBackup: NativeAutomaticBackupSession?
    private(set) var fileSync: NativeFileSyncSession?
    private(set) var readsMessages = false

    func provideBackups(_ configuration: NativeStoreConfiguration, isExample: Bool) {
        readsMessages = false
        guard !isExample else {
            automaticBackup = nil; fileSync = nil
            return
        }
        automaticBackup = NativeAutomaticBackupSession(
            service: NativeAutomaticBackupComposition.service(configuration), now: Date.init)
        fileSync = NativeAutomaticBackupComposition.fileSync(configuration)
    }

    func start(_ configuration: NativeStoreConfiguration, isExample: Bool) {
        readsMessages = !isExample && configuration.isolatedNamespace == nil
        if readsMessages { Task { await automaticBackup?.runIfDue() } }
    }
}

extension View {
    func nativeDeviceServices(
        _ services: NativeDeviceServices, ledger: NativeLedgerSession?, shell: ShellState, lock: AppLockSession
    ) -> some View {
        nativeAutomaticBackup(services.automaticBackup, files: services.exportedBackups)
            .nativeFileSync(services.fileSync)
            .modifier(
                NativeMessageCaptureHost(ledger: ledger, shell: shell, lock: lock, enabled: services.readsMessages))
    }
}
