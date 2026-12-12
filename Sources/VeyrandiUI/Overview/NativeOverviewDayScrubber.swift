#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    struct NativeOverviewDayScrubber: View {
        let days: [NativeOverviewDay]
        @Binding var selection: FinancialDate?
        let parts: [NativeOverviewCategory]
        let tint: Color
        let figures: FigureRenderer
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
            let time = day.time(figures, parts: parts)
            let categoryParts = parts.indices.compactMap { index -> String? in
                let part = parts[index]
                guard part.complete, let money = OverviewPresentation.money(part.amount) else { return nil }
                let spoken =
                    time?.parts[index]?.spoken
                    ?? OverviewPresentation.spoken(money, estimated: part.isEstimated, locale: locale)
                return (part.name ?? Localizer(locale: locale)("Uncategorized")) + ", " + spoken
            }
            return
                ([
                    date.formatted(.dateTime.locale(locale).day().month()),
                    day.spokenAmount(locale: locale, figures: figures, parts: parts),
                ]
                + categoryParts)
                .joined(separator: ", ")
        }
    }

    extension NativeOverviewDay {
        func spokenAmount(locale: Locale, figures: FigureRenderer, parts: [NativeOverviewCategory]) -> String {
            guard complete, let amount = OverviewPresentation.money(netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            if let time = time(figures, parts: parts) { return time.spent.spoken }
            return OverviewPresentation.spoken(amount, estimated: expenseEstimated, locale: locale)
        }

        func peakText(locale: Locale, figures: FigureRenderer, parts: [NativeOverviewCategory]) -> String {
            guard complete, let amount = OverviewPresentation.money(netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            if let time = time(figures, parts: parts) { return time.spent.shown }
            let text = amount.amount.decimalValue.formatted(
                .currency(code: amount.currency.code).locale(locale).precision(.fractionLength(0)))
            return (expenseEstimated ? "≈\u{00A0}" : "") + text.replacingOccurrences(of: "-", with: "\u{2212}")
        }
    }
#endif
