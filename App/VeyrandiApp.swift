import SwiftUI
import VeyrandiUI

@main
@MainActor
struct VeyrandiApp: App {
    @State private var state = ShellState(space: .personal(locale: .current))

    var body: some Scene {
        WindowGroup {
            #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-show-thinking-orbs") {
                    ThinkingOrbGallery()
                } else {
                    AppShell(state: state)
                }
            #else
                AppShell(state: state)
            #endif
        }
    }
}
