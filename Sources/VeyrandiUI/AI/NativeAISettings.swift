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

    /// Settings > AI analysis: where AI work runs, and whether every cloud request opens the data review first.
    struct NativeAISettings: View {
        @Environment(\.nativeAISettingsSession) private var session

        var body: some View {
            if let session {
                content(session).task { await session.load() }
            } else {
                Text.shell("AI settings could not be opened.")
            }
        }

        @ViewBuilder private func content(_ session: NativeAISettingsSession) -> some View {
            Section {
                routeRow(session, .off, title: "Off", detail: "Ask AI and cloud analysis are off.")
                routeRow(session, .onDevice, title: "On this iPhone", detail: "Nothing leaves this iPhone.")
                ForEach(NativeAIProvider.allCases, id: \.self) { provider in
                    NavigationLink {
                        NativeAIRoutePage(session: session, provider: provider)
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
                Text.shell("Shows what goes to the provider before a cloud request from AI-assisted entry.")
            }
            if session.storeUnavailable {
                Text.shell("AI settings could not be saved. Try again.").foregroundStyle(.secondary)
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
                    VStack(alignment: .leading, spacing: 2) {
                        Text.shell(title).foregroundStyle(Color.primary)
                        Text.shell(detail).font(.footnote).foregroundStyle(.secondary)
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

    /// A cloud route row: the provider, who receives the data, and who pays.
    struct NativeAIRouteLabel: View {
        let provider: NativeAIProvider
        let active: Bool

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: provider.name)
                    Text(facts).font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                if active { Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true) }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(active ? .isSelected : [])
        }

        private var facts: LocalizedStringKey {
            switch provider {
            case .openAI: "Recipient: OpenAI · Paid by: your API account"
            case .anthropic: "Recipient: Anthropic · Paid by: your API account"
            case .openRouter: "Recipient: OpenRouter and the model provider · Paid by: your OpenRouter account"
            }
        }
    }

    /// One provider: its key, its model, what it keeps, and Use.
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
            Form {
                keySection
                if credential != nil { modelSection }
                privacySection
                useSection
            }
            .navigationTitle(Text(verbatim: provider.name))
            .toolbarTitleDisplayMode(.inline)
            .task { await session.refreshAccount(provider) }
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
                    if let failure = session.failure { NativeAIFailureText(failure: failure) }
                }
            }
        }

        @ViewBuilder private func storedKey(_ credential: NativeAICredentialStatus) -> some View {
            LabeledContent {
                Text(verbatim: hidden ? "••••" : "••••" + credential.suffix).monospaced()
            } label: {
                Text.shell(credential.origin == .signIn ? "Signed in" : "API key")
            }
            .accessibilityIdentifier("native.ai.key.stored")
            if let account = session.accounts[provider], let remaining = account.remainingUSD {
                LabeledContent {
                    Text(verbatim: hidden ? "••••" : "$" + remaining)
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
                        Text(verbatim: session.preferences.models[provider] ?? "")
                    } label: {
                        Text.shell("Model")
                    }
                }
                .accessibilityIdentifier("native.ai.model")
            } footer: {
                if session.preferences.models[provider] == nil { Text.shell("Choose a model to use this provider.") }
            }
        }

        private var privacySection: some View {
            Section {
                switch provider {
                case .openAI:
                    Text.shell("Veyrandi asks OpenAI not to store the response.")
                    Text.shell("OpenAI keeps abuse-monitoring logs for up to 30 days.")
                case .anthropic:
                    Text.shell("Anthropic does not train on API data without permission.")
                    Text.shell("Some models keep data for 30 days. The model list marks them.")
                case .openRouter:
                    Text.shell("OpenRouter forwards each request to the provider of the model.")
                    Text.shell("Only endpoints that collect and keep no data are allowed, with no fallback.")
                }
            } header: {
                Text.shell("What the provider keeps")
            }
            .font(.footnote)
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
                default: Text.shell("You pay the provider with your own account.")
                }
            }
        }
    }

    /// The models of one provider that support structured output, with the time of the list.
    struct NativeAIModelPicker: View {
        let session: NativeAISettingsSession
        let provider: NativeAIProvider
        @State private var query = ""

        private var catalog: NativeAIModelCatalog? { session.catalogs[provider] }
        private var models: [NativeAIModelDescriptor] {
            let all = catalog?.models ?? []
            guard !query.isEmpty else { return all }
            return all.filter {
                $0.id.localizedCaseInsensitiveContains(query) || $0.displayName.localizedCaseInsensitiveContains(query)
            }
        }

        var body: some View {
            List {
                Section {
                    ForEach(models) { model in
                        Button {
                            Task { await session.chooseModel(model.id, for: provider) }
                        } label: {
                            NativeAIModelRow(model: model, selected: session.preferences.models[provider] == model.id)
                        }
                        .accessibilityIdentifier("native.ai.model.\(model.id)")
                    }
                } footer: {
                    VStack(alignment: .leading, spacing: 4) {
                        if let catalog {
                            Text.shell("Updated \(catalog.fetchedAt.formatted(date: .abbreviated, time: .shortened))")
                            if catalog.isStale(at: Date()) { Text.shell("This list is more than a week old.") }
                        } else {
                            Text.shell("The model list is not loaded yet.")
                        }
                        Text.shell("Only models with structured output are listed.")
                        Text.shell("A listed model can still be unavailable to your account.")
                        if let failure = session.failure { NativeAIFailureText(failure: failure) }
                    }
                }
            }
            .searchable(text: $query)
            .navigationTitle(Text.shell("Model"))
            .toolbarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        Task { await session.refreshCatalog(provider) }
                    } label: {
                        Label {
                            Text.shell("Refresh the list")
                        } icon: {
                            Image(systemName: "arrow.clockwise")
                        }
                    }
                    .disabled(session.busy != nil)
                    .accessibilityIdentifier("native.ai.model.refresh")
                }
            }
            .task {
                if catalog == nil || catalog?.isStale(at: Date()) == true { await session.refreshCatalog(provider) }
            }
        }
    }

    struct NativeAIModelRow: View {
        let model: NativeAIModelDescriptor
        let selected: Bool

        var body: some View {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(verbatim: model.displayName).foregroundStyle(Color.primary)
                    if model.displayName != model.id {
                        Text(verbatim: model.id).font(.caption).foregroundStyle(.secondary)
                    }
                    if model.requiresRetention {
                        Text.shell("Keeps data for 30 days").font(.caption).foregroundStyle(.secondary)
                    }
                    if let prompt = model.promptPriceUSD, let completion = model.completionPriceUSD {
                        Text.shell("Price per token: \(prompt) in, \(completion) out, US dollars")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if selected { Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true) }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }

    /// A provider failure with what the person can do. None of them switches routes.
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
                .keyRejected: "The provider did not accept the key. Check it and try again.",
                .permissionDenied: "The provider did not accept the key. Check it and try again.",
                .creditExhausted: "The credit of this account is used up. Add credit with the provider.",
                .spendLimit: "The spend limit of this account is reached. Change it with the provider.",
                .rateLimited: "The provider is busy. Try again in a minute.",
                .overloaded: "The provider is busy. Try again in a minute.",
                .timedOut: "The provider did not answer. Check the connection and try again.",
                .offline: "The provider did not answer. Check the connection and try again.",
                .modelUnavailable: "This model is not available to your account. Choose another model.",
                .noPermittedEndpoint: "No endpoint that keeps no data can run this model now. Choose another model.",
                .signInFailed: "Sign-in did not finish. Paste a key instead.",
                .keyStoreUnavailable: "The Keychain could not be opened. Unlock the iPhone and try again.",
            ]
        }
    }
#endif
