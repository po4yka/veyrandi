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

    public nonisolated static func spoken(_ money: Money, signed: Bool = false, locale: Locale) -> String {
        var style = Decimal.FormatStyle.Currency(code: money.currency.code, locale: locale)
            .precision(.fractionLength(money.currency.minorUnits))
        if signed { style = style.sign(strategy: .always(showZero: false)) }
        return money.amount.decimalValue.formatted(style.presentation(.fullName))
            .replacingOccurrences(of: "-", with: "\u{2212}", options: .anchored)
    }

    private nonisolated static func part(_ text: String, _ role: LumenFigureRole) -> AttributedString {
        var part = AttributedString(text)
        part[LumenFigureRoleAttribute.self] = role
        return part
    }
}

public extension View {
    func fittedFigure() -> some View {
        lineLimit(1)
            .minimumScaleFactor(0.1)
            .fixedSize(horizontal: false, vertical: true)
    }
}

public struct LumenMoneyText: View {
    public enum Size: Hashable, Sendable {
        case hero
        case card
        case row
    }

    let money: Money?
    let currency: Currency?
    let size: Size
    let signed: Bool
    let estimated: Bool
    let time: (shown: String, spoken: String)?
    let ink: Color
    @Environment(\.locale) private var locale
    @Environment(\.amountsHidden) private var hidden
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(
        money: Money?, currency: Currency? = nil, size: Size = .card, signed: Bool = false, estimated: Bool = false,
        time: (shown: String, spoken: String)? = nil, ink: Color = .primary
    ) {
        self.money = money
        self.currency = currency
        self.size = size
        self.signed = signed
        self.estimated = estimated
        self.time = time
        self.ink = ink
    }

    public var body: some View {
        if let time = time, !hidden {
            Text(styled(timeParts(time.shown)))
                .fittedFigure()
                .contentTransition(reduceMotion ? .identity : .numericText())
                .accessibilityLabel(Text(verbatim: time.spoken))
        } else if let currency = money?.currency ?? currency, money != nil || hidden {
            let figure = LumenFigureParts.parts(
                money, currency: currency, hidden: hidden, signed: signed, locale: locale)
            let parts = estimated && !hidden ? LumenFigureParts.estimate(figure) : figure
            Text(styled(parts))
                .fittedFigure()
                .contentTransition(roll)
                .accessibilityLabel(accessibilityText(currency))
        } else {
            Text("Unavailable", bundle: .presentation).font(minorFont).foregroundStyle(Lumen.secondaryInk)
        }
    }

    private var roll: ContentTransition {
        guard !reduceMotion, !hidden, let money else { return .identity }
        return .numericText(value: money.amount.doubleApproximation)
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
        let scale = size == .row ? 1 : Lumen.minorScale
        return Lumen.figureFont((points * scale).rounded(), weight: .medium, relativeTo: style)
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
            let full = role == .whole || size == .row
            runs[range].font = full ? wholeFont : minorFont
            runs[range].foregroundColor = full ? ink : Lumen.secondaryInk
            runs[range].tracking = role == .whole && size == .hero ? -1.6 : 0
        }
        if let sign = runs.characters.firstIndex(where: { $0 == "+" || $0 == "\u{2212}" }) {
            runs[sign..<runs.characters.index(after: sign)].tracking = 0
        }
        return runs
    }

    private func accessibilityText(_ currency: Currency) -> Text {
        guard !hidden else { return Text("Amounts are hidden", bundle: .presentation) }
        guard let money else { return Text("Unavailable", bundle: .presentation) }
        let spoken = LumenFigureParts.spoken(money, signed: signed, locale: locale)
        guard estimated else { return Text(verbatim: spoken) }
        return Text("About \(spoken)", bundle: .presentation)
    }
}

#if DEBUG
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
