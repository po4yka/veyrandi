#if os(iOS)
    public import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    struct NativePrivacyPresentation {
        var appearance: NativeAppearanceMode = .system
        var palette: NativePalette = .slate
        var locale: Locale = .current
        var layoutDirection: LayoutDirection = .leftToRight
    }

    private struct ApplicationLockSessionKey: EnvironmentKey {
        static let defaultValue: AppLockSession? = nil
    }

    extension EnvironmentValues {
        var applicationLockSession: AppLockSession? {
            get { self[ApplicationLockSessionKey.self] }
            set { self[ApplicationLockSessionKey.self] = newValue }
        }
    }

    struct PrivacyCover: View {
        var body: some View {
            Text(verbatim: AppIdentity.name)
                .font(Font.allo(.body, weight: .medium))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
                .accessibilityIdentifier("shell.privacy.cover")
        }
    }

    struct NativePrivacyGate: View {
        let lockSession: AppLockSession?
        let isActive: Bool
        let presentation: NativePrivacyPresentation

        var body: some View {
            Group {
                if isActive, let lockSession, lockSession.isLocked {
                    NativeLockView(session: lockSession)
                } else {
                    PrivacyCover()
                }
            }
            .environment(\.nativePalette, presentation.palette)
            .environment(\.locale, presentation.locale)
            .environment(\.layoutDirection, presentation.layoutDirection)
            .tint(ShellTint.color(for: presentation.palette))
        }
    }

    private struct PrivacyCoverModifier: ViewModifier {
        let state: ShellState
        let isBookOpen: Bool
        @Environment(\.applicationLockSession) private var lockSession
        @Environment(\.nativeAppearanceMode) private var appearance
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(\.layoutDirection) private var layoutDirection
        func body(content: Content) -> some View {
            content.frostOnUnlock(locked: lockSession?.isLocked == true).background {
                PrivacyWindowAnchor(
                    state: state, amountsHidden: state.amountsHidden, isBookOpen: isBookOpen,
                    lockSession: lockSession, lockCovered: lockSession?.shouldCover == true,
                    presentation: NativePrivacyPresentation(
                        appearance: appearance, palette: palette, locale: locale, layoutDirection: layoutDirection)
                )
                .accessibilityHidden(true)
            }
        }
    }

    extension View {
        public func applicationLock(_ session: AppLockSession) -> some View {
            environment(\.applicationLockSession, session)
        }

        public func privacyCover(state: ShellState, isBookOpen: Bool = true) -> some View {
            modifier(PrivacyCoverModifier(state: state, isBookOpen: isBookOpen))
        }
    }
#endif
