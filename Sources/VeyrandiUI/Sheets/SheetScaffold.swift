#if os(iOS)
    import SwiftUI

    struct SheetScaffold<Content: View>: View {
        @Environment(\.dismiss) private var dismiss
        @Environment(\.layoutDirection) private var layoutDirection
        @Environment(\.horizontalSizeClass) private var widthClass
        private let content: Content

        init(@ViewBuilder content: () -> Content) {
            self.content = content()
        }

        var body: some View {
            NavigationSplitView(columnVisibility: .constant(.all)) {
                content
                    .toolbarTitleDisplayMode(.inline)
                    .modifier(SettingsSheetClose(inSidebar: true))
                    .navigationSplitViewColumnWidth(min: 320, ideal: 400, max: 440)
                    .toolbar(removing: .sidebarToggle)
            } detail: {
                NavigationStack {
                    SettingsChoice().settingsSheetClose()
                }
            }
            .navigationSplitViewStyle(.balanced)
            .id(layoutDirection)
            .environment(\.settingsSheetDismiss, dismiss)
            .environment(\.settingsPageBeside, widthClass == .regular)
        }
    }
    extension EnvironmentValues {
        @Entry var settingsSheetDismiss: DismissAction?
        @Entry var settingsPageBeside = false
    }

    extension View {
        func settingsSheetClose() -> some View { modifier(SettingsSheetClose()) }
    }

    private struct SettingsSheetClose: ViewModifier {
        var inSidebar = false
        @Environment(\.settingsSheetDismiss) private var dismiss
        @Environment(\.settingsPageBeside) private var pageBeside
        func body(content: Content) -> some View {
            content.toolbar {
                if let dismiss, !(inSidebar && pageBeside) {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(role: .close) { dismiss() }
                            .accessibilityIdentifier("shell.sheet.close")
                    }
                }
            }
        }
    }

    private struct SettingsChoice: View {
        var body: some View {
            ContentUnavailableView {
                Label {
                    Text.shell("Choose a setting")
                } icon: {
                    Image(systemName: "gearshape")
                }
            }
            .accessibilityIdentifier("native.settings.choice")
            .lumenPage()
        }
    }
#endif
