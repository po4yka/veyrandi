#if os(iOS)
    import Foundation
    public import SwiftUI
    import UIKit
    import VeyrandiCore

    /// The active lock gate shows no destination, record, book or draft content.
    @MainActor
    public struct NativeLockView: View {
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Bindable private var session: AppLockSession

        public init(session: AppLockSession) {
            self.session = session
        }

        public var body: some View {
            GeometryReader { geometry in
                ScrollView {
                    content
                        .padding(24)
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .background { Color(uiColor: .systemBackground).ignoresSafeArea() }
            .tint(ShellTint.color(for: palette))
        }

        @ViewBuilder
        private var authenticationControl: some View {
            if session.isAuthenticating {
                ProgressView {
                    Text("Authenticating", bundle: VeyrandiTypography.localizationBundle)
                }
                Button {
                    session.cancelAuthentication()
                } label: {
                    Text("Cancel", bundle: VeyrandiTypography.localizationBundle)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .accessibilityIdentifier("native.lock.cancel")
            } else {
                Button {
                    Task {
                        await session.unlock(
                            reason: Localizer(locale: locale)("Unlock Veyrandi"))
                    }
                } label: {
                    Label {
                        Text("Unlock", bundle: VeyrandiTypography.localizationBundle)
                    } icon: {
                        Image(systemName: "lock.open")
                    }
                    .font(.headline.weight(.bold))
                    .foregroundStyle(ShellTint.ink(for: palette))
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .accessibilityIdentifier("native.lock.unlock")
            }
        }

        private var content: some View {
            VStack(spacing: 20) {
                Text(verbatim: AppIdentity.name)
                    .font(.title.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native.lock.title")
                Text("Unlock to continue", bundle: VeyrandiTypography.localizationBundle)
                    .foregroundStyle(.secondary)
                authenticationControl
                NativeAuthenticationStatus(status: session.status)
                    .multilineTextAlignment(.center)
                    .accessibilityIdentifier("native.lock.status")
            }
            .fixedSize(horizontal: false, vertical: true)
            .multilineTextAlignment(.center)
        }

    }
#endif
