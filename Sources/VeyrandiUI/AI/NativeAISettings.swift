#if os(iOS)
    import AuthenticationServices
    public import SwiftUI
    public import VeyrandiApplication

    extension EnvironmentValues {
        @Entry public var nativeAISettingsSession: NativeAISettingsSession?
    }

    extension View {
        public func nativeAISettings(_ session: NativeAISettingsSession?) -> some View {
            environment(\.nativeAISettingsSession, session)
        }
    }

    struct NativeAISettings: View {
        @Environment(\.nativeAISettingsSession) private var session

        var body: some View {
            if let session {
                content(session).task { await session.load() }
            } else {
                Text.shell("AI settings could not be opened.").lumenOpenRows()
            }
        }

        @ViewBuilder private func content(_ session: NativeAISettingsSession) -> some View {
            Section {
                routeRow(session, .off, title: "Off", detail: "Ask AI and cloud analysis are off.")
                routeRow(session, .onDevice, title: "On this iPhone", detail: "Nothing leaves this iPhone.")
                ForEach(NativeAIProvider.allCases, id: \.self) { provider in
                    NavigationLink {
                        if provider == .chatGPTPlan {
                            ChatGPTPlanPage(session: session)
                        } else {
                            NativeAIRoutePage(session: session, provider: provider)
                        }
                    } label: {
                        NativeAIRouteLabel(provider: provider, active: session.preferences.route == .cloud(provider))
                    }
                    .accessibilityIdentifier("native.ai.route.\(provider.rawValue)")
                }
            } header: {
                Text.shell("Analysis route")
            } footer: {
                Text.shell("Veyrandi never switches routes by itself. A change applies to the next request.")
            }
            NativeAIUnavailableRoutes()
            NativeAIPlanSection(session: session)
            Section {
                Toggle(
                    isOn: Binding(
                        get: { session.preferences.reviewsBeforeSending },
                        set: { value in Task { await session.setReviewsBeforeSending(value) } })
                ) {
                    Text.shell("Review the data to send")
                }
                .accessibilityIdentifier("native.ai.review")
            } header: {
                Text.shell("Before each request")
            } footer: {
                Text.shell(
                    """
                    Shows what goes to the provider before each cloud request from Ask AI and AI-assisted entry. \
                    When it is off, Ask AI shows it again only after the route, key, scope or prices change.
                    """)
            }
            Section {
                NavigationLink(destination: NativeAnalysisRunsPage()) { Text.shell("Analysis runs") }
                    .accessibilityIdentifier("native.ai.runs")
            } header: {
                Text.shell("History")
            }
            if session.storeUnavailable {
                Text.shell("AI settings could not be saved. Try again.").foregroundStyle(Lumen.secondaryInk)
            }
        }

        private func routeRow(
            _ session: NativeAISettingsSession, _ route: NativeAIRoute, title: LocalizedStringKey,
            detail: LocalizedStringKey
        ) -> some View {
            Button {
                Task { await session.use(route) }
            } label: {
                HStack {
                    if route == .onDevice { ThinkingOrbMark() }
                    VStack(alignment: .leading, spacing: 2) {
                        Text.shell(title).foregroundStyle(Color.primary)
                        Text.shell(detail).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                    }
                    Spacer()
                    if session.preferences.route == route {
                        Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true)
                    }
                }
            }
            .accessibilityAddTraits(session.preferences.route == route ? .isSelected : [])
            .accessibilityIdentifier(route == .off ? "native.ai.route.off" : "native.ai.route.device")
        }
    }

    struct NativeAIPlanSection: View {
        let session: NativeAISettingsSession
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Section {
                NavigationLink {
                    NativeAIReviewsPage(session: session)
                } label: {
                    Text.shell("Periodic reviews")
                }
                .accessibilityIdentifier("native.ai.reviews")
                NavigationLink {
                    NativeAILimitPage(session: session)
                } label: {
                    LabeledContent {
                        if let limit = session.preferences.monthlyLimitUSD {
                            Text(verbatim: NativeAIDollars(hidden: hidden, locale: locale)(limit))
                        } else {
                            Text.shell("No limit")
                        }
                    } label: {
                        Text.shell("Monthly limit")
                    }
                }
                .accessibilityIdentifier("native.ai.limit")
            }
        }
    }

    struct NativeAIUnavailableRoutes: View {
        var body: some View {
            Section {
                row("Apple Private Cloud Compute", "Needs an Apple entitlement for this app and iOS 27.", id: "pcc")
                row(
                    "Anthropic, paid by Veyrandi", "Needs a registered App Attest workspace that Veyrandi pays for.",
                    id: "appAttest")
            } header: {
                Text.shell("Not available yet")
            } footer: {
                Text.shell("These routes stay off until their registration is complete.")
            }
        }

        private func row(_ title: LocalizedStringKey, _ reason: LocalizedStringKey, id: String) -> some View {
            VStack(alignment: .leading, spacing: 2) {
                Text.shell(title).foregroundStyle(Lumen.secondaryInk)
                Text.shell(reason).font(.footnote).foregroundStyle(Lumen.secondaryInk)
            }
            .accessibilityElement(children: .combine)
            .accessibilityHint(Text.shell("Not available"))
            .accessibilityIdentifier("native.ai.unavailable.\(id)")
        }
    }

    struct NativeAIRouteLabel: View {
        let provider: NativeAIProvider
        let active: Bool

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: provider.name)
                    Text(facts).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
                Spacer()
                if active { Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true) }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(active ? .isSelected : [])
        }

        private var facts: LocalizedStringKey {
            switch provider {
            case .chatGPTPlan: "Recipient: OpenAI · Paid by: your ChatGPT plan"
            case .openAI: "Recipient: OpenAI · Paid by: your API account"
            case .anthropic: "Recipient: Anthropic · Paid by: your API account"
            case .openRouter: "Recipient: OpenRouter and the model provider · Paid by: your OpenRouter account"
            }
        }
    }

    struct NativeAIRoutePage: View {
        let session: NativeAISettingsSession
        let provider: NativeAIProvider
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.webAuthenticationSession) private var webAuthentication
        @State private var key = ""
        @State private var replacing = false
        @State private var askRemove = false

        private var credential: NativeAICredentialStatus? { session.preferences.credentials[provider] }
        private var working: Bool { session.busy != nil }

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
                Text.shell("Remove the key from this iPhone?"), isPresented: $askRemove, titleVisibility: .visible
            ) {
                Button(role: .destructive) {
                    Task { await session.removeKey(provider) }
                } label: {
                    Text.shell("Remove the key")
                }
            } message: {
                Text.shell("The provider keeps the key until you revoke it in your account.")
            }
            .accessibilityIdentifier("native.ai.page.\(provider.rawValue)")
        }

        @ViewBuilder private var keySection: some View {
            Section {
                if let credential, !replacing { storedKey(credential) } else { keyEntry }
                if session.busy == provider { ProgressView() }
            } header: {
                Text.shell("Your key")
            } footer: {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell("The key stays in the Keychain of this iPhone and does not sync.")
                    Text.shell("Veyrandi never shows it again, logs it, or puts it in a backup.")
                    if provider == .openRouter {
                        Text.shell("Before each request, Veyrandi reads the usage of this key from OpenRouter.")
                    }
                    if let failure = session.failure { NativeAIFailureText(failure: failure) }
                }
            }
        }

        @ViewBuilder private func storedKey(_ credential: NativeAICredentialStatus) -> some View {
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
            }
            Button {
                replacing = true
            } label: {
                Text.shell("Replace the key")
            }
            .accessibilityIdentifier("native.ai.key.replace")
            Button(role: .destructive) {
                askRemove = true
            } label: {
                Text.shell("Remove the key")
            }
            .accessibilityIdentifier("native.ai.key.remove")
        }

        @ViewBuilder private var keyEntry: some View {
            SecureField(text: $key, prompt: Text.shell("Paste your API key")) {
                Text.shell("API key")
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .textContentType(.password)
            .accessibilityIdentifier("native.ai.key.field")
            Text.shell("This key will be sent to \(provider.apiHost) for verification.")
                .font(.footnote)
                .accessibilityIdentifier("native.ai.key.destination")
            Button {
                Task {
                    if await session.connect(key: key, provider: provider) { key = ""; replacing = false }
                }
            } label: {
                Text.shell("Check and save the key")
            }
            .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || working)
            .accessibilityIdentifier("native.ai.key.save")
            if replacing {
                Button {
                    replacing = false; key = ""
                } label: {
                    Text.shell("Keep the current key")
                }
            }
            if provider == .openRouter { signIn }
        }

        private var signIn: some View {
            Button {
                Task {
                    let url = session.beginOpenRouterSignIn()
                    let callback = try? await webAuthentication.authenticate(
                        using: url, callback: .customScheme(NativeOpenRouterSignIn.callbackScheme),
                        preferredBrowserSession: .ephemeral, additionalHeaderFields: [:])
                    await session.finishOpenRouterSignIn(callback: callback)
                }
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

        private var modelSection: some View {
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

        private var usageSection: some View {
            Section {
                if let total = session.totals[provider] {
                    NativeAIUsageTotalText(total: total)
                } else {
                    Text.shell("No requests this month.").foregroundStyle(Lumen.secondaryInk)
                }
            } header: {
                Text.shell("This month on this iPhone")
            } footer: {
                Text.shell("Charges use reported tokens and dated prices. Your provider account has the exact charge.")
            }
        }

        private var useSection: some View {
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
