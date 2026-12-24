#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativePrivacySettings: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.applicationLockSession) private var session
        @Environment(\.locale) private var locale

        var body: some View {
            Section {
                Toggle(isOn: .init(get: { hidden }, set: { state.setAmountsHidden($0) })) {
                    Text.shell("Hide amounts")
                }.accessibilityIdentifier("shell.settings.amounts")
            } footer: {
                Text.shell("Hides amounts and the digits in names. The setting stays after the app restarts.")
                    .foregroundStyle(Lumen.secondaryInk)
            }
            if let session {
                Section {
                    Toggle(isOn: appSwitcher(session)) { Text.shell("Hide in the app switcher") }
                        .disabled(session.isAuthenticating).accessibilityIdentifier("native.settings.appSwitcher")
                    Toggle(isOn: authentication(session)) { Text.shell("Require authentication") }
                        .disabled(session.isAuthenticating).accessibilityIdentifier("native.settings.lock")
                    if session.preference.isEnabled {
                        LumenPicker(selection: timing(session)) {
                            ForEach(Self.timings, id: \.self) { timing in timingName(timing).tag(timing) }
                        } label: {
                            Text.shell("Lock after leaving the app")
                        }
                        .pickerStyle(.menu).disabled(session.isAuthenticating)
                        .accessibilityIdentifier("native.settings.lockTiming")
                        .accessibilityValue(timingName(session.preference))
                        Button {
                            session.lockNow()
                        } label: {
                            Text.shell("Lock now")
                        }
                        .buttonStyle(.actionCapsule).accessibilityIdentifier("native.settings.lockNow")
                    }
                    NativeAuthenticationStatus(status: session.status)
                        .accessibilityIdentifier("native.settings.authenticationStatus")
                } footer: {
                    Text.shell(
                        session.preference.isEnabled
                            ? "Restarting the app always locks it. System authentication restores your page and draft."
                            : "The app opens without authentication."
                    )
                    .foregroundStyle(Lumen.secondaryInk)
                    .announcesAuthenticationStatus(session.status)
                }
            }
            Section {
                NavigationLink {
                    NativePersonalFactsHub()
                } label: {
                    Text.shell("Personal facts")
                }
                .accessibilityIdentifier("native.settings.personalFacts")
            }
        }

        private static let timings: [AppLockPreference] = [
            .immediate, .afterOneMinute, .afterFiveMinutes, .afterFifteenMinutes,
        ]

        private func timingName(_ value: AppLockPreference) -> Text {
            switch value {
            case .disabled, .immediate: Text.shell("Immediately")
            case .afterOneMinute: Text.shell("After 1 minute")
            case .afterFiveMinutes: Text.shell("After 5 minutes")
            case .afterFifteenMinutes: Text.shell("After 15 minutes")
            }
        }

        private func appSwitcher(_ session: AppLockSession) -> Binding<Bool> {
            .init(
                get: { session.hidesInAppSwitcher },
                set: { hides in
                    Task {
                        _ = await session.setHidesInAppSwitcher(
                            hides, reason: Localizer(locale: locale)("Unlock Veyrandi"))
                    }
                })
        }

        private func timing(_ session: AppLockSession) -> Binding<AppLockPreference> {
            .init(
                get: { session.preference },
                set: { value in
                    Task {
                        _ = await session.setPreference(value, reason: Localizer(locale: locale)("Unlock Veyrandi"))
                    }
                })
        }

        private func authentication(_ session: AppLockSession) -> Binding<Bool> {
            .init(
                get: { session.preference.isEnabled },
                set: { enabled in
                    Task {
                        _ = await session.setPreference(
                            enabled ? .immediate : .disabled,
                            reason: Localizer(locale: locale)("Unlock Veyrandi"))
                    }
                })
        }
    }
#endif
