#if os(iOS)
    import Foundation
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum NativeAnalyticsText {
        static func name(of scope: NativeAnalyticsScope, locale: Locale) -> String {
            guard let first = NativeFinancialDay.display(scope.period.start) else { return "" }
            switch scope.range {
            case .week: return OverviewPresentation.period(scope.period, locale: locale)
            case .month: return first.formatted(Date.FormatStyle(locale: locale).year().month(.abbreviated))
            case .year: return first.formatted(Date.FormatStyle(locale: locale).year())
            }
        }

        static func caption(
            status: NativeAnalyticsStatus, covered: FinancialDateRange, locale: Locale
        ) -> String {
            let localizer = Localizer(locale: locale)
            let dates = OverviewPresentation.period(covered, locale: locale)
            switch status {
            case .inProgress:
                let status = localizer("in progress")
                return status.prefix(1).localizedUppercase + status.dropFirst() + " · " + dates
            case .ended: return dates
            case .upcoming: return localizer("Upcoming") + " · " + dates
            }
        }

        static func amount(_ money: Money, estimated: Bool, signed: Bool = false, locale: Locale) -> String {
            (estimated ? "≈\u{00A0}" : "") + Localizer(locale: locale).money(money, signed: signed)
        }

        static func sentence(
            _ comparison: NativeAnalyticsWeekComparison, change time: NativeLifeTimeValue?, locale: Locale
        ) -> (shown: String, spoken: String) {
            let localizer = Localizer(locale: locale)
            let first = OverviewPresentation.period(comparison.first, locale: locale)
            let second = OverviewPresentation.period(comparison.second, locale: locale)
            guard !comparison.change.value.isZero else {
                let text = Localizer.endingOnce(localizer("Expense did not change from \(first) to \(second)."))
                return (text, text)
            }
            let rose = comparison.change.value.isPositive
            let magnitude = comparison.change.negatedIfRepresentable
            let money =
                OverviewPresentation.money(rose ? comparison.change : magnitude)
                .map { localizer.money($0, signed: false) } ?? ""
            let value = time.map { localizer.figure($0, as: .cost) } ?? (shown: money, spoken: money)
            let text = { (amount: String) in
                Localizer.endingOnce(
                    rose
                        ? localizer("Expense rose \(amount) from \(first) to \(second).")
                        : localizer("Expense fell \(amount) from \(first) to \(second)."))
            }
            guard comparison.estimates.change else { return (text(value.shown), text(value.spoken)) }
            return (text("≈\u{00A0}" + value.shown), text(localizer("life.about \(value.spoken)")))
        }
    }
#endif
