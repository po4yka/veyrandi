#if os(iOS)
    public import SwiftUI
    import VeyrandiApplication

    public struct NativeAppearanceSettings: View {
        @Environment(\.nativeAppearanceSession) private var session
        @Environment(\.nativeDevicePreferences) private var preferences
        @Environment(\.nativeAppIconSession) private var icons
        @Environment(\.locale) private var locale

        public init() {}

        public var body: some View {
            if let session {
                Section {
                    sectionContent(session)
                } header: {
                    Text.shell("Appearance").foregroundStyle(Color.primary)
                        .accessibilityIdentifier("native.settings.appearance.header")
                }
            }
            if let icons {
                Section {
                    ForEach(NativeAppIcon.allCases, id: \.self) { icon in iconRow(icon, icons) }
                    if icons.failed {
                        Text.shell("The app icon did not change. Try again.")
                            .accessibilityIdentifier("native.settings.appIconFailure")
                    }
                } header: {
                    Text.shell("App icon").foregroundStyle(Color.primary)
                }
            }
        }

        private func iconRow(_ icon: NativeAppIcon, _ icons: NativeAppIconSession) -> some View {
            let selected = icons.icon == icon
            return Button {
                Task {
                    await icons.select(icon)
                    guard icons.failed else { return }
                    let text = Localizer(locale: locale)("The app icon did not change. Try again.")
                    AccessibilityNotification.Announcement(text).post()
                }
            } label: {
                HStack(spacing: 12) {
                    Image(icon.preview, bundle: VeyrandiTypography.localizationBundle).accessibilityHidden(true)
                    Text.shell(icon.name).foregroundStyle(Color.primary)
                    Spacer()
                    if selected { Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true) }
                }
            }
            .disabled(icons.isChanging)
            .accessibilityAddTraits(selected ? .isSelected : [])
            .accessibilityIdentifier("native.settings.appIcon.\(icon.rawValue)")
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

    private extension NativeAppIcon {
        var name: LocalizedStringKey {
            switch self {
            case .dollarSign: "Dollar sign"
            case .noSign: "No sign"
            case .spindle: "Spindle"
            }
        }

        var preview: String {
            switch self {
            case .dollarSign: "AppIconDollarSign"
            case .noSign: "AppIconNoSign"
            case .spindle: "AppIconSpindle"
            }
        }
    }
#endif
