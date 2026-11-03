#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeAnalysisReadinessSection: View {
        let session: NativeAnalysisSession
        @Binding var language: NativeAnalysisLanguage
        let recheck: () -> Void

        var body: some View {
            Section {
                if case .available(let info) = session.readiness, let provider = info.provider {
                    Text(verbatim: provider.name + " · " + info.modelID)
                        .accessibilityIdentifier("native.analysis.cloudRoute")
                    Text.shell("Selected account facts go to \(provider.name). You pay with your own account.")
                        .foregroundStyle(Color.primary)
                } else {
                    Text.shell("Apple on-device model")
                    Text.shell("This device only").foregroundStyle(Color.primary)
                        .accessibilityIdentifier("native.analysis.deviceOnly")
                }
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
                    }
                } else {
                    ProgressView()
                }
                Button(action: recheck) { Text.shell("Check again") }
                    .disabled(session.isLoading || session.isRunning)
                    .buttonStyle(.actionCapsule)
            } header: {
                Text.shell("Account summary")
            } footer: {
                Text.shell("The account summary cannot change records.")
                    .foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.analysis.authorityCaption")
            }
        }
    }

    private extension NativeAnalysisFailure {
        var readinessKey: String {
            switch self {
            case .ineligible: "This device does not support the model."
            case .disabled: "Apple Intelligence is not enabled."
            case .resourcesNotReady: "The on-device model is not ready."
            case .unsupportedLanguage: "The selected language is not supported by this model."
            case .analysisOff: "AI analysis is off. Choose a route in Settings > AI analysis."
            case .cloudNotConfigured:
                "The chosen provider needs a key and a model. Finish it in Settings > AI analysis."
            default: "The model is unavailable."
            }
        }
    }

    /// A cloud route failure with what the person can do. Veyrandi never moves the request to another route.
    struct NativeAnalysisCloudFailureText: View {
        let failure: NativeAnalysisFailure

        var body: some View {
            if let key = Self.key(failure) {
                VStack(alignment: .leading, spacing: 4) {
                    Text.shell(key)
                    Text.shell("Veyrandi did not switch routes.").foregroundStyle(.secondary)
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
