#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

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
