#if os(iOS)
    import SwiftUI

    struct SheetScaffold<Content: View>: View {
        @Environment(\.dismiss) private var dismiss
        @Environment(\.layoutDirection) private var layoutDirection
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
            .id(layoutDirection)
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
