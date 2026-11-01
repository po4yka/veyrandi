import SwiftUI
import VeyrandiUI

@main
@MainActor
struct VeyrandiApp: App {
    var body: some Scene {
        WindowGroup {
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
    }
}
