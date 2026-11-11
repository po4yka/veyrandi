#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The sentences of a streamed answer before the check, in order. Each amount is a placeholder until the
    /// check; hidden mode shows none of the text, because the model's prose can name an account.
    struct AskAIProvisionalAnswer: View {
        let sentences: [String]
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Draft, not checked")
                        .font(.caption.weight(.semibold)).foregroundStyle(.secondary)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .overlay(Capsule().strokeBorder(.secondary.opacity(0.5)))
                        .accessibilityIdentifier("native.analysis.provisional.draft")
                    ForEach(Array(sentences.enumerated()), id: \.offset) { index, sentence in
                        Text(verbatim: sentence)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("native.analysis.provisional.\(index)")
                    }
                    Text.shell("Amounts show after the check.")
                        .font(.footnote).foregroundStyle(.secondary)
                        .accessibilityIdentifier("native.analysis.provisional.note")
                }
                .padding(.bottom, 4)
            }
        }
    }

    /// The run whose change preview is open.
    struct AskAIPreviewItem: Identifiable {
        let record: NativeAnalysisRecord
        var id: EntityID<AnalysisRun> { record.prepared.request.run.id }
    }

    /// The label of the Ask AI progress row: the provider that answers, or this device.
    @MainActor
    enum AskAIRunningLabel {
        static func text(_ session: NativeAnalysisSession) -> LocalizedStringResource {
            let bundle = LocalizedStringResource.BundleDescription.atURL(
                VeyrandiTypography.localizationBundle.bundleURL)
            if session.stopRequested { return LocalizedStringResource("Stopping…", bundle: bundle) }
            if case .available(let info) = session.readiness, let provider = info.provider {
                return LocalizedStringResource("Waiting for \(provider.name)", bundle: bundle)
            }
            return LocalizedStringResource("Generating on this device", bundle: bundle)
        }
    }

    /// AI analysis settings over Ask AI, with the Close control of the settings page.
    struct NativeAIRouteSheet: View {
        @Environment(\.dismiss) private var dismiss
        var body: some View {
            NavigationStack { NativeSettingsPage(kind: .aiAnalysis) }
                .environment(\.settingsSheetDismiss, dismiss)
        }
    }

    /// The progress of a run: the provisional sentences, the working orb with Stop, and the attempt.
    struct AskAIRunningSection: View {
        let session: NativeAnalysisSession

        var body: some View {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    if !session.provisional.isEmpty { AskAIProvisionalAnswer(sentences: session.provisional) }
                    ThinkingOrbStatusRow(
                        state: .weaving, label: AskAIRunningLabel.text(session),
                        isActive: !session.stopRequested,
                        onCancel: session.stopRequested ? nil : { session.cancel() }
                    )
                    .accessibilityIdentifier("native.analysis.progress")
                    if session.attempt > 1 {
                        Text.shell("Attempt \(session.attempt)").font(.footnote)
                            .accessibilityIdentifier("native.analysis.attempt")
                    }
                }
                .id("native.analysis.progress")
            }
        }
    }

    /// The sentence of a failed request or of a history that could not be opened.
    struct AskAIFailureText: View {
        let failure: NativeAnalysisSessionFailure?

        var body: some View {
            if case .request(let reason) = failure, NativeAnalysisCloudFailureText.key(reason) != nil {
                NativeAnalysisCloudFailureText(failure: reason)
            } else if case .request(let reason) = failure, reason.isDeviceState || reason == .analysisOff {
                Text.shell(LocalizedStringKey(reason.readinessKey))
            } else if failure == .request(.cancelled) {
                Text.shell("Canceled. Nothing changed.").accessibilityIdentifier("native.analysis.cancelled")
            } else if failure == .request(.mixedCurrencies) {
                Text.shell("Choose accounts in one currency, or set a reporting currency in Settings.")
                    .accessibilityIdentifier("native.analysis.mixedCurrencies")
            } else {
                Text.shell(
                    failure == .historyUnavailable
                        ? "History could not be opened. Try again."
                        : "The question could not be sent. Check the accounts and access.")
            }
        }
    }
#endif
