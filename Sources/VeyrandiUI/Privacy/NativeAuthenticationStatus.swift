#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAuthenticationStatus: View {
        let status: DeviceAuthenticationResult?

        var body: some View {
            if let key = Self.message(for: status) {
                Text(LocalizedStringKey(key), bundle: Bundle.veyrandiUI)
                    .font(Font.allo(.body))
                    .foregroundStyle(Lumen.secondaryInk)
            }
        }

        static func message(for status: DeviceAuthenticationResult?) -> String? {
            switch status {
            case .cancelled: "Authentication cancelled"
            case .unavailable: "Device authentication is unavailable. Set up a device passcode in Settings."
            case .failed: "Authentication failed. Try again."
            case .authenticated, nil: nil
            }
        }
    }

    extension View {
        func announcesAuthenticationStatus(_ status: DeviceAuthenticationResult?) -> some View {
            modifier(NativeAuthenticationStatusAnnouncement(status: status))
        }
    }

    private struct NativeAuthenticationStatusAnnouncement: ViewModifier {
        @Environment(\.locale) private var locale
        let status: DeviceAuthenticationResult?

        func body(content: Content) -> some View {
            content.onChange(of: status) {
                guard let key = NativeAuthenticationStatus.message(for: status) else { return }
                AccessibilityNotification.Announcement(Localizer(locale: locale)(String.LocalizationValue(key))).post()
            }
        }
    }
#endif
