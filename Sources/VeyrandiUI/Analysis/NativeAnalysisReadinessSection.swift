#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    struct NativeAnalysisReadinessSection: View {
        let session: NativeAnalysisSession
        @Binding var language: NativeAnalysisLanguage
        let recheck: () -> Void

        var body: some View {
            Section {
                Text.shell("Apple on-device model")
                Text.shell("This device only").foregroundStyle(Color.primary)
                    .accessibilityIdentifier("native.analysis.deviceOnly")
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
                    case .available:
                        // The runtime text is a raw system build string; the person needs only the readiness.
                        Text.shell("The on-device model is ready.").foregroundStyle(Color.primary)
                            .accessibilityIdentifier("native.analysis.modelRuntime")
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
                Text.shell("On-device account summary")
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
            default: "The model is unavailable."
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
        }
    }

    extension NativeAnalysisQuestion {
        var titleKey: String {
            switch self {
            case .overview: "Account overview"
            case .deficits: "Account deficits"
            case .missingBalances: "Missing balance inputs"
            }
        }
    }
#endif
