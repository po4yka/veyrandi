import Observation
import SwiftUI
import VeyrandiApplication
import VeyrandiUI

/// The services of this device that do not belong to one book: the nightly backup, file sync, and the inbox of
/// bank messages and shared text. The example book has none of them.
@MainActor @Observable
final class NativeDeviceServices {
    private(set) var automaticBackup: NativeAutomaticBackupSession?
    private(set) var fileSync: NativeFileSyncSession?
    private(set) var readsMessages = false

    func mount(_ configuration: NativeStoreConfiguration, isExample: Bool) {
        guard !isExample else {
            automaticBackup = nil; fileSync = nil; readsMessages = false
            return
        }
        automaticBackup = NativeAutomaticBackupSession(service: NativeAutomaticBackupComposition.service(configuration))
        fileSync = NativeAutomaticBackupComposition.fileSync(configuration)
        // An isolated test store has its own folders and reads no message of the device.
        readsMessages = configuration.isolatedNamespace == nil
        if readsMessages { Task { await automaticBackup?.runIfDue() } }
    }
}

extension View {
    func nativeDeviceServices(
        _ services: NativeDeviceServices, ledger: NativeLedgerSession?, shell: ShellState
    ) -> some View {
        nativeAutomaticBackup(services.automaticBackup)
            .nativeFileSync(services.fileSync)
            .modifier(NativeMessageCaptureHost(ledger: ledger, shell: shell, enabled: services.readsMessages))
    }
}
