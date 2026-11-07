#if os(iOS)
    import Foundation
    public import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore

    /// The active lock gate shows no destination, record, book or draft content.
    @MainActor
    public struct NativeLockView: View {
        @Environment(\.nativePalette) private var palette
        @Environment(\.locale) private var locale
        @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
                    // An accessibility size wraps the name to several lines: the icon takes no width,
                    // and no capsule clips it.
                    Group {
                        if dynamicTypeSize.isAccessibilitySize {
                            unlockTitle
                        } else {
                            Label {
                                unlockTitle
                            } icon: {
                                Image(systemName: unlockSymbol)
                            }
                        }
                    }
                    .font(.headline.weight(.bold))
                    .foregroundStyle(ShellTint.ink(for: palette))
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(dynamicTypeSize.isAccessibilitySize ? .roundedRectangle(radius: 20) : .capsule)
                .controlSize(.large)
                .accessibilityIdentifier("native.lock.unlock")
            }
        }

        private var unlockTitle: Text {
            switch session.authenticationMethod {
            case .faceID: Text("Unlock with Face ID", bundle: VeyrandiTypography.localizationBundle)
            case .touchID: Text("Unlock with Touch ID", bundle: VeyrandiTypography.localizationBundle)
            case .passcode: Text("Unlock", bundle: VeyrandiTypography.localizationBundle)
            }
        }

        private var unlockSymbol: String {
            switch session.authenticationMethod {
            case .faceID: "faceid"
            case .touchID: "touchid"
            case .passcode: "lock.open"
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
            .announcesAuthenticationStatus(session.status)
        }

    }
#endif
