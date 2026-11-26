import SwiftUI
import VeyrandiApplication
import VeyrandiUI

@main
@MainActor
struct VeyrandiApp: App {
    @UIApplicationDelegateAdaptor(VeyrandiAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var phase

    init() {
        #if DEBUG
            NativeAutomationTesting.submitThenEnd()
            if ProcessInfo.processInfo.arguments.contains("-native-test-no-animation") {
                UIView.setAnimationsEnabled(false)
            }
        #endif
    }

    var body: some Scene {
        WindowGroup {
            Group {
                #if DEBUG
                    if ProcessInfo.processInfo.arguments.contains("-show-thinking-orbs") {
                        ThinkingOrbGallery()
                    } else {
                        NativeFirstLaunchView()
                            #if targetEnvironment(simulator)
                                .task { await NativeSimulatorObservationTesting.run() }
                            #endif
                    }
                #else
                    NativeFirstLaunchView()
                #endif
            }
            .onChange(of: phase) { _, phase in
                if phase == .background {
                    NativeBackgroundSync.scheduleRefresh()
                    NativeAutomaticBackupComposition.schedule()
                }
            }
            // A link waits in the inbox until a ledger is mounted, so a cold launch keeps it.
            .onOpenURL { url in
                if NativeSharingInvitationLink.isInvitation(url) {
                    NativeSharingLinkInbox.shared.receive(url)
                } else {
                    SystemSurfaceLinkInbox.shared.receive(url)
                }
            }
        }
        .commands { ShellCommands() }
        .backgroundTask(.appRefresh(NativeBackgroundSync.refreshIdentifier)) {
            await NativeBackgroundSync.run()
            await MainActor.run { NativeBackgroundSync.scheduleRefresh() }
        }
    }
}
