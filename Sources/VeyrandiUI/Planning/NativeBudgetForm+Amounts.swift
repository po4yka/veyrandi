#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeBudgetForm {
        var texts: NativeBudgetFormAmounts.Texts {
            .init(limit: limitText, cap: capText, envelopes: envelopeTexts)
        }

        var amounts: NativeBudgetAmounts? {
            NativeBudgetFormAmounts.save(input, texts: texts, locale: inputLocale, minimums: minimums)
        }

        var minimums: [EntityID<BudgetRule>: Money] {
            NativeBudgetPreparation.envelopeMinimumsIfAvailable(checkInput) ?? [:]
        }

        var saveReasons: [EntityID<BudgetRule>: NativeBudgetFormAmounts.ReasonText] {
            NativeBudgetFormAmounts.reasonTexts(
                checkInput, texts: texts, locale: inputLocale, minimums: minimums,
                shown: .init(
                    categories: ledger.book?.catalog.categories ?? [], locale: displayLocale, hidden: hidden))
        }

        var saveReason: String? { NativeBudgetFormAmounts.first(saveReasons, in: input) }

        var rawContent: NativePlanningDraftContent? {
            var value = input; value.cycle = effectiveCycle(value)
            return .budget(value, limitText: limitText, capText: capText, envelopeTexts: envelopeTexts)
        }

        var checkInput: NativeBudgetInput {
            var value = input; value.cycle = effectiveCycle(value)
            return value
        }

        var checkAmounts: NativeBudgetAmounts? {
            NativeBudgetFormAmounts.check(input, texts: texts, locale: inputLocale)
        }

        var envelopeTotal: some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else if let total = NativeBudgetFormAmounts.total(input, texts: texts, locale: inputLocale) {
                    Text(verbatim: Localizer(locale: inputLocale).money(total)).monospacedDigit()
                } else {
                    Text.shell("Unavailable")
                }
            } label: {
                Text.shell("Budget limit")
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("native.budget.limit.total")
        }
    }

#endif
