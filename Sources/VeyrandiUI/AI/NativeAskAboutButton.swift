#if os(iOS)
    import SwiftUI

    struct NativeAskAboutButton: View {
        let scope: ShellAIScopeRequest
        let subject: LocalizedStringKey
        @Environment(ShellState.self) private var shell

        var body: some View {
            Button {
                shell.askAbout(scope)
            } label: {
                Text.shell("Ask about this")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityHint(Text.shell(subject))
        }
    }
#endif
