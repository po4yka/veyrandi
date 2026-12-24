#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiPresentation

    struct NativeAIDollars {
        let hidden: Bool
        let locale: Locale

        func callAsFunction(_ value: Decimal) -> String {
            hidden ? "••••" : "$" + value.formatted(.number.precision(.fractionLength(0...6)).locale(locale))
        }

        func source(_ pricing: NativeAIPricing) -> String {
            var style = Date.FormatStyle(date: .abbreviated, time: .omitted).shown(in: locale)
            if pricing.source == .priceTable, let utc = TimeZone(identifier: "UTC") { style.timeZone = utc }
            let date = pricing.listedAt.formatted(style)
            let localizer = Localizer(locale: locale)
            return switch pricing.source {
            case .modelList: localizer("Prices from the model list of \(date).")
            case .priceTable: localizer("Prices from the provider's price page of \(date).")
            }
        }
    }

    struct NativeAIUsageText: View {
        let usage: NativeAIUsage
        var usesPlan = false
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            let dollars = NativeAIDollars(hidden: hidden, locale: locale)
            VStack(alignment: .leading, spacing: 2) {
                if let input = usage.inputTokens, let output = usage.outputTokens {
                    Text.shell("Reported use: \(input) input and \(output) output tokens")
                }
                if usesPlan {
                    Text.shell("Your ChatGPT plan")
                } else if let cost = usage.reportedChargeUSD {
                    Text.shell("Reported charge: \(dollars(cost))")
                } else if let cost = usage.calculatedCostUSD, let pricing = usage.calculatedFrom {
                    Text.shell("Calculated charge: about \(dollars(cost))")
                    Text(verbatim: dollars.source(pricing))
                    Text.shell("Your provider account shows the exact charge.")
                } else {
                    Text.shell("The provider did not report a charge. See your provider account.")
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk).monospacedDigit()
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.ai.usage")
        }
    }

    struct NativeAIRunUsage: View {
        let record: NativeAnalysisRecord
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        private var estimate: Decimal? { record.prepared.estimateUSD }

        var body: some View {
            let dollars = NativeAIDollars(hidden: hidden, locale: locale)
            Group {
                if record.prepared.model.provider == .chatGPTPlan {
                    if record.usage == nil { Text.shell("Your ChatGPT plan") }
                } else if let estimate {
                    Text.shell("Estimate before sending: at most \(dollars(estimate))")
                } else {
                    Text.shell("No estimate: this model has no dated price.")
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk).monospacedDigit()
            .accessibilityIdentifier("native.analysis.turn.estimate")
            if let usage = record.usage {
                NativeAIUsageText(usage: usage, usesPlan: record.prepared.model.provider == .chatGPTPlan)
            } else if record.prepared.model.provider != .chatGPTPlan {
                Text.shell("Use not reported. The charge is unknown; see your provider account.")
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.ai.usage")
            }
        }
    }

    struct NativeAIEstimateText: View {
        let pricing: NativeAIPricing?
        let inputBytes: Int
        var inputTokens: Int?
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.locale) private var locale

        var body: some View {
            let dollars = NativeAIDollars(hidden: hidden, locale: locale)
            let output = NativeAIStructuredRequest.outputTokens
            if let inputTokens {
                Text.shell("Counted input tokens: \(inputTokens)")
                    .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk).monospacedDigit()
                    .accessibilityIdentifier("native.ai.counted")
            }
            Group {
                if let pricing {
                    Text.shell("Estimate: at most \(dollars(maximum(pricing))), with up to \(output) output tokens.")
                    Text(verbatim: dollars.source(pricing))
                    Text.shell("The provider bills the actual use.")
                } else {
                    Text.shell("No prices are known for this model. Your provider account shows the charge.")
                }
            }
            .font(Font.allo(.footnote)).foregroundStyle(Lumen.secondaryInk).monospacedDigit()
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
