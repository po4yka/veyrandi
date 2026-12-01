#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication

    public struct NativeAppearanceSettings: View {
        @Environment(\.nativeAppearanceSession) private var session
        @Environment(\.nativeDevicePreferences) private var preferences

        public init() {}

        public var body: some View {
            if let session {
                Section {
                    sectionContent(session)
                } header: {
                    Text.shell("Appearance").foregroundStyle(Color.primary)
                        .accessibilityIdentifier("native.settings.appearance.header")
                }
                Section {
                    LabeledContent {
                        Text.shell("Default").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("App icon")
                    }
                    .accessibilityIdentifier("native.settings.appIcon")
                } footer: {
                    Text.shell("One icon in the first release, for the default, dark, clear, and tinted looks.")
                }
            }
        }

        @ViewBuilder private func sectionContent(_ session: NativeAppearanceSession) -> some View {
            Picker(selection: mode(session)) {
                Text.shell("System setting").tag(NativeAppearanceMode.system)
                Text.shell("Light").tag(NativeAppearanceMode.light)
                Text.shell("Dark").tag(NativeAppearanceMode.dark)
            } label: {
                Text.shell("Appearance")
            }
            .pickerStyle(.menu)
            .disabled(!session.hasLoaded || session.isLoading || session.isSaving)
            .accessibilityIdentifier("native.settings.appearanceMode")
            .accessibilityValue(modeText(session.value.mode))
            Picker(selection: palette(session)) {
                ForEach(NativePalette.allCases, id: \.self) { palette in
                    Text.shell(LocalizedStringKey(palette.rawValue.capitalized)).tag(palette)
                }
            } label: {
                Text.shell("Color palette")
            }
            .pickerStyle(.menu)
            .disabled(!session.hasLoaded || session.isLoading || session.isSaving)
            .accessibilityIdentifier("native.settings.palette")
            .accessibilityValue(Text.shell(LocalizedStringKey(session.value.palette.rawValue.capitalized)))
            Toggle(isOn: haptics(session)) { Text.shell("Haptics") }
                .disabled(!session.hasLoaded || session.isLoading || session.isSaving)
                .accessibilityIdentifier("native.settings.haptics")
                .nativeResultHaptic(.success, when: session.value.haptics)
            if session.isSaving { ProgressView() }
            if session.failed {
                Text.shell(
                    session.hasLoaded
                        ? "Appearance could not be saved. Try again." : "Appearance could not be opened."
                )
                .accessibilityIdentifier("native.settings.appearanceFailure")
                Button {
                    Task { await session.retry() }
                } label: {
                    Text.shell("Retry")
                }
                .buttonStyle(.actionCapsule)
                .disabled(session.isLoading || session.isSaving)
            }
            Toggle(isOn: Bindable(preferences).tiltAndTouchEffects) { Text.shell("Tilt and touch effects") }
                .accessibilityIdentifier("native.settings.tiltAndTouch")
        }

        private func modeText(_ mode: NativeAppearanceMode) -> Text {
            switch mode {
            case .system: Text.shell("System setting")
            case .light: Text.shell("Light")
            case .dark: Text.shell("Dark")
            }
        }

        private func mode(_ session: NativeAppearanceSession) -> Binding<NativeAppearanceMode> {
            Binding(
                get: { session.value.mode },
                set: { value in Task { await session.apply(mode: value, palette: session.value.palette) } })
        }

        private func haptics(_ session: NativeAppearanceSession) -> Binding<Bool> {
            Binding(
                get: { session.value.haptics },
                set: { value in
                    Task {
                        await session.apply(mode: session.value.mode, palette: session.value.palette, haptics: value)
                    }
                })
        }

        private func palette(_ session: NativeAppearanceSession) -> Binding<NativePalette> {
            Binding(
                get: { session.value.palette },
                set: { value in Task { await session.apply(mode: session.value.mode, palette: value) } })
        }
    }
#endif
