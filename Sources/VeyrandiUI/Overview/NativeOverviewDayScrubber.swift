#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    /// The day scrubber under the daily columns: a slider over the days that can be selected. It is the accessible
    /// form of the scrub; its label stays for VoiceOver.
    struct NativeOverviewDayScrubber: View {
        let days: [NativeOverviewDay]
        @Binding var selection: FinancialDate?
        let parts: [NativeOverviewCategory]
        let tint: Color
        @Environment(\.locale) private var locale

        var body: some View {
            if !days.isEmpty {
                Slider(
                    value: Binding(
                        get: { Double(days.firstIndex { $0.date == selection } ?? 0) },
                        set: { selection = days[min(days.count - 1, max(0, Int($0)))].date }
                    ), in: 0...Double(max(1, days.count - 1)), step: 1
                ) {
                    Text.shell("Select a day")
                }
                .labelsHidden().tint(tint)
                .accessibilityValue(Text(verbatim: selectedLabel))
                .accessibilityIdentifier("native.overview.daySelection")
            }
        }

        private var selectedLabel: String {
            guard let day = days.first(where: { $0.date == selection }) ?? days.first,
                let date = NativeFinancialDay.display(day.date)
            else { return "" }
            let categoryParts = parts.compactMap { part -> String? in
                guard part.complete, let money = OverviewPresentation.money(part.amount) else { return nil }
                return (part.name ?? Localizer(locale: locale)("Uncategorized")) + ", "
                    + OverviewPresentation.spoken(money, estimated: part.isEstimated, locale: locale)
            }
            return
                ([date.formatted(.dateTime.locale(locale).day().month()), day.spokenAmount(locale: locale)]
                + categoryParts)
                .joined(separator: ", ")
        }
    }

    extension NativeOverviewDay {
        /// The spoken amount of the day, or "Unavailable".
        func spokenAmount(locale: Locale) -> String {
            guard complete, let amount = OverviewPresentation.money(netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            return OverviewPresentation.spoken(amount, estimated: isEstimated, locale: locale)
        }

        /// The amount of the day in whole units, as the axis: the callout of a scrub and of a clipped column.
        /// The readout keeps the exact value.
        func peakText(locale: Locale) -> String {
            guard complete, let amount = OverviewPresentation.money(netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            let text = amount.amount.decimalValue.formatted(
                .currency(code: amount.currency.code).locale(locale).precision(.fractionLength(0)))
            // A negative amount uses the minus sign, as the axis and every other amount.
            return (isEstimated ? "≈\u{00A0}" : "") + text.replacingOccurrences(of: "-", with: "\u{2212}")
        }
    }
#endif
