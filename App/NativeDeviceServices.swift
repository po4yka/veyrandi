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
    private(set) var spreadsheetAccess: NativeSpaceAccessDisk?
    let exportedBackups = NativeExportedBackupDisk()
    private(set) var automaticBackup: NativeAutomaticBackupSession?
    private(set) var fileSync: NativeFileSyncSession?
    private(set) var readsMessages = false

    func mount(_ configuration: NativeStoreConfiguration, isExample: Bool) {
        spreadsheetAccess = NativeSpaceAccessDisk(root: configuration.rootURL)
        guard !isExample else {
            automaticBackup = nil; fileSync = nil; readsMessages = false
            return
        }
        automaticBackup = NativeAutomaticBackupSession(
            service: NativeAutomaticBackupComposition.service(configuration), now: Date.init)
        fileSync = NativeAutomaticBackupComposition.fileSync(configuration)
        readsMessages = configuration.isolatedNamespace == nil
        if readsMessages { Task { await automaticBackup?.runIfDue() } }
    }
}

extension View {
    func nativeDeviceServices(
        _ services: NativeDeviceServices, ledger: NativeLedgerSession?, shell: ShellState, lock: AppLockSession
    ) -> some View {
        nativeAutomaticBackup(services.automaticBackup, files: services.exportedBackups)
            .environment(\.nativeSpreadsheetAccess, services.spreadsheetAccess)
            .nativeFileSync(services.fileSync)
            .modifier(
                NativeMessageCaptureHost(ledger: ledger, shell: shell, lock: lock, enabled: services.readsMessages))
    }
}
