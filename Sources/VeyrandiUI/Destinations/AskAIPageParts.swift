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
                    ForEach(Array(sentences.enumerated()), id: \.offset) { index, sentence in
                        Text(verbatim: sentence)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("native.analysis.provisional.\(index)")
                    }
                    Text.shell("Not checked yet. Amounts show after the check.")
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
#endif
