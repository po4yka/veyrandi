#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeAnalysisReadinessSection: View {
        let session: NativeAnalysisSession
        @Binding var language: AppLanguage
        let recover: (NativeAnalysisRecovery) -> Void
        var openRuns: (() -> Void)?

        private var languagePicker: some View {
            LumenPicker(selection: $language) {
                ForEach(AppLanguage.available(in: Bundle.veyrandiUI.localizations), id: \.self) { language in
                    Text(verbatim: language.nativeName).tag(language)
                }
            } label: {
                Text.shell("Analysis language")
            }
            .accessibilityIdentifier("native.analysis.language")
            .disabled(session.isLoading || session.isRunning)
        }

        var body: some View {
            Section {
                route
                if session.runCount > 0, let openRuns {
                    Button(action: openRuns) {
                        Text.shell("Analysis runs · \(session.runCount)")
                            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                            .frame(minHeight: 44, alignment: .leading)
                    }
                    .accessibilityIdentifier("native.analysis.runs")
                }
                languagePicker
                if let readiness = session.readiness {
                    switch readiness {
                    case .available(let info):
                        if info.provider == nil {
                            Text.shell("The on-device model is ready.").foregroundStyle(Color.primary)
                                .accessibilityIdentifier("native.analysis.modelRuntime")
                        }
                    case .unavailable(let reason):
                        Text.shell(LocalizedStringKey(reason.readinessKey))
                            .accessibilityIdentifier("native.analysis.readiness")
                        if reason == .unsupportedLanguage, language != .english {
                            Button {
                                language = .english
                            } label: {
                                Text.shell("Try English")
                            }
                            .disabled(session.isLoading || session.isRunning)
                            .accessibilityIdentifier("native.analysis.tryEnglish")
                        }
                        if reason.statesRoutePromise, session.recovery == nil {
                            Text.shell("Veyrandi did not switch routes.").foregroundStyle(Lumen.secondaryInk)
                        }
                        if let recovery = reason.recovery(attempt: 1) {
                            NativeAnalysisRecoveryButton(recovery: recovery, failure: reason, action: recover)
                                .disabled(session.isLoading || session.isRunning)
                        }
                    }
                } else {
                    ProgressView()
                }
            } footer: {
                Text.shell("Answers change no records. A proposed change applies only after you review it.")
                    .foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.analysis.authorityCaption")
            }
        }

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
                    Label {
                        if provider == .chatGPTPlan {
                            Text.shell("Veyrandi sends the selected data to OpenAI using your ChatGPT plan.")
                        } else {
                            Text.shell(
                                """
                                Your question and the data scope go to \(provider.name). \
                                You pay with your own account.
                                """
                            )
                        }
                    } icon: {
                        Image(systemName: NativeDataPath.cloud.symbol)
                    }
                    .foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.analysis.path.cloud")
                } else {
                    deviceRoute
                }
            case .unavailable(let reason) where reason.isDeviceState: deviceRoute
            case .unavailable, nil: EmptyView()
            }
        }

        @ViewBuilder private var deviceRoute: some View {
            Text.shell("Apple on-device model")
            Label {
                Text.shell("This device only")
            } icon: {
                Image(systemName: NativeDataPath.device.symbol)
            }
            .foregroundStyle(Color.primary)
            .accessibilityIdentifier("native.analysis.deviceOnly")
        }
    }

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
            case .changeContext: "Change the data scope"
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
            case .planLimitReached: "Your ChatGPT usage limit was reached. Manage usage in ChatGPT."
            case .planUsageUnavailable: "ChatGPT plan access is unavailable. Check the connection in AI settings."
            case .modelListOutdated:
                "The model list could not be updated, so this model is not confirmed. Check the connection."
            case .keyRejected: "Key rejected. Replace the key in Settings > AI analysis."
            default: "The model is unavailable."
            }
        }
    }

    struct NativeAnalysisCloudFailureText: View {
        let failure: NativeAnalysisFailure

        var body: some View {
            if let key = Self.key(failure) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(key)
                    if failure.statesRoutePromise {
                        Text.shell("Veyrandi did not switch routes.").foregroundStyle(Lumen.secondaryInk)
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
            case .timedOut: "The provider did not answer. The request may have been charged."
            case .offline: "No connection. Nothing was sent."
            default: providerKey(failure)
            }
        }

        private static func providerKey(_ failure: NativeAnalysisFailure) -> LocalizedStringKey? {
            switch failure {
            case .modelUnavailable: "This model is not available to your account. Choose another model in Settings."
            case .providerFailed: "The provider could not finish the request."
            case .routeChanged: "The AI route changed after the review. Review the request again."
            case .answeredByAnotherModel: "The provider answered with another model. Review the request again."
            case .cloudNotConfigured: "The chosen provider needs a key and a model."
            default: requestKey(failure)
            }
        }

        private static func requestKey(_ failure: NativeAnalysisFailure) -> LocalizedStringKey? {
            switch failure {
            case .planLimitReached: "Your ChatGPT usage limit was reached. Manage usage in ChatGPT."
            case .planUsageUnavailable: "ChatGPT plan access is unavailable. Check the connection in AI settings."
            case .modelListOutdated:
                "The model list could not be updated, so this model is not confirmed. Check the connection."
            case .refused, .guardrail: "The model declined this request. No records changed."
            case .capacityExceeded: "This account context is too large for the model. Choose fewer accounts."
            case .overLimit:
                """
                This request could go over your monthly AI limit. Nothing was sent. Change the limit in \
                Settings > AI analysis.
                """
            case .limitUnchecked:
                "This model has no dated price, so your monthly AI limit cannot be checked. Nothing was sent."
            default: nil
            }
        }
    }

#endif
