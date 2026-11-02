#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativePrivacySettings: View {
        @Environment(ShellState.self) private var state
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.applicationLockSession) private var session
        @Environment(\.locale) private var locale
        @Environment(\.nativeSystemSurfaceSession) private var surfaces

        var body: some View {
            Section {
                Toggle(isOn: .init(get: { hidden }, set: { state.setAmountsHidden($0) })) {
                    Text.shell("Hide amounts")
                }.accessibilityIdentifier("shell.settings.amounts")
                if let session {
                    Toggle(isOn: authentication(session)) { Text.shell("Require authentication") }
                        .disabled(session.isAuthenticating).accessibilityIdentifier("native.settings.lock")
                    if session.preference == .immediate {
                        Button {
                            session.lockNow()
                        } label: {
                            Text.shell("Lock now")
                        }
                        .buttonStyle(.actionCapsule).accessibilityIdentifier("native.settings.lockNow")
                    }
                    Text.shell("Locks when you leave the app. System authentication restores your page and draft.")
                        .font(.footnote).foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
                    NativeAuthenticationStatus(status: session.status)
                        .accessibilityIdentifier("native.settings.authenticationStatus")
                }
            } footer: {
                Text.shell("Hides amounts across the app. The setting resets when the app restarts.")
                    .foregroundStyle(Color("ShellSecondaryLabel", bundle: .module))
            }
            if let surfaces { NativeLockScreenOutputSettings(session: surfaces) }
        }

        private func authentication(_ session: AppLockSession) -> Binding<Bool> {
            .init(
                get: { session.preference == .immediate },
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
