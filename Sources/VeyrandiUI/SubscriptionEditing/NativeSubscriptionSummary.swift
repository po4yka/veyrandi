#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeSubscriptionSummary: View {
        let plan: SubscriptionPlan
        let today: FinancialDate
        let scope: String
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        var body: some View {
            Section {
                LabeledContent {
                    Text(verbatim: hidden ? "••••" : plan.subscription.name).foregroundStyle(Color.primary)
                } label: {
                    Text.shell("Name")
                }
                LabeledContent {
                    price.foregroundStyle(Color.primary).monospacedDigit()
                } label: {
                    Text.shell("Price")
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("\(scope).price")
                if let schedule = plan.recurrence(on: today)?.terms.settings.schedule
                    ?? plan.recurrences.last?.terms.settings.schedule
                {
                    LabeledContent {
                        NativeBudgetCycleLabel(cycle: NativeSubscriptionFacts.cycle(schedule))
                            .foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Repeat every")
                    }
                    .accessibilityElement(children: .combine)
                }
                if let next = nextCharge {
                    LabeledContent {
                        Text(verbatim: NativePlanText.day(next, locale: locale)).foregroundStyle(Color.primary)
                    } label: {
                        Text.shell("Next charge")
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("\(scope).next")
                }
            }
        }

        private var charge: EstimateRange? {
            plan.terms(on: today)?.charge ?? plan.terms.last(where: { $0.metadata.state.hasFinancialEffect })?.charge
        }

        private var nextCharge: FinancialDate? {
            do {
                let window = try FinancialDateRange(start: max(today, plan.horizon.start), end: plan.horizon.end)
                return try plan.chargeDates(in: window).first
            } catch {
                return nil
            }
        }

        @ViewBuilder private var price: some View {
            let text = Localizer(locale: locale)
            if hidden {
                Text(verbatim: "••••")
            } else if let charge, let low = charge.low, let high = charge.high, low != high {
                Text(verbatim: "\(text.capitalAmount(low)) – \(text.capitalAmount(high))")
            } else if let target = charge?.target {
                Text(verbatim: text.capitalAmount(target))
            } else {
                Text.shell("Price not set")
            }
        }
    }
#endif
