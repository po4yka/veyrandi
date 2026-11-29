#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    extension NativeCashBudgetMoveForm {
        @ViewBuilder func previewSection(_ value: NativeCashBudgetMovePreview) -> some View {
            Section {
                beforeAfter("From envelope", value.sourceBefore, value.sourceAfter)
                beforeAfter("To envelope", value.destinationBefore, value.destinationAfter)
                if !hidden {
                    if let shortfall = value.newShortfall { money("New target shortfall", shortfall) }
                    if value.breachesMinimumReserve { Text.shell("This move goes below the minimum reserve.") }
                    if value.backingShortage.isPositive {
                        money(
                            "Funding shortage", value.backingShortage,
                            identifier: "native.budget.cash.move.shortage")
                    }
                }
            }
        }

        func beforeAfter(_ title: LocalizedStringKey, _ before: Money, _ after: Money) -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    let format = Localizer(locale: inputLocale)
                    Text(verbatim: format.money(before) + " → " + format.money(after)).monospacedDigit()
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine)
        }

        func money(_ title: LocalizedStringKey, _ value: Money, identifier: String = "") -> some View {
            LabeledContent {
                if hidden {
                    Text.shell("Amounts are hidden")
                } else {
                    Text(verbatim: Localizer(locale: inputLocale).money(value)).monospacedDigit()
                }
            } label: {
                Text.shell(title)
            }
            .accessibilityElement(children: .combine).accessibilityIdentifier(identifier)
        }

        func periodTitle(_ range: FinancialDateRange) -> String {
            guard let start = NativeFinancialDay.display(range.start), let end = NativeFinancialDay.display(range.end)
            else { return "" }
            return start.formatted(.dateTime.locale(inputLocale).year().month().day()) + " – "
                + end.formatted(.dateTime.locale(inputLocale).year().month().day())
        }
    }

#endif
