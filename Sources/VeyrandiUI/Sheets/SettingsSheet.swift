#if os(iOS)
    import SwiftUI

    /// Privacy controls and accepted person preferences.
    struct SettingsSheet: View {
        @Environment(ShellState.self) private var state
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var amountsHidden

        var body: some View {
            ScrollViewReader { proxy in
                Form {
                    NativeAppearanceSettings()
                    NativeEntrySettings()
                    NativeInterfaceSettings()
                    Section {
                        Toggle(isOn: hidden) {
                            Text.shell("Hide amounts")
                        }
                        .accessibilityIdentifier("shell.settings.amounts")
                    } header: {
                        Text.shell("Privacy")
                    } footer: {
                        Text.shell("Hides amounts across the app. The setting resets when the app restarts.")
                    }
                }
                .onChange(of: locale.identifier) { proxy.scrollTo("native.settings.language", anchor: .center) }
            }
            .navigationTitle(Text.shell("Settings"))
        }

        /// A setter that toggled would flip the state when SwiftUI sets the current value again.
        private var hidden: Binding<Bool> {
            Binding(
                get: { amountsHidden },
                set: { state.setAmountsHidden($0) }
            )
        }
    }
#endif
