#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativePlanFigureRow: View {
        let title: LocalizedStringKey
        let value: Money
        let id: String
        let today: FinancialDate?

        var body: some View {
            LabeledContent {
                NativePlanAmount(value: value, meaning: .cost, today: today)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.figure.\(id)")
        }
    }

    struct NativePlanQuoteRows: View {
        let plan: NativePlan
        let today: FinancialDate?
        @Environment(\.locale) private var locale

        var body: some View {
            let quote = plan.quote
            if let low = quote.low, let high = quote.high {
                LabeledContent {
                    HStack(spacing: 4) {
                        NativePlanAmount(value: low, meaning: .cost, today: today)
                        Text(verbatim: "–")
                        NativePlanAmount(value: high, meaning: .cost, today: today)
                    }
                } label: {
                    Text.shell("Range")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.plan.quote.range")
            }
            if let source = quote.source {
                LabeledContent {
                    Text(verbatim: source).foregroundStyle(Lumen.secondaryInk)
                } label: {
                    Text.shell("Source")
                }
                .accessibilityElement(children: .combine)
            }
            if let until = quote.validUntil {
                let date = NativePlanText.day(until, locale: locale)
                Group {
                    if let today, quote.expired(on: today) {
                        Text.shell("Quote expired \(date)")
                    } else {
                        Text.shell("Valid until \(date)")
                    }
                }
                .accessibilityIdentifier("native.plan.quote.until")
            }
            if let confidence = quote.confidence {
                LabeledContent {
                    Text.shell(LocalizedStringKey(NativePlanText.confidence(confidence))).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Confidence")
                }
                .accessibilityElement(children: .combine)
            }
            if plan.priority != .normal {
                LabeledContent {
                    Text.shell(LocalizedStringKey(NativePlanText.priority(plan.priority))).foregroundStyle(
                        Lumen.secondaryInk)
                } label: {
                    Text.shell("Priority")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("native.plan.priority")
            }
        }
    }

    struct NativePlanCostSection: View {
        let plan: NativePlan
        let figures: NativePlanFigures?
        let today: FinancialDate?
        @Binding var sheet: NativePlanSheet?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        private var writable: Bool { !plan.archived && life?.isSaving == false }

        var body: some View {
            Section {
                if plan.usesStatedEstimate { estimateRow }
                NativePlanQuoteRows(plan: plan, today: today)
                ForEach(plan.costs) { costRow($0, figures: figures, option: nil) }
                if let chosen = plan.options.first(where: { $0.id == plan.selectedOption }) {
                    ForEach(chosen.costs) { costRow($0, figures: figures, option: chosen.id) }
                }
                if writable { addButtons }
                if let cost = figures?.cost, !plan.usesStatedEstimate || !plan.stages.isEmpty {
                    totals(cost)
                }
            } header: {
                Text.shell("Costs")
            } footer: {
                if plan.selectedCosts.contains(where: { $0.frequency != .once }) {
                    Text.shell("Monthly and yearly costs count over \(plan.horizonMonths) months.")
                }
            }
        }

        private var estimateRow: some View {
            Button {
                sheet = .estimate
            } label: {
                LabeledContent {
                    if let estimate = plan.estimate {
                        NativePlanAmount(value: estimate, meaning: .cost, today: today)
                    } else {
                        Text.shell("Price not set")
                    }
                } label: {
                    Text.shell("Estimate")
                }
            }
            .foregroundStyle(.primary)
            .disabled(!writable)
            .accessibilityIdentifier("native.plan.estimate")
        }

        @ViewBuilder private var addButtons: some View {
            Button {
                sheet = .cost(nil, option: nil)
            } label: {
                Text.shell("Add a cost")
            }
            .buttonStyle(.actionCapsule)
            .accessibilityIdentifier("native.plan.cost.add").nativeWriteControl()
            if !plan.usesStatedEstimate {
                Button {
                    sheet = .estimate
                } label: {
                    Text.shell("Range and quote")
                }
                .buttonStyle(.actionCapsule)
                .accessibilityIdentifier("native.plan.estimate.open").nativeWriteControl()
            }
        }

        private func costRow(
            _ cost: NativePlanCost, figures: NativePlanFigures?, option: EntityID<PlanVariant>?
        ) -> some View {
            Button {
                sheet = .cost(cost, option: option)
            } label: {
                LabeledContent {
                    if cost.includedInPrice {
                        Text.shell("Included in price")
                    } else if let line = figures?.cost.lines[cost.id] {
                        NativePlanAmount(value: line, meaning: .cost, today: today)
                    } else if let price = cost.price {
                        NativePlanAmount(value: price, meaning: .cost, today: today)
                    } else {
                        Text.shell("Price not set")
                    }
                } label: {
                    Text(verbatim: NativeNameMask.name(cost.name, hidden: hidden))
                    Text(verbatim: details(cost))
                }
            }
            .foregroundStyle(.primary)
            .disabled(!writable)
            .accessibilityIdentifier("native.plan.cost.\(cost.name)")
        }

        private func details(_ cost: NativePlanCost) -> String {
            let localizer = Localizer(locale: locale)
            func text(_ key: String) -> String { localizer(String.LocalizationValue(key)) }
            var parts = [text(NativePlanText.costKind(cost.kind))]
            if cost.quantity > 1 { parts.append("× \(cost.quantity)") }
            if cost.frequency != .once { parts.append(text(NativePlanText.frequency(cost.frequency))) }
            if !cost.required { parts.append(text("Optional")) }
            return parts.joined(separator: " · ")
        }

        @ViewBuilder private func totals(_ cost: NativePlanCostFigures) -> some View {
            if let value = cost.required {
                NativePlanFigureRow(title: "Required", value: value, id: "required", today: today)
            }
            if let value = cost.optional {
                NativePlanFigureRow(title: "Optional", value: value, id: "optional", today: today)
            }
            if let value = cost.refundable {
                NativePlanFigureRow(title: "Refundable deposits", value: value, id: "refundable", today: today)
            }
            if let value = cost.cash {
                NativePlanFigureRow(title: "Estimated", value: value, id: "estimated", today: today)
            }
            if !cost.complete {
                Text.shell("Partial: a price or a rate is missing.")
                    .foregroundStyle(Lumen.secondaryInk)
                    .accessibilityIdentifier("native.plan.partial")
            }
        }
    }
#endif
