#if DEBUG
    import CoreMotion
#endif
import SwiftUI
import VeyrandiApplication
import VeyrandiUI

@main
@MainActor
struct VeyrandiApp: App {
    @UIApplicationDelegateAdaptor(VeyrandiAppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var phase

    init() {
        NativeFailureLogSink.install()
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
                    } else if ProcessInfo.processInfo.arguments.contains("-lumen-lab") {
                        LumenLabGallery(motion: LumenLabDeviceMotion.motion)
                    } else if ProcessInfo.processInfo.arguments.contains("-show-light-optics") {
                        LumenOpticsGallery(motion: NativeLightOpticsMotion())
                    } else if ProcessInfo.processInfo.arguments.contains("-show-root-header") {
                        RootHeaderGallery()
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
                    Task {
                        await NativeBackgroundSync.scheduleRefresh()
                        await NativeAutomaticBackupComposition.schedule()
                    }
                }
            }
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
            await NativeBackgroundSync.scheduleRefresh()
        }
        .backgroundTask(.processingTask(NativeAutomaticBackupComposition.taskIdentifier)) {
            await NativeAutomaticBackupComposition.runIfDue()
            await NativeAutomaticBackupComposition.schedule()
        }
    }
}

#if DEBUG
    @MainActor
    enum LumenLabDeviceMotion {
        private static let manager = CMMotionManager()

        static var motion: LumenLabMotion {
            LumenLabMotion(
                start: { receive in
                    guard manager.isDeviceMotionAvailable else { return false }
                    manager.deviceMotionUpdateInterval = 1.0 / 60.0
                    manager.startDeviceMotionUpdates(to: .main) { motion, _ in
                        guard let roll = motion?.attitude.roll else { return }
                        MainActor.assumeIsolated { receive(roll) }
                    }
                    return true
                },
                stop: { manager.stopDeviceMotionUpdates() })
        }
    }
#endif
