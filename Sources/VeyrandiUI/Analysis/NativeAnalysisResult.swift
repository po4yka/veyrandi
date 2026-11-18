#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// A delivered run outside the thread: a history detail, a hidden result, or a run that history did not keep.
    struct NativeAnalysisDeliverySection: View {
        let delivery: NativeAnalysisDelivery
        var retry: (() -> Void)?
        var headerIdentifier: String?
        var askAgain: (() -> Void)?
        var body: some View {
            Section {
                switch delivery {
                case .withheld(_, let reason):
                    Text.shell(
                        reason == .unknownOutcome
                            ? "Interrupted. The original outcome is unknown."
                            : "Your access changed. This result is hidden.")
                case .saved(let record, _):
                    NativeConversationTurn(record: record, askAgain: askAgain)
                    Text.shell(LocalizedStringKey(record.statusKey))
                        .accessibilityIdentifier("native.analysis.status")
                case .historyUnsaved(let record, _):
                    Text.shell(
                        record.state == .validated
                            ? "Answer completed. History is not saved." : "Analysis outcome is not saved to history.")
                    if let retry {
                        Button(action: retry) { Text.shell("Retry history save") }.buttonStyle(.actionCapsule)
                    }
                }
            } header: {
                if let headerIdentifier {
                    Text.shell("Ask AI").foregroundStyle(Color.primary).accessibilityIdentifier(headerIdentifier)
                }
            }
        }
    }

    extension NativeAnalysisRecord {
        /// A stopped or declined cloud run may already have reached the provider.
        var mayStillCharge: Bool {
            prepared.model.provider != nil && (state == .cancelled || state == .refused)
        }

        /// A cloud run that ended without a reported charge after the request may have reached the provider.
        var chargeUnknown: Bool {
            guard prepared.model.provider != nil, usage?.chargeUSD == nil else { return false }
            // A reply that arrived was work that the provider can charge for, whatever stopped it after that.
            if withheldUsage != nil { return true }
            if mayStillCharge { return true }
            return failure?.mayHaveCharge == true
        }

        var statusKey: String {
            if failure == .guardrail { return "Ask AI cannot do that" }
            if failure == .unverifiedAmount {
                return "This answer held an amount that could not be checked, so it is hidden."
            }
            if failure == .staleReview { return "Records changed during this answer, so it is hidden." }
            return switch state {
            case .validated: "Saved in analysis history"
            case .refused: "Ask AI cannot do that"
            case .cancelled: "Canceled. Nothing changed."
            case .unknown, .generating: "Interrupted. The original outcome is unknown."
            default: "Analysis failed. No records changed."
            }
        }
    }
#endif
