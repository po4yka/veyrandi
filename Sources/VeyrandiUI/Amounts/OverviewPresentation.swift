#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    enum OverviewPresentation {
        static func money(_ quantity: ExactQuantity?) -> Money? {
            quantity?.quantizedMoney?.money
        }

        static func peak(_ quantity: ExactQuantity, estimated: Bool, locale: Locale) -> String? {
            guard let amount = quantity.wholeUnitMoney else { return nil }
            let text = amount.amount.decimalValue.formatted(
                .currency(code: amount.currency.code).locale(locale).precision(.fractionLength(0)))
            return (estimated ? "≈\u{00A0}" : "") + text.replacingOccurrences(of: "-", with: "\u{2212}")
        }

        static func spoken(_ money: Money, estimated: Bool, locale: Locale, signed: Bool = false) -> String {
            Localizer(locale: locale).spokenMoney(money, estimated: estimated, signed: signed)
        }

        static func wasRounded(_ quantity: ExactQuantity?) -> Bool {
            quantity?.quantizedMoney?.quantization.wasRounded == true
        }

        static func geometry(_ quantity: ExactQuantity?) -> Double {
            OverviewChartGeometry.value(quantity) ?? 0
        }

        static func geometry(_ money: Money?) -> Double {
            money.map(NativeChartValue.plotted) ?? 0
        }

        static func percentage(_ value: ExactDecimal?, locale: Locale, compact: Bool = false) -> String {
            guard let value else { return Localizer(locale: locale)("Unavailable") }
            let digits = compact ? 0 : 2
            return percentage(value.decimalValue, locale: locale, digits: digits...digits)
        }

        static func percentage(_ value: Decimal, locale: Locale, digits: ClosedRange<Int>) -> String {
            value.formatted(.percent.scale(1).locale(locale).precision(.fractionLength(digits)))
                .replacingOccurrences(of: "\u{00A0}", with: "\u{202F}")
        }

        static func month(containing date: Date) -> FinancialDateRange? {
            guard let day = NativeFinancialDay.from(date) else { return nil }
            return NativeStoryMonth(containing: day).periodIfAvailable
        }

        static func adjacentMonth(to date: Date, step: Int) -> Date? {
            guard let day = NativeFinancialDay.from(date) else { return nil }
            let month = NativeStoryMonth(containing: day)
            return month.adjacentIfAvailable(step: step)?.displayDate(in: .current)
        }

        static func monthLabel(_ date: Date, locale: Locale) -> String {
            let buddhist = locale.calendar.identifier == .buddhist
            let style = Date.FormatStyle(
                locale: locale, calendar: Calendar(identifier: buddhist ? .buddhist : .gregorian), timeZone: .current)
            return date.formatted(style.year().month(.abbreviated))
        }

        static func coveredPeriod(_ query: NativeOverviewQuery) -> FinancialDateRange {
            FinancialDateRange.ifValid(start: query.period.start, end: min(query.period.end, query.today))
                ?? query.period
        }

        static func period(_ period: FinancialDateRange, locale: Locale) -> String {
            guard let first = NativeFinancialDay.display(period.start),
                let last = NativeFinancialDay.display(period.end)
            else { return Localizer(locale: locale)("Unavailable") }
            return Date.IntervalFormatStyle(
                date: .abbreviated, time: .omitted, locale: locale, calendar: locale.calendar
            ).format(first..<last)
        }

        static func scope(_ range: FinancialDateRange, currency: Currency, time: Bool, locale: Locale) -> String {
            period(range, locale: locale) + (time ? "" : " · " + currency.code)
        }
    }

    struct OverviewAmount: View {
        let money: Money?
        var prominent = false
        var signed = false
        var estimated = false
        var time: (shown: String, spoken: String)?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden

        init(
            money: Money?, prominent: Bool = false, signed: Bool = false, estimated: Bool = false,
            time: (shown: String, spoken: String)? = nil
        ) {
            self.money = money
            self.prominent = prominent
            self.signed = signed
            self.estimated = estimated
            self.time = time
        }

        var body: some View {
            Group {
                if hidden {
                    Text(verbatim: "••••").accessibilityLabel(Text.shell("Amounts are hidden"))
                } else if let time = marked {
                    Text(verbatim: time.shown)
                } else if let money {
                    Text(
                        verbatim: (estimated ? "≈\u{00A0}" : "")
                            + Localizer(locale: locale).money(money, signed: signed)
                    )
                } else {
                    Text.shell("Unavailable")
                }
            }
            .font(Font.allo(.body, weight: prominent ? .medium : .regular))
            .foregroundStyle(.primary)
            .monospacedDigit()
            .accessibilityLabel(Text(verbatim: spoken))
            .fittedFigure()
        }
    }

    private extension OverviewAmount {
        var marked: (shown: String, spoken: String)? {
            time
        }

        var spoken: String {
            if hidden { return Localizer(locale: locale)("Amounts are hidden") }
            if let time = marked { return time.spoken }
            guard let money else { return Localizer(locale: locale)("Unavailable") }
            return OverviewPresentation.spoken(money, estimated: estimated, locale: locale, signed: signed)
        }
    }
#endif
