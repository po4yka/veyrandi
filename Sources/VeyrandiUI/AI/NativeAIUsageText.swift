#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// What the provider reported for a request: tokens and, when it reports one, its charge. A local estimate is
    /// labeled as an estimate and never shown as the charge.
    struct NativeAIUsageText: View {
        let usage: NativeAIUsage
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            VStack(alignment: .leading, spacing: 2) {
                if let input = usage.inputTokens, let output = usage.outputTokens {
                    Text.shell("Reported use: \(input) input and \(output) output tokens")
                }
                if let cost = usage.reportedCostUSD {
                    let charge = hidden ? "••••" : "$" + cost
                    Text.shell("Reported charge: \(charge)")
                } else {
                    Text.shell("The provider did not report a charge. See your provider account.")
                }
            }
            .font(.footnote).foregroundStyle(.secondary).monospacedDigit()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.ai.usage")
        }
    }

    /// The highest likely charge before a request, from the dated prices of the provider's model list.
    struct NativeAIEstimateText: View {
        let pricing: NativeAIPricing?
        let inputBytes: Int
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            Group {
                if let pricing {
                    let value = NativeAICostEstimate.maximum(
                        inputBytes: inputBytes, maxOutputTokens: NativeAIStructuredRequest.outputTokens,
                        pricing: pricing)
                    let amount = hidden ? "••••" : "$" + value.formatted(.number.locale(locale))
                    let date = pricing.listedAt.formatted(date: .abbreviated, time: .omitted)
                    Text.shell("Estimate: at most \(amount), from the price list of \(date).")
                    Text.shell("The provider bills the actual use.")
                } else {
                    Text.shell("The model list has no prices. Your provider account shows the charge.")
                }
            }
            .font(.footnote).foregroundStyle(.secondary)
            .accessibilityIdentifier("native.ai.estimate")
        }
    }
#endif
