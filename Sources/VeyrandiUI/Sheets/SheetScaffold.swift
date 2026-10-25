#if os(iOS)
    import SwiftUI

    /// The frame of every sheet: a navigation stack with an inline title and the system Close control.
    ///
    /// The close role gives the system glyph, the system accessibility label, and its localization. The body sets
    /// its own title. The scene-local privacy window of AppShell covers this native presentation.
    struct SheetScaffold<Content: View>: View {
        @Environment(\.dismiss) private var dismiss
        private let content: Content

        init(@ViewBuilder content: () -> Content) {
            self.content = content()
        }

        var body: some View {
            NavigationStack {
                content
                    .toolbarTitleDisplayMode(.inline)
                    .settingsSheetClose()
            }
            .environment(\.settingsSheetDismiss, dismiss)
        }
    }
    extension EnvironmentValues {
        @Entry var settingsSheetDismiss: DismissAction?
    }

    extension View {
        func settingsSheetClose() -> some View { modifier(SettingsSheetClose()) }
    }

    private struct SettingsSheetClose: ViewModifier {
        @Environment(\.settingsSheetDismiss) private var dismiss
        func body(content: Content) -> some View {
            content.toolbar {
                if let dismiss {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .close) { dismiss() }
                            .accessibilityIdentifier("shell.sheet.close")
                    }
                }
            }
        }
    }

#endif
