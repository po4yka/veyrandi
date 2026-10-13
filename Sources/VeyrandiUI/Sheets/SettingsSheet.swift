#if os(iOS)
    import SwiftUI

    /// The body of the Settings sheet. Its only row is the Hide amounts switch, because a row is present only when
    /// it works. The switch reads the environment value and writes through `setAmountsHidden(_:)`.
    struct SettingsSheet: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var amountsHidden

        var body: some View {
            Form {
                NativeAppearanceSettings()
                NativeEntrySettings()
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
