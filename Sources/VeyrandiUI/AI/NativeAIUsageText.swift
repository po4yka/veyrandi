#if os(iOS)
    import SwiftUI
    import VeyrandiApplication

    /// A US dollar amount of the AI cost views. It keeps up to six decimals, because one request can cost less
    /// than a cent. Hidden mode masks it.
    struct NativeAIDollars {
        let hidden: Bool
        let locale: Locale

        func callAsFunction(_ value: Decimal) -> String {
            hidden ? "••••" : "$" + value.formatted(.number.precision(.fractionLength(0...6)).locale(locale))
        }

        /// The date and the source of dated prices.
        func source(_ pricing: NativeAIPricing) -> LocalizedStringKey {
            // The table date is a calendar day in UTC; a model list is dated in the device time zone.
            var style = Date.FormatStyle(date: .abbreviated, time: .omitted).locale(locale)
            if pricing.source == .priceTable, let utc = TimeZone(identifier: "UTC") { style.timeZone = utc }
            let date = pricing.listedAt.formatted(style)
            return switch pricing.source {
            case .modelList: "Prices from the model list of \(date)."
            case .priceTable: "Prices from the provider's price page of \(date)."
            }
        }
    }

    /// What the provider reported for a request: tokens and its charge. Without a reported charge, the charge is
    /// calculated from the reported tokens and labeled as calculated, never as the provider's charge.
    struct NativeAIUsageText: View {
        let usage: NativeAIUsage
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            let dollars = NativeAIDollars(hidden: hidden, locale: locale)
            VStack(alignment: .leading, spacing: 2) {
                if let input = usage.inputTokens, let output = usage.outputTokens {
                    Text.shell("Reported use: \(input) input and \(output) output tokens")
                }
                if let cost = usage.reportedChargeUSD {
                    Text.shell("Reported charge: \(dollars(cost))")
                } else if let cost = usage.calculatedCostUSD, let pricing = usage.calculatedFrom {
                    Text.shell("Calculated charge: about \(dollars(cost))")
                    Text.shell(dollars.source(pricing))
                    Text.shell("Your provider account shows the exact charge.")
                } else {
                    Text.shell("The provider did not report a charge. See your provider account.")
                }
            }
            .font(.footnote).foregroundStyle(.secondary).monospacedDigit()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.ai.usage")
        }
    }

    /// The use of one cloud run: the app's estimate before the send and what the provider reported, kept apart.
    struct NativeAIRunUsage: View {
        let record: NativeAnalysisRecord
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var estimate: Decimal? {
            guard let provider = record.prepared.model.provider,
                let pricing = NativeAIPriceList.pricing(provider: provider, model: record.prepared.model.modelID),
                let bytes = try? record.prepared.conversationInput.prompt().count
            else { return nil }
            return NativeAICostEstimate.maximum(
                inputBytes: bytes, maxOutputTokens: NativeAIStructuredRequest.outputTokens, pricing: pricing)
        }

        var body: some View {
            let dollars = NativeAIDollars(hidden: hidden, locale: locale)
            Group {
                if let estimate {
                    Text.shell("Estimate before sending: at most \(dollars(estimate))")
                } else {
                    Text.shell("No estimate: this model has no dated price.")
                }
            }
            .font(.footnote).foregroundStyle(.secondary).monospacedDigit()
            .accessibilityIdentifier("native.analysis.turn.estimate")
            if let usage = record.selection?.usage {
                NativeAIUsageText(usage: usage)
            } else {
                Text.shell("Use not reported. The charge is unknown; see your provider account.")
                    .font(.footnote).foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.ai.usage")
            }
        }
    }

    /// The highest likely charge before a request. After the provider counts the input, the input part is exact
    /// and only the output stays an upper bound.
    struct NativeAIEstimateText: View {
        let pricing: NativeAIPricing?
        let inputBytes: Int
        var inputTokens: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            let dollars = NativeAIDollars(hidden: hidden, locale: locale)
            let output = NativeAIStructuredRequest.outputTokens
            // Outside the group, so the group identifier does not replace this one.
            if let inputTokens {
                Text.shell("Counted input tokens: \(inputTokens)")
                    .font(.footnote).foregroundStyle(.secondary).monospacedDigit()
                    .accessibilityIdentifier("native.ai.counted")
            }
            Group {
                if let pricing {
                    Text.shell("Estimate: at most \(dollars(maximum(pricing))), with up to \(output) output tokens.")
                    Text.shell(dollars.source(pricing))
                    Text.shell("The provider bills the actual use.")
                } else {
                    Text.shell("No prices are known for this model. Your provider account shows the charge.")
                }
            }
            .font(.footnote).foregroundStyle(.secondary).monospacedDigit()
            .accessibilityIdentifier("native.ai.estimate")
        }

        private func maximum(_ pricing: NativeAIPricing) -> Decimal {
            let output = NativeAIStructuredRequest.outputTokens
            guard let inputTokens else {
                return NativeAICostEstimate.maximum(inputBytes: inputBytes, maxOutputTokens: output, pricing: pricing)
            }
            return NativeAICostEstimate.maximum(inputTokens: inputTokens, maxOutputTokens: output, pricing: pricing)
        }
    }

    /// The use of one provider this month, as this device recorded it.
    struct NativeAIUsageTotalText: View {
        let total: NativeAIUsageTotal
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            let dollars = NativeAIDollars(hidden: hidden, locale: locale)
            VStack(alignment: .leading, spacing: 2) {
                Text.shell("Requests this month: \(total.requests)")
                Text.shell("Tokens: \(total.inputTokens) input, \(total.outputTokens) output")
                Text.shell("Charge: about \(dollars(total.chargeUSD))")
                if total.unpricedRequests > 0 {
                    Text.shell("Unpriced requests: \(total.unpricedRequests), not in the charge.")
                }
                if total.unknownRequests > 0 {
                    Text.shell("Requests with an unknown charge: \(total.unknownRequests)")
                    if total.approximateUnknownUSD > 0 {
                        Text.shell(
                            """
                            About \(dollars(total.approximateUnknownUSD)) by the key's usage. Other apps can use \
                            this key.
                            """
                        )
                    }
                }
                if total.heldUSD > 0 {
                    Text.shell("Held for requests without a known charge: \(dollars(total.heldUSD))")
                }
            }
            .monospacedDigit()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.ai.total")
        }
    }
#endif
