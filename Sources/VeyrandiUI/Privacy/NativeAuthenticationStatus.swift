#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// Generic authentication feedback contains no private destination or draft information.
    struct NativeAuthenticationStatus: View {
        let status: DeviceAuthenticationResult?

        var body: some View {
            switch status {
            case .cancelled:
                message("Authentication cancelled")
            case .unavailable:
                message("Device authentication is unavailable. Set up a device passcode in Settings.")
            case .failed:
                message("Authentication failed. Try again.")
            case .authenticated, nil:
                EmptyView()
            }
        }

        private func message(_ text: LocalizedStringKey) -> some View {
            Text(text, bundle: VeyrandiTypography.localizationBundle)
                .font(.body)
                .foregroundStyle(.secondary)
        }
    }
#endif
