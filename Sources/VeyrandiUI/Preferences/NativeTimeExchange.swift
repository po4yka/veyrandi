#if os(iOS)
    import Foundation
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation

    struct NativeTimeExchange {
        var title: String?
        let money: Money
        let hours: ExactRational
        let life: String?

        static func money(_ text: String, currency: Currency, locale: Locale) -> Money? {
            do {
                let money = try LocalizedMoneyInput.parse(complete(text, locale), currency: currency, locale: locale)
                return money.isNegative ? nil : money
            } catch { return nil }
        }

        static func money(forMinutes text: String, at rate: MoneyTimeRate, locale: Locale) -> Money? {
            number(text, locale: locale).flatMap { rate.shownMoney(forMinutes: $0) }
        }

        static func hours(of money: Money, at rate: MoneyTimeRate) -> ExactRational? {
            do { return try rate.hours(for: money) } catch { return nil }
        }

        static func hours(forMinutes text: String, locale: Locale) -> ExactRational? {
            do {
                return try number(text, locale: locale).map {
                    try ExactRational($0).divided(by: ExactRational(ExactDecimal(integer: 60)))
                }
            } catch { return nil }
        }

        func minutes(locale: Locale) -> String? {
            do {
                return try hours.multiplied(by: ExactRational(ExactDecimal(integer: 60)))
                    .quantized(using: .init(scale: 1)).value.decimalValue
                    .formatted(.number.locale(locale).grouping(.never).precision(.fractionLength(0...1)))
            } catch { return nil }
        }

        static func minutesPerUnit(_ rate: MoneyTimeRate, locale: Locale) -> String? {
            let minutes: ExactRational
            do { minutes = try rate.minutesForOneUnit() } catch { return nil }
            let fraction = minutes.canonicalNumerator + "/" + minutes.canonicalDenominator
            do {
                let rounded = try minutes.quantized(using: .init(scale: 6)).value
                guard rounded.isPositive else { return fraction }
                return rounded.decimalValue.formatted(.number.locale(locale).precision(.fractionLength(0...6)))
            } catch { return fraction }
        }

        private static func number(_ text: String, locale: Locale) -> ExactDecimal? {
            do {
                let number = try NativeLocalizedDecimalInput.parse(
                    complete(text, locale), maximumFractionDigits: 128, localeIdentifier: locale.identifier)
                return number.isNegative ? nil : number
            } catch { return nil }
        }

        private static func complete(_ text: String, _ locale: Locale) -> String {
            let separator = locale.decimalSeparator ?? "."
            return text.hasSuffix(separator) ? String(text.dropLast(separator.count)) : text
        }
    }
#endif
