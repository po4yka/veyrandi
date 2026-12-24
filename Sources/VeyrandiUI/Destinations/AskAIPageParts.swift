#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct AskAIProvisionalAnswer: View {
        let sentences: [String]
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            if !hidden {
                VStack(alignment: .leading, spacing: 8) {
                    Text.shell("Draft, not checked")
                        .font(Font.allo(.footnote, weight: .medium)).foregroundStyle(Lumen.secondaryInk)
                        .padding(.horizontal, 8).padding(.vertical, 4)
                        .overlay(Capsule().strokeBorder(.secondary.opacity(0.5)))
                        .accessibilityIdentifier("native.analysis.provisional.draft")
                    ForEach(Array(sentences.enumerated()), id: \.offset) { index, sentence in
                        Text(verbatim: sentence)
                            .foregroundStyle(Lumen.secondaryInk)
                            .accessibilityIdentifier("native.analysis.provisional.\(index)")
                    }
                    Text.shell("Amounts show after the check.")
                        .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                        .accessibilityIdentifier("native.analysis.provisional.note")
                }
                .padding(.bottom, 4)
            }
        }
    }

    struct AskAIPreviewItem: Identifiable {
        let record: NativeAnalysisRecord
        var id: EntityID<AnalysisRun> { record.prepared.request.run.id }
    }

    @MainActor
    enum AskAIRunningLabel {
        static func text(_ session: NativeAnalysisSession) -> LocalizedStringResource {
            let bundle = LocalizedStringResource.BundleDescription.atURL(
                Bundle.veyrandiUI.bundleURL)
            if session.stopRequested { return LocalizedStringResource("Stopping…", bundle: bundle) }
            if case .available(let info) = session.readiness, let provider = info.provider {
                return LocalizedStringResource("Waiting for \(provider.name)", bundle: bundle)
            }
            return LocalizedStringResource("Generating on this device", bundle: bundle)
        }
    }

    struct NativeAIRouteSheet: View {
        @Environment(\.dismiss) private var dismiss
        var body: some View {
            NavigationStack { NativeSettingsPage(kind: .aiAnalysis) }
                .environment(\.settingsSheetDismiss, dismiss)
        }
    }

    struct AskAIThinking<Orb: View>: View {
        let session: NativeAnalysisSession
        let arrive: (() -> Void)?
        @ViewBuilder let orb: Orb
        @Environment(\.dynamicTypeSize) private var textSize
        @Environment(\.locale) private var locale

        private var status: LocalizedStringResource {
            var status = AskAIRunningLabel.text(session)
            status.locale = locale
            return status
        }

        private var cancel: (() -> Void)? { session.stopRequested ? nil : { session.cancel() } }

        var body: some View {
            VStack(alignment: .leading, spacing: 4) {
                if session.provisional.isEmpty {
                    let layout =
                        textSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                        : AnyLayout(HStackLayout(spacing: 16))
                    layout {
                        orb
                        VStack(alignment: .leading, spacing: 4) {
                            Text(status).font(Font.allo(.body))
                                .fixedSize(horizontal: false, vertical: true)
                                .accessibilityIdentifier("orb.status")
                            if let cancel {
                                Button(action: cancel) { Text.shell("Cancel") }
                                    .buttonStyle(.actionCapsule)
                                    .accessibilityIdentifier("orb.cancel")
                            }
                        }
                    }
                    .accessibilityElement(children: .contain)
                    .accessibilityIdentifier("native.analysis.progress")
                } else {
                    AskAIProvisionalAnswer(sentences: session.provisional).askAIArrival(arrive)
                    ThinkingOrbStatusRow(
                        state: .composing, label: status, isActive: !session.stopRequested,
                        onCancel: cancel
                    )
                    .accessibilityIdentifier("native.analysis.progress")
                }
                if session.attempt > 1 {
                    Text.shell("Attempt \(session.attempt)").font(Font.allo(.footnote))
                        .accessibilityIdentifier("native.analysis.attempt")
                }
            }
        }
    }

    struct AskAIFailureText: View {
        let failure: NativeAnalysisSessionFailure?

        var body: some View {
            if case .request(let reason) = failure, NativeAnalysisCloudFailureText.key(reason) != nil {
                NativeAnalysisCloudFailureText(failure: reason)
            } else if case .request(let reason) = failure, reason.isDeviceState || reason == .analysisOff {
                Text.shell(LocalizedStringKey(reason.readinessKey))
            } else if failure == .request(.cancelled) {
                Text.shell("Canceled. Nothing changed.").accessibilityIdentifier("native.analysis.cancelled")
            } else if failure == .request(.missingExchangeRate) {
                Text.shell("Some records have no exchange rate. Add the missing rates in Settings and try again.")
                    .accessibilityIdentifier("native.analysis.missingExchangeRate")
            } else if failure == .request(.mixedCurrencies) {
                Text.shell("Choose accounts in one currency, or set a reporting currency in Settings.")
                    .accessibilityIdentifier("native.analysis.mixedCurrencies")
            } else {
                Text.shell(LocalizedStringKey(NativeAnalysisFailureText.key(failure)))
                    .accessibilityIdentifier("native.analysis.failure")
            }
        }
    }
#endif
