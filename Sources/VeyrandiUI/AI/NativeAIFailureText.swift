#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeAIFailureText: View {
        let failure: NativeAIFailure

        var body: some View {
            Text.shell(Self.message(failure)).accessibilityIdentifier("native.ai.failure")
        }

        static func message(_ failure: NativeAIFailure) -> LocalizedStringKey {
            messages[failure] ?? "The request did not finish. Try again."
        }

        private static var messages: [NativeAIFailure: LocalizedStringKey] {
            [
                .missingKey: "Add a key first.",
                .limitUnchecked: "Choose a model with a known price to use your monthly limit.",
                .keyProviderMismatch: "This key belongs to another provider. Check the selected provider.",
                .keyRejected: "The provider did not accept the key. Check it and try again.",
                .permissionDenied: "The provider did not accept the key. Check it and try again.",
                .creditExhausted: "The credit of this account is used up. Add credit with the provider.",
                .spendLimit: "The spend limit of this account is reached. Change it with the provider.",
                .rateLimited: "The provider is busy. Try again in a minute.",
                .overloaded: "The provider is busy. Try again in a minute.",
                .timedOut: "The provider did not answer. Check the connection and try again.",
                .offline: "The provider did not answer. Check the connection and try again.",
                .connectionLost: "The provider did not answer. Check the connection and try again.",
                .incompleteCatalog: "The model list is incomplete. Refresh the list to try again.",
                .modelUnavailable: "This model is not available to your account. Choose another model.",
                .noPermittedEndpoint: "No endpoint that keeps no data can run this model now. Choose another model.",
                .signInFailed: "Sign-in did not finish. Paste a key instead.",
                .keyStoreUnavailable: "The Keychain could not be opened. Unlock the iPhone and try again.",
            ]
        }
    }
#endif
