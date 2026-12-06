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
            let life = figures.basis.flatMap { $0.expense(day.life)?.categories }
            let categoryParts = parts.compactMap { part -> String? in
                guard part.complete, let money = OverviewPresentation.money(part.amount) else { return nil }
                let hours = life.flatMap { part.hours(in: $0, among: parts) }
                let spoken =
                    hours.flatMap { figures.text(NativeFigure(.hours($0), as: .level)) }.map {
                        Localizer(locale: locale).estimate($0, if: part.isEstimated).spoken
                    }
                    ?? OverviewPresentation.spoken(money, estimated: part.isEstimated, locale: locale)
                return (part.name ?? Localizer(locale: locale)("Uncategorized")) + ", " + spoken
            }
            return
                ([
                    date.formatted(.dateTime.locale(locale).day().month()),
                    day.spokenAmount(locale: locale, figures: figures),
                ]
                + categoryParts)
                .joined(separator: ", ")
        }
    }

    extension NativeOverviewDay {
        func spokenAmount(locale: Locale, figures: FigureRenderer) -> String {
            guard complete, let amount = OverviewPresentation.money(netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            if let time = figures.spending(life, estimated: isEstimated) { return time.spoken }
            return OverviewPresentation.spoken(amount, estimated: isEstimated, locale: locale)
        }

        func peakText(locale: Locale, figures: FigureRenderer) -> String {
            guard complete, let amount = OverviewPresentation.money(netSpending) else {
                return Localizer(locale: locale)("Unavailable")
            }
            if let time = figures.spending(life, estimated: isEstimated) { return time.shown }
            let text = amount.amount.decimalValue.formatted(
                .currency(code: amount.currency.code).locale(locale).precision(.fractionLength(0)))
            return (isEstimated ? "≈\u{00A0}" : "") + text.replacingOccurrences(of: "-", with: "\u{2212}")
        }
    }
#endif
