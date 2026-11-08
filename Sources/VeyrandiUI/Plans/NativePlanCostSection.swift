#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// One labeled amount of a plan figure.
    struct NativePlanFigureRow: View {
        let title: LocalizedStringKey
        let value: Money
        let id: String

        var body: some View {
            LabeledContent {
                NativePlanAmount(value: value)
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.plan.figure.\(id)")
        }
    }

    /// The costs of a plan, its chosen option and their totals. The List of the page hosts the sheet.
    struct NativePlanCostSection: View {
        let plan: NativePlan
        let figures: NativePlanFigures?
        @Binding var sheet: NativePlanSheet?
        @Environment(\.nativeLifeSession) private var life
        @Environment(\.locale) private var locale

        private var writable: Bool { !plan.archived && life?.isSaving == false }

        var body: some View {
            Section {
                if plan.usesStatedEstimate {
                    LabeledContent {
                        if let estimate = plan.estimate {
                            NativePlanAmount(value: estimate)
                        } else {
                            Text.shell("Price not set")
                        }
                    } label: {
                        Text.shell("Estimate")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("native.plan.estimate")
                }
                ForEach(plan.costs) { costRow($0, figures: figures, option: nil) }
                if let chosen = plan.options.first(where: { $0.id == plan.selectedOption }) {
                    ForEach(chosen.costs) { costRow($0, figures: figures, option: chosen.id) }
                }
                if writable {
                    Button {
                        sheet = .cost(nil, option: nil)
                    } label: {
                        Text.shell("Add a cost")
                    }
                    .accessibilityIdentifier("native.plan.cost.add").nativeWriteControl()
                }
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
                        NativePlanAmount(value: line)
                    } else if let price = cost.price {
                        NativePlanAmount(value: price)
                    } else {
                        Text.shell("Price not set")
                    }
                } label: {
                    Text(verbatim: cost.name)
                    Text(verbatim: details(cost))
                }
            }
            .foregroundStyle(.primary)
            .disabled(!writable)
            .accessibilityIdentifier("native.plan.cost.\(cost.name)")
        }

        private func details(_ cost: NativePlanCost) -> String {
            let bundle = VeyrandiTypography.localizationBundle
            func text(_ key: String) -> String {
                String(localized: String.LocalizationValue(key), bundle: bundle, locale: locale)
            }
            var parts = [text(NativePlanText.costKind(cost.kind))]
            if cost.quantity > 1 { parts.append("× \(cost.quantity)") }
            if cost.frequency != .once { parts.append(text(NativePlanText.frequency(cost.frequency))) }
            if !cost.required { parts.append(text("Optional")) }
            return parts.joined(separator: " · ")
        }

        @ViewBuilder private func totals(_ cost: NativePlanCostFigures) -> some View {
            if let value = cost.required { NativePlanFigureRow(title: "Required", value: value, id: "required") }
            if let value = cost.optional { NativePlanFigureRow(title: "Optional", value: value, id: "optional") }
            if let value = cost.refundable {
                NativePlanFigureRow(title: "Refundable deposits", value: value, id: "refundable")
            }
            if let value = cost.cash { NativePlanFigureRow(title: "Estimated", value: value, id: "estimated") }
            if !cost.complete {
                Text.shell("Partial: a price or a rate is missing.")
                    .foregroundStyle(.secondary)
                    .accessibilityIdentifier("native.plan.partial")
            }
        }
    }
#endif
