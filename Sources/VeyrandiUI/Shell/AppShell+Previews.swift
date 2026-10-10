#if os(iOS)
    import SwiftUI

    #Preview("Shell") {
        AppShell(state: ShellState(space: ShellSpace(name: "Personal")))
    }

    #Preview("Settings with amounts hidden") {
        let state = ShellState(space: ShellSpace(name: "Personal"))
        state.setAmountsHidden(true)
        return SheetScaffold { SettingsSheet() }
            .shellEnvironment(state)
    }

    #Preview("Privacy cover") {
        PrivacyCover()
    }
#endif
