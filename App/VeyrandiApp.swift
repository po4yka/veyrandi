import SwiftUI
import VeyrandiApplication
import VeyrandiUI

@main
@MainActor
struct VeyrandiApp: App {
    @UIApplicationDelegateAdaptor(VeyrandiAppDelegate.self) private var appDelegate

    init() {
        #if DEBUG
            NativeAutomationTesting.submitThenEnd()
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
    }
}
