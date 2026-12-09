import Foundation
import VeyrandiApplication
import VeyrandiCore

extension Localizer {
    func lifeTime(_ value: NativeLifeTimeValue, signed: Bool = false) -> String {
        lifeTime(value.number.decimalValue, unit: value.unit, signed: signed)
    }

    func lifeTime(_ decimal: Decimal, unit: NativeLifeTimeUnit, signed: Bool = false) -> String {
        let style = Decimal.FormatStyle.number.locale(locale).precision(.fractionLength(0...1))
        let digits = decimal.formatted(style).replacingOccurrences(of: "-", with: "\u{2212}")
        let number = (signed && decimal > 0 ? "+" : "") + digits
        switch unit {
        case .minutes: return self("\(number) min")
        case .hours: return self("\(number) h")
        case .days: return self("\(number) d")
        }
    }

    func lifeTimeLong(_ value: NativeLifeTimeValue, signed: Bool = false) -> String {
        let decimal = value.number.decimalValue
        let magnitude = decimal.magnitude
        let count = NSDecimalNumber(decimal: magnitude).intValue
        let sign = decimal < 0 ? "\u{2212}" : signed && decimal > 0 ? "+" : ""
        guard Decimal(count) == magnitude else {
            let number = magnitude.formatted(.number.locale(locale).precision(.fractionLength(0...1)))
            let days = self("life.days.fraction \(number)")
            return sign + (value.unit == .days ? days : self("life.hours.fraction \(number)"))
        }
        switch value.unit {
        case .minutes: return sign + self("\(count) minutes")
        case .hours: return sign + self("\(count) hours")
        case .days: return sign + self("\(count) days")
        }
    }

    func lifeTimeLimit(_ value: NativeLifeTimeValue) -> String {
        let decimal = value.number.decimalValue
        let magnitude = decimal.magnitude
        let count = NSDecimalNumber(decimal: magnitude).intValue
        let sign = decimal < 0 ? "\u{2212}" : ""
        guard Decimal(count) == magnitude else {
            let number = magnitude.formatted(.number.locale(locale).precision(.fractionLength(0...1)))
            let days = value.unit == .days
            return sign
                + (days ? self("life.limit.days.fraction \(number)") : self("life.limit.hours.fraction \(number)"))
        }
        switch value.unit {
        case .minutes: return sign + self("life.limit.minutes \(count)")
        case .hours: return sign + self("life.limit.hours \(count)")
        case .days: return sign + self("life.limit.days \(count)")
        }
    }

    func figure(_ value: NativeLifeTimeValue, as meaning: NativeFigure.Meaning) -> (shown: String, spoken: String) {
        switch meaning {
        case .cost:
            let minus = "\u{2212}"
            return (
                lifeTime(value).replacingOccurrences(of: minus, with: ""),
                lifeTimeLong(value).replacingOccurrences(of: minus, with: "")
            )
        case .income:
            let short = lifeTime(value, signed: true)
            let long = lifeTimeLong(value, signed: true)
            return (self("equivalent of \(short)"), self("equivalent of \(long)"))
        case .change:
            return (lifeTime(value, signed: true), lifeTimeLong(value, signed: true))
        case .level:
            return (lifeTime(value), lifeTimeLong(value))
        }
    }

    func estimate(
        _ time: (shown: String, spoken: String), if estimated: Bool, within phrase: Bool = false
    ) -> (shown: String, spoken: String) {
        guard estimated, !time.shown.hasPrefix("\u{2248}") else { return time }
        let equivalent = self("equivalent of \("")")
        let value = time.spoken.hasPrefix(equivalent) ? String(time.spoken.dropFirst(equivalent.count)) : time.spoken
        let spoken = phrase ? self("life.about \(value)") : self("About \(value)")
        return ("\u{2248}\u{00A0}" + time.shown, spoken)
    }

    func lifeOfYours(_ value: NativeLifeTimeValue) -> String {
        let magnitude = value.number.decimalValue.magnitude
        let count = NSDecimalNumber(decimal: magnitude).intValue
        let sign = value.number.decimalValue < 0 ? "\u{2212}" : ""
        guard Decimal(count) == magnitude else {
            let number = magnitude.formatted(.number.locale(locale).precision(.fractionLength(0...1)))
            let days = value.unit == .days
            return sign + (days ? self("\(number) days of your life") : self("\(number) hours of your life"))
        }
        switch value.unit {
        case .minutes: return sign + self("\(count) minutes of your life")
        case .hours: return sign + self("\(count) hours of your life")
        case .days: return sign + self("\(count) days of your life")
        }
    }
}
