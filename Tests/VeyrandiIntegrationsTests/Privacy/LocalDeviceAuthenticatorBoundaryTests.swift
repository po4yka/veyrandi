#if canImport(LocalAuthentication)
    import Testing
    import VeyrandiApplication
    import VeyrandiIntegrations

    /// Only the checks before the system prompt run here; a test never asks the host owner to authenticate.
    @MainActor
    struct LocalDeviceAuthenticatorBoundaryTests {
        @Test func readingTheMethodShowsNoPrompt() {
            let authenticator = LocalDeviceAuthenticator()
            #expect([.faceID, .touchID, .passcode].contains(authenticator.method))
        }

        @Test(arguments: ["", "   ", "\n\t "])
        func blankReasonFailsWithoutAPrompt(reason: String) async {
            let authenticator = LocalDeviceAuthenticator()
            #expect(await authenticator.authenticate(reason: reason) == .failed)
        }
    }
#endif
