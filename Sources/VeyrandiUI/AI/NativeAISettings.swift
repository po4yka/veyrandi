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
        @Environment(\.nativeAISettingsSession) var session

        var body: some View {
            if let session {
                content(session).task { await session.load() }
            } else {
                Text.shell("AI settings could not be opened.").lumenOpenRows()
            }
        }

        @ViewBuilder func content(_ session: NativeAISettingsSession) -> some View {
            Section {
                routeRow(session, .off, title: "Off", detail: "Ask AI and cloud analysis are off.")
                routeRow(session, .onDevice, title: "On this device", detail: "Nothing leaves this device.")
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

        func routeRow(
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
        @Environment(\.amountsHidden) var hidden
        @Environment(\.locale) var locale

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

        func row(_ title: LocalizedStringKey, _ reason: LocalizedStringKey, id: String) -> some View {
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
                    Text.shell(facts).font(.footnote).foregroundStyle(Lumen.secondaryInk)
                }
                Spacer()
                if active { Image(systemName: "checkmark").foregroundStyle(.tint).accessibilityHidden(true) }
            }
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(active ? .isSelected : [])
        }

        var facts: LocalizedStringKey {
            switch provider {
            case .chatGPTPlan: "Recipient: OpenAI · Paid by: your ChatGPT plan"
            case .openAI: "Recipient: OpenAI · Paid by: your API account"
            case .anthropic: "Recipient: Anthropic · Paid by: your API account"
            case .openRouter: "Recipient: OpenRouter and the model provider · Paid by: your OpenRouter account"
            }
        }
    }

#endif
