import Foundation
public import SwiftUI
import VeyrandiApplication
public import VeyrandiCore

public enum LumenFigureRole: Hashable, Sendable {
    case whole
    case minor
    case symbol
}

public enum LumenFigureRoleAttribute: AttributedStringKey {
    public typealias Value = LumenFigureRole
    public static let name = "dev.po4yka.veyrandi.lumenFigureRole"
}

public enum LumenFigureParts {
    public nonisolated static func parts(
        _ money: Money?, currency: Currency, hidden: Bool, signed: Bool, locale: Locale
    ) -> AttributedString {
        let amount = hidden ? Decimal.zero : (money?.amount.decimalValue ?? .zero)
        let style = Decimal.FormatStyle.Currency(code: currency.code, locale: locale)
            .precision(.fractionLength(currency.minorUnits))
            .sign(strategy: signed && !hidden ? .always(showZero: false) : .automatic)
        let formatted = amount.formatted(style.attributed)
        var result = AttributedString()
        var placedDots = false
        for run in formatted.runs {
            let piece = String(formatted[run.range].characters)
            let role: LumenFigureRole
            switch (run.numberPart, run.numberSymbol) {
            case (.integer?, _), (_, .groupingSeparator?): role = .whole
            case (.fraction?, _), (_, .decimalSeparator?): role = .minor
            case (_, .sign?): role = .whole
            default: role = .symbol
            }
            if hidden {
                guard role == .symbol || !placedDots else { continue }
                if role != .symbol {
                    placedDots = true
                    result += part("••••", .whole)
                    continue
                }
            }
            let text = run.numberSymbol == .sign ? piece.replacingOccurrences(of: "-", with: "\u{2212}") : piece
            result += part(text, role)
        }
        return result
    }

    public nonisolated static func estimate(_ parts: AttributedString) -> AttributedString {
        part("≈\u{00A0}", .symbol) + parts
    }

    private nonisolated static func part(_ text: String, _ role: LumenFigureRole) -> AttributedString {
        var part = AttributedString(text)
        part[LumenFigureRoleAttribute.self] = role
        return part
    }
}

#if os(iOS)
    private extension Text {
        func fittedLumenFigure() -> some View {
            lineLimit(1)
                .minimumScaleFactor(0.3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    struct LumenTimeText: View {
        let value: NativeLifeTimeValue
        var size: LumenMoneyText.Size = .card
        var estimated = false
        var signed = true
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            if !hidden { figure }
        }

        private var figure: some View {
            let text = Localizer(locale: locale)
            return Text(styled(text.lifeTime(value, signed: signed)))
                .fittedLumenFigure()
                .contentTransition(reduceMotion ? .identity : .numericText())
                .accessibilityLabel(Text(verbatim: spoken(text)))
        }

        private func spoken(_ text: Localizer) -> String {
            let long = text.lifeTimeLong(value, signed: signed)
            return estimated ? text("About \(long)") : long
        }

        private func styled(_ short: String) -> AttributedString {
            let (points, style, weight): (CGFloat, Font.TextStyle, Font.Weight) =
                switch size {
                case .hero: (60, .largeTitle, .bold)
                case .card: (28, .title2, .semibold)
                case .row: (17, .body, .semibold)
                }
            let minor = Lumen.figureFont((points * Lumen.minorScale).rounded(), weight: .medium, relativeTo: style)
            let cut = short.lastIndex { $0 == " " || $0 == "\u{00A0}" } ?? short.endIndex
            var figure = AttributedString(String(short[..<cut]))
            figure.font = Lumen.figureFont(points, weight: weight, relativeTo: style)
            var unit = AttributedString("\u{00A0}" + short[cut...].trimmingCharacters(in: .whitespacesAndNewlines))
            unit.font = minor
            unit.foregroundColor = Lumen.secondaryInk
            var lead = AttributedString(estimated ? "≈\u{00A0}" : "")
            lead.font = minor
            lead.foregroundColor = Lumen.secondaryInk
            return lead + figure + unit
        }
    }

    struct LumenMoneyText: View {
        enum Size: Hashable {
            case hero
            case card
            case row
        }

        let money: Money?
        var currency: Currency?
        var size: Size = .card
        var signed = false
        var estimated = false
        var time: (shown: String, spoken: String)?
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            if let time = time.map({ Localizer(locale: locale).estimate($0, if: estimated) }), !hidden {
                Text(styled(timeParts(time.shown)))
                    .fittedLumenFigure()
                    .accessibilityLabel(Text(verbatim: time.spoken))
            } else if let currency = money?.currency ?? currency, money != nil || hidden {
                let figure = LumenFigureParts.parts(
                    money, currency: currency, hidden: hidden, signed: signed, locale: locale)
                let parts = estimated && !hidden ? LumenFigureParts.estimate(figure) : figure
                Text(styled(parts))
                    .fittedLumenFigure()
                    .contentTransition(roll)
                    .accessibilityLabel(accessibilityText(currency))
            } else {
                Text.shell("Unavailable").font(minorFont).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var roll: ContentTransition {
            guard !reduceMotion, !hidden, let money else { return .identity }
            return .numericText(value: NativeChartValue.plotted(money))
        }

        private var pointSize: (CGFloat, Font.TextStyle, Font.Weight) {
            switch size {
            case .hero: (60, .largeTitle, .bold)
            case .card: (28, .title2, .semibold)
            case .row: (17, .body, .semibold)
            }
        }

        private var wholeFont: Font {
            let (points, style, weight) = pointSize
            return Lumen.figureFont(points, weight: weight, relativeTo: style)
        }

        private var minorFont: Font {
            let (points, style, _) = pointSize
            return Lumen.figureFont((points * Lumen.minorScale).rounded(), weight: .medium, relativeTo: style)
        }

        private func timeParts(_ shown: String) -> AttributedString {
            let mark = "\u{2248}\u{00A0}"
            var figure = AttributedString(shown.hasPrefix(mark) ? String(shown.dropFirst(mark.count)) : shown)
            figure[LumenFigureRoleAttribute.self] = .whole
            return shown.hasPrefix(mark) ? LumenFigureParts.estimate(figure) : figure
        }

        private func styled(_ parts: AttributedString) -> AttributedString {
            var runs = parts
            for (role, range) in parts.runs[LumenFigureRoleAttribute.self] {
                runs[range].font = role == .whole ? wholeFont : minorFont
                runs[range].foregroundColor = role == .whole ? Color.primary : Lumen.secondaryInk
                runs[range].tracking = role == .whole && size == .hero ? -1.6 : 0
            }
            if let sign = runs.characters.firstIndex(where: { $0 == "+" || $0 == "\u{2212}" }) {
                runs[sign..<runs.characters.index(after: sign)].tracking = 0
            }
            return runs
        }

        private func accessibilityText(_ currency: Currency) -> Text {
            guard !hidden else { return Text.shell("Amounts are hidden") }
            guard let money else { return Text.shell("Unavailable") }
            return Text(
                verbatim: OverviewPresentation.spoken(money, estimated: estimated, locale: locale, signed: signed))
        }
    }
#endif

#if os(iOS) && DEBUG
    private struct LumenMoneyTextStates: View {
        var body: some View {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    LumenMoneyText(money: money("1234.50", "EUR"), size: .hero)
                    LumenMoneyText(money: money("1234.50", "USD"), size: .card)
                    LumenMoneyText(money: money("1234.50", "RUB"), size: .card)
                    LumenMoneyText(money: money("123456", "JPY"), size: .card)
                    LumenMoneyText(money: money("12.345", "KWD"), size: .card)
                    LumenMoneyText(money: money("-412.80", "EUR"), size: .hero, signed: true)
                    LumenMoneyText(money: money("66.00", "EUR"), size: .card, estimated: true)
                    LumenMoneyText(money: money("1234.50", "CHF"), size: .card)
                    LumenMoneyText(money: money("987654321098.76", "EUR"), size: .hero)
                    LumenMoneyText(money: money("0", "EUR"), size: .card, signed: true)
                    LumenMoneyText(money: nil, currency: currency("EUR"), size: .card)
                    LumenMoneyText(money: money("1234.50", "EUR"), size: .card).environment(\.amountsHidden, true)
                }
                .padding(.horizontal, Lumen.pageMargin)
            }
            .background(Lumen.page)
        }

        private func currency(_ code: String) -> Currency? { Currency(supportedCode: code) }

        private func money(_ text: String, _ code: String) -> Money? {
            currency(code).flatMap { Money.ifValid(text, currency: $0) }
        }
    }

    #Preview("English") { LumenMoneyTextStates().environment(\.locale, Locale(identifier: "en_US")) }
    #Preview("Russian") { LumenMoneyTextStates().environment(\.locale, Locale(identifier: "ru_RU")) }
    #Preview("Russian, dark") {
        LumenMoneyTextStates().environment(\.locale, Locale(identifier: "ru_RU")).preferredColorScheme(.dark)
    }
#endif
