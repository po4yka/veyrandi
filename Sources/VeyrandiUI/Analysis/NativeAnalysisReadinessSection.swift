#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeAnalysisReadinessSection: View {
        let session: NativeAnalysisSession
        @Binding var language: NativeAnalysisLanguage
        let recover: (NativeAnalysisRecovery) -> Void

        var body: some View {
            Section {
                route
                Picker(selection: $language) {
                    Text.shell("English").tag(NativeAnalysisLanguage.english)
                    Text.shell("Russian").tag(NativeAnalysisLanguage.russian)
                } label: {
                    Text.shell("Analysis language")
                }
                .accessibilityIdentifier("native.analysis.language")
                .disabled(session.isLoading || session.isRunning)
                if let readiness = session.readiness {
                    switch readiness {
                    case .available(let info):
                        // The runtime text is a raw system build string; the person needs only the readiness.
                        if info.provider == nil {
                            Text.shell("The on-device model is ready.").foregroundStyle(Color.primary)
                                .accessibilityIdentifier("native.analysis.modelRuntime")
                        }
                    case .unavailable(let reason):
                        Text.shell(LocalizedStringKey(reason.readinessKey))
                            .accessibilityIdentifier("native.analysis.readiness")
                        if reason.statesRoutePromise, session.recovery == nil {
                            Text.shell("Veyrandi did not switch routes.").foregroundStyle(.secondary)
                        }
                        if let recovery = reason.recovery(attempt: 1) {
                            NativeAnalysisRecoveryButton(recovery: recovery, failure: reason, action: recover)
                                .disabled(session.isLoading || session.isRunning)
                        }
                    }
                } else {
                    ProgressView()
                }
            } header: {
                Text.shell("Account summary")
            } footer: {
                Text.shell("The account summary cannot change records.")
                    .foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.analysis.authorityCaption")
            }
        }

        /// The route of the next request. A cloud route opens AI settings, and a route that is not ready claims
        /// no recipient, so an unavailable cloud route never reads as this device.
        @ViewBuilder private var route: some View {
            switch session.readiness {
            case .available(let info):
                if let provider = info.provider {
                    Button {
                        recover(.chooseRoute)
                    } label: {
                        Text(verbatim: provider.name + " · " + info.modelID).foregroundStyle(Color.primary)
                    }
                    .disabled(session.isLoading || session.isRunning)
                    .accessibilityIdentifier("native.analysis.cloudRoute")
                    Text.shell("Selected account facts go to \(provider.name). You pay with your own account.")
                        .foregroundStyle(Color.primary)
                } else {
                    deviceRoute
                }
            case .unavailable(let reason) where reason.isDeviceState: deviceRoute
            case .unavailable, nil: EmptyView()
            }
        }

        @ViewBuilder private var deviceRoute: some View {
            Text.shell("Apple on-device model")
            Text.shell("This device only").foregroundStyle(Color.primary)
                .accessibilityIdentifier("native.analysis.deviceOnly")
        }
    }

    /// The one action of a failure. Nothing here moves a request to another route.
    struct NativeAnalysisRecoveryButton: View {
        let recovery: NativeAnalysisRecovery
        let failure: NativeAnalysisFailure
        let action: (NativeAnalysisRecovery) -> Void

        var body: some View {
            Button {
                action(recovery)
            } label: {
                Text.shell(title)
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.analysis.recovery.\(identifier)")
        }

        private var title: LocalizedStringKey {
            switch recovery {
            case .tryAgain: "Retry"
            case .reviewAgain: "Review and try again"
            case .chooseRoute: failure == .analysisOff ? "Choose a route" : "Choose another route"
            case .replaceKey: "Replace the key"
            case .changeContext: "Change account context"
            case .checkAgain: "Check again"
            }
        }

        private var identifier: String {
            switch recovery {
            case .tryAgain: "tryAgain"
            case .reviewAgain: "reviewAgain"
            case .chooseRoute: "chooseRoute"
            case .replaceKey: "replaceKey"
            case .changeContext: "changeContext"
            case .checkAgain: "checkAgain"
            }
        }
    }

    extension NativeAnalysisFailure {
        var readinessKey: String {
            switch self {
            case .ineligible: "This device does not support the model."
            case .disabled: "Apple Intelligence is not enabled."
            case .resourcesNotReady: "The on-device model is not ready."
            case .unsupportedLanguage: "The selected language is not supported by this model."
            case .analysisOff: "AI analysis is off. Choose a route in Settings > AI analysis."
            case .cloudNotConfigured:
                "The chosen provider needs a key and a model. Finish it in Settings > AI analysis."
            case .modelUnavailable: "This model is no longer in the list of the provider. Choose another model."
            case .modelListOutdated:
                "The model list could not be updated, so this model is not confirmed. Check the connection."
            case .keyRejected: "Key rejected. Replace the key in Settings > AI analysis."
            default: "The model is unavailable."
            }
        }
    }

    /// A failure with what the person can do. Veyrandi never moves the request to another route. The short route
    /// promise appears only with an action that is a retry or a route choice, once on this surface.
    struct NativeAnalysisCloudFailureText: View {
        let failure: NativeAnalysisFailure

        var body: some View {
            if let key = Self.key(failure) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(key)
                    if failure.statesRoutePromise {
                        Text.shell("Veyrandi did not switch routes.").foregroundStyle(.secondary)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.analysis.cloudFailure")
            }
        }

        static func key(_ failure: NativeAnalysisFailure) -> LocalizedStringKey? {
            switch failure {
            case .keyRejected: "Key rejected. Replace the key in Settings > AI analysis."
            case .creditExhausted: "Credit used up. Add credit with the provider."
            case .rateLimited: "Too many requests. Try again in a minute."
            case .timedOut, .offline: "The provider did not answer. The request may have been charged."
            case .modelUnavailable: "This model is not available to your account. Choose another model in Settings."
            case .providerFailed: "The provider could not finish the request."
            case .routeChanged: "The AI route changed after the review. Review the request again."
            case .cloudNotConfigured: "The chosen provider needs a key and a model."
            default: requestKey(failure)
            }
        }

        private static func requestKey(_ failure: NativeAnalysisFailure) -> LocalizedStringKey? {
            switch failure {
            case .modelListOutdated:
                "The model list could not be updated, so this model is not confirmed. Check the connection."
            case .refused, .guardrail: "The model declined this request. No records changed."
            case .capacityExceeded: "This account context is too large for the model. Choose fewer accounts."
            default: nil
            }
        }
    }

    struct NativeAnalysisQuestionMenu: View {
        @Binding var question: NativeAnalysisQuestion
        @Environment(\.amountsHidden) private var hidden
        var body: some View {
            Menu {
                Picker(selection: $question) {
                    Text.shell("Account overview").tag(NativeAnalysisQuestion.overview)
                    Text.shell("Account deficits").tag(NativeAnalysisQuestion.deficits)
                    Text.shell("Missing balance inputs").tag(NativeAnalysisQuestion.missingBalances)
                    Text.shell("Spending this month").tag(NativeAnalysisQuestion.spending)
                } label: {
                    Text.shell("Question")
                }
            } label: {
                HStack {
                    Text.shell("Question")
                    Spacer()
                    Text.shell(LocalizedStringKey(hidden ? "Account overview" : question.titleKey))
                        .foregroundStyle(.secondary)
                }
            }
            .accessibilityIdentifier("native.analysis.question")
        }
    }

    extension NativeAnalysisQuestion {
        var titleKey: String {
            switch self {
            case .overview: "Account overview"
            case .deficits: "Account deficits"
            case .missingBalances: "Missing balance inputs"
            case .spending: "Spending this month"
            }
        }
    }
#endif
