#if os(iOS)
    import Foundation
    public import SwiftUI
    import UIKit
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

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
                    Text("Authenticating", bundle: Bundle.veyrandiUI)
                }
                Button {
                    session.cancelAuthentication()
                } label: {
                    Text("Cancel", bundle: Bundle.veyrandiUI)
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
                    .font(Font.allo(.body, weight: .medium))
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
            case .faceID: Text("Unlock with Face ID", bundle: Bundle.veyrandiUI)
            case .touchID: Text("Unlock with Touch ID", bundle: Bundle.veyrandiUI)
            case .passcode: Text("Unlock", bundle: Bundle.veyrandiUI)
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
                    .font(Font.allo(.body, weight: .medium))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("native.lock.title")
                Text("Unlock to continue", bundle: Bundle.veyrandiUI)
                    .foregroundStyle(Lumen.secondaryInk)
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
