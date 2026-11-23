import Foundation
public import SwiftUI
public import VeyrandiCore

/// The role of a run in a Lumen figure: the whole part is the magnitude; the minor units and the symbol are smaller.
public enum LumenFigureRole: Hashable, Sendable {
    case whole
    case minor
    case symbol
}

public enum LumenFigureRoleAttribute: AttributedStringKey {
    public typealias Value = LumenFigureRole
    public static let name = "dev.po4yka.veyrandi.lumenFigureRole"
}

/// The text runs of an exact amount, each with its role. The value is final: the view does not round.
public enum LumenFigureParts {
    /// The runs of `money` in `locale`. A hidden amount keeps the symbol in locale order and shows `••••` with no
    /// sign. A negative sign is U+2212. The sign takes the role of the digits (owner decision 2026-11-22).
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

    /// An estimate: "≈" and a no-break space before the parts, in the symbol role. Give no mark to a hidden amount.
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
    /// An exact amount in the Lumen figure style: the whole part in full ink, the minor units and the symbol at
    /// 0.58 of the size in secondary ink, tabular digits, one line. A changed value rolls its digits.
    struct LumenMoneyText: View {
        enum Size: Hashable {
            /// The lead figure of a screen.
            case hero
            /// The figure of a card.
            case card
            /// A figure in a row or a readout.
            case row
        }

        let money: Money?
        var currency: Currency?
        var size: Size = .card
        var signed = false
        var estimated = false
        @Environment(\.locale) private var locale
        @Environment(\.amountsHidden) private var hidden
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            if let currency = money?.currency ?? currency, money != nil || hidden {
                let figure = LumenFigureParts.parts(
                    money, currency: currency, hidden: hidden, signed: signed, locale: locale)
                let parts = estimated && !hidden ? LumenFigureParts.estimate(figure) : figure
                Text(styled(parts))
                    .lineLimit(1)
                    .minimumScaleFactor(0.3)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(roll)
                    .accessibilityLabel(accessibilityText(currency))
            } else {
                Text.shell("Unavailable").font(minorFont).foregroundStyle(Lumen.secondaryInk)
            }
        }

        private var roll: ContentTransition {
            guard !reduceMotion, !hidden, let money else { return .identity }
            // The Double is an animation hint only; the text stays exact.
            return .numericText(value: (money.amount.decimalValue as NSDecimalNumber).doubleValue)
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

        private func styled(_ parts: AttributedString) -> AttributedString {
            // The secondary ink color set has its own Increase Contrast value, so the small parts follow that setting.
            var runs = parts
            for (role, range) in parts.runs[LumenFigureRoleAttribute.self] {
                runs[range].font = role == .whole ? wholeFont : minorFont
                runs[range].foregroundColor = role == .whole ? Color.primary : Lumen.secondaryInk
                runs[range].tracking = role == .whole && size == .hero ? -1.6 : 0
            }
            // The sign keeps its own width, as in the hero figure.
            if let sign = runs.characters.firstIndex(where: { $0 == "+" || $0 == "\u{2212}" }) {
                runs[sign..<runs.characters.index(after: sign)].tracking = 0
            }
            return runs
        }

        private func accessibilityText(_ currency: Currency) -> Text {
            guard !hidden else { return Text.shell("Amounts are hidden") }
            guard let money else { return Text.shell("Unavailable") }
            // The spoken amount is its own text: the full currency name, and "About" for an estimate.
            return Text(
                verbatim: OverviewPresentation.spoken(money, estimated: estimated, locale: locale, signed: signed))
        }
    }
#endif

#if os(iOS) && DEBUG
    /// The figure states of the Lumen split on the open page, with synthetic amounts.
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

        private func currency(_ code: String) -> Currency? { try? Currency(code: code) }

        private func money(_ text: String, _ code: String) -> Money? {
            currency(code).flatMap { try? Money(text, currency: $0) }
        }
    }

    #Preview("English") { LumenMoneyTextStates().environment(\.locale, Locale(identifier: "en_US")) }
    #Preview("Russian") { LumenMoneyTextStates().environment(\.locale, Locale(identifier: "ru_RU")) }
    #Preview("Russian, dark") {
        LumenMoneyTextStates().environment(\.locale, Locale(identifier: "ru_RU")).preferredColorScheme(.dark)
    }
#endif
