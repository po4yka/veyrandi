import SwiftUI
import VeyrandiApplication
import VeyrandiPresentation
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
                    if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil {
                        Color.clear
                    } else if ProcessInfo.processInfo.arguments.contains("-show-thinking-orbs") {
                        ThinkingOrbGallery()
                    } else if ProcessInfo.processInfo.arguments.contains("-show-setup-variants") {
                        NativeSetupVariants()
                    } else if ProcessInfo.processInfo.arguments.contains("-show-setup-journey") {
                        NativeSetupJourney()
                    } else if ProcessInfo.processInfo.arguments.contains("-lumen-lab") {
                        LumenLabGallery(motion: NativeLightOpticsMotion.shared)
                    } else if ProcessInfo.processInfo.arguments.contains("-show-light-optics") {
                        LumenOpticsGallery(motion: NativeLightOpticsMotion.shared)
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
            .font(Font.allo(.body))
            .onChange(of: phase) { _, phase in
                if phase == .background {
                    Task {
                        await NativeBackgroundSync.scheduleRefresh()
                        await NativeAutomaticBackupComposition.schedule()
                    }
                }
            }
            .onOpenURL { SystemSurfaceLinkInbox.shared.receive($0) }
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
