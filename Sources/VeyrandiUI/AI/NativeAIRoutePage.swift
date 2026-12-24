#if os(iOS)
    import AuthenticationServices
    public import SwiftUI
    public import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAIRoutePage: View {
        let session: NativeAISettingsSession
        let provider: NativeAIProvider
        @Environment(\.amountsHidden) var hidden
        @Environment(\.webAuthenticationSession) var webAuthentication
        @State var key = ""
        @State var replacing = false
        @State var askRemove = false
        @State private var removing = false

        var credential: NativeAICredentialStatus? { session.preferences.credentials[provider] }
        var working: Bool { session.busy != nil }

        var body: some View {
            LumenForm {
                keySection
                if credential != nil { modelSection }
                usageSection
                NativeAIRecipientSection(provider: provider, model: session.preferences.models[provider])
                useSection
            }
            .navigationTitle(Text(verbatim: provider.name))
            .toolbarTitleDisplayMode(.inline)
            .task {
                await session.refreshUsage(provider)
                await session.refreshAccount(provider)
            }
            .confirmationDialog(
                Text.shell("Remove the key from this device?"), isPresented: $askRemove, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task {
                        removing = true
                        await session.removeKey(provider)
                        removing = false
                    }
                } label: {
                    Text.shell("Remove the key")
                }
            } message: {
                Text.shell("The provider keeps the key until you revoke it in your account.")
            }
            .accessibilityIdentifier("native.ai.page.\(provider.rawValue)")
        }

        @ViewBuilder var keySection: some View {
            Section {
                if let credential, !replacing { storedKey(credential) } else { keyEntry }
            } header: {
                Text.shell("Your key")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("The key stays in the Keychain of this device and does not sync.")
                    Text.shell("Veyrandi never shows it again, logs it, or puts it in a backup.")
                    if provider == .openRouter {
                        Text.shell("Before each request, Veyrandi reads the usage of this key from OpenRouter.")
                    }
                    if let failure = session.failure { NativeAIFailureText(failure: failure) }
                }
            }
        }

        @ViewBuilder func storedKey(_ credential: NativeAICredentialStatus) -> some View {
            LabeledContent {
                Text(verbatim: hidden ? "••••" : "••••" + credential.suffix).monospaced().foregroundStyle(
                    Lumen.secondaryInk)
            } label: {
                Text.shell(credential.origin == .signIn ? "Signed in" : "API key")
            }
            .accessibilityIdentifier("native.ai.key.stored")
            LabeledContent {
                Text(credential.validatedAt, format: .dateTime.year().month().day().hour().minute()).foregroundStyle(
                    Lumen.secondaryInk)
            } label: {
                Text.shell("Key checked")
            }
            .accessibilityIdentifier("native.ai.key.checked")
            if let account = session.accounts[provider], let remaining = account.remainingUSD {
                LabeledContent {
                    Text(verbatim: hidden ? "••••" : "$" + remaining).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Credit left on this key")
                }
            } else if provider == .openRouter, session.busy == provider, session.accounts[provider] == nil {
                LabeledContent {
                    Text(verbatim: "$000")
                } label: {
                    Text.shell("Credit left on this key")
                }
                .lumenPlaceholder()
                .lumenHold()
            }
            Button {
                replacing = true
            } label: {
                Text.shell("Replace the key")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.ai.key.replace")
            Button(role: .destructive) {
                askRemove = true
            } label: {
                Text.shell("Remove the key").lumenWorking(removing)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.ai.key.remove")
        }

        @ViewBuilder var keyEntry: some View {
            SecureField(text: $key, prompt: Text.shell("Paste your API key").foregroundStyle(Lumen.secondaryInk)) {
                Text.shell("API key")
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .textContentType(.password)
            .accessibilityIdentifier("native.ai.key.field")
            Text.shell("This key will be sent to \(provider.apiHost) for verification.")
                .font(Font.allo(.footnote))
                .accessibilityIdentifier("native.ai.key.destination")
            LumenWorkButton {
                if await session.connect(key: key, provider: provider) { key = ""; replacing = false }
            } label: {
                Text.shell("Check and save the key")
            }
            .buttonStyle(.actionCapsule)
            .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || working)
            .accessibilityIdentifier("native.ai.key.save")
            if replacing {
                Button {
                    replacing = false; key = ""
                } label: {
                    Text.shell("Keep the current key")
                }
                .buttonStyle(.actionCapsule)
            }
            if let page = provider.keyPage { NativeAIKeyPageLink(page: page, provider: provider) }
            if provider == .openRouter { signIn }
        }

        var signIn: some View {
            LumenWorkButton {
                await signInWithOpenRouter()
            } label: {
                Label {
                    Text.shell("Sign in with OpenRouter")
                } icon: {
                    Image(systemName: "person.badge.key")
                }
            }
            .disabled(working)
            .accessibilityIdentifier("native.ai.signin")
        }

        var modelSection: some View {
            Section {
                NavigationLink {
                    NativeAIModelPicker(session: session, provider: provider)
                } label: {
                    LabeledContent {
                        Text(verbatim: session.preferences.models[provider] ?? "").foregroundStyle(Lumen.secondaryInk)
                    } label: {
                        Text.shell("Model")
                    }
                }
                .accessibilityIdentifier("native.ai.model")
            } footer: {
                if session.preferences.models[provider] == nil {
                    Text.shell("Choose a model to use this provider.")
                } else if session.blocker(provider) == .modelUnavailable {
                    Text.shell("This model is no longer in the list of the provider. Choose another model.")
                        .accessibilityIdentifier("native.ai.model.retired")
                }
            }
        }

        var usageSection: some View {
            Section {
                if let total = session.totals[provider] {
                    NativeAIUsageTotalText(total: total)
                } else {
                    Text.shell("No requests this month.").foregroundStyle(Lumen.secondaryInk)
                }
            } header: {
                Text.shell("This month on this device")
            } footer: {
                Text.shell("Charges use reported tokens and dated prices. Your provider account has the exact charge.")
            }
        }
    }

    extension NativeAIRoutePage {
        var useSection: some View {
            Section {
                if session.preferences.route == .cloud(provider) {
                    Label {
                        Text.shell("In use for AI analysis")
                    } icon: {
                        Image(systemName: "checkmark.circle")
                    }
                    .accessibilityIdentifier("native.ai.inUse")
                } else {
                    Button {
                        Task { await session.use(.cloud(provider)) }
                    } label: {
                        Text.shell("Use \(provider.name)")
                    }
                    .buttonStyle(.actionCapsule)
                    .disabled(session.blocker(provider) != nil || working)
                    .accessibilityIdentifier("native.ai.use")
                }
            } footer: {
                switch session.blocker(provider) {
                case .missingKey: Text.shell("Add a key to use this provider.")
                case .modelUnavailable: Text.shell("Choose a model to use this provider.")
                case .limitUnchecked: NativeAIFailureText(failure: .limitUnchecked)
                default: Text.shell("You pay the provider with your own account.")
                }
            }
        }
    }

    extension NativeAIRoutePage {
        fileprivate func signInWithOpenRouter() async {
            let url = session.beginOpenRouterSignIn()
            do {
                let callback = try await webAuthentication.authenticate(
                    using: url, callback: .customScheme(NativeOpenRouterSignIn.callbackScheme),
                    preferredBrowserSession: .ephemeral, additionalHeaderFields: [:])
                await session.finishOpenRouterSignIn(callback: callback)
            } catch {
                session.failOpenRouterSignIn()
            }
        }
    }

    struct NativeAIKeyPageLink: View {
        let page: URL
        let provider: NativeAIProvider

        var body: some View {
            Link(destination: page) {
                Label {
                    Text.shell("Get a key from \(provider.name)")
                } icon: {
                    Image(systemName: "arrow.up.forward")
                }
            }
            .accessibilityIdentifier("native.ai.key.get")
        }
    }
#endif
