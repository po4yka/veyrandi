import SwiftUI
import VeyrandiUI

@main
@MainActor
struct VeyrandiApp: App {
    @State private var state = ShellState(space: .personal(locale: .current))

    var body: some Scene {
        WindowGroup {
            AppShell(state: state)
        }
    }
}
