import Foundation
public import SwiftUI
public import VeyrandiCore

/// The role of a run in a hero figure. The view maps roles to fonts and colors.
public enum HeroRole: Hashable, Sendable {
    /// Digits, separators, and the sign: Geist Bold with tabular digits in the label color. The digits and separators
    /// take the hero tracking; the sign keeps 0.
    case figure
    /// The currency symbol or code: Geist Medium at 0.58 of the digit size in the caption color.
    case symbol
}

public enum HeroRoleAttribute: AttributedStringKey {
    public typealias Value = HeroRole
    public static let name = "dev.po4yka.veyrandi.heroRole"
}

/// A hero figure (DESIGN.md §2): one amount on one line that shrinks as one unit.
public struct HeroFigure: View {
    public enum Size: Hashable, Sendable {
        /// 48 pt on a lead sheet.
        case lead
        /// 34 pt on a card in the page.
        case card
    }

    public enum Value: Hashable, Sendable {
        case amount(Money)
        case hidden(Currency)
    }

    let value: Value
    let size: Size
    /// True for a change, such as a difference, that shows a plus sign; false for a level, such as a balance.
    let signed: Bool
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .largeTitle) private var scale: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(_ value: Value, size: Size = .lead, signed: Bool = true) {
        self.value = value
        self.size = size
        self.signed = signed
    }

    /// The figure as the system currency format writes it, with a role on every run. The currency symbol and the
    /// unattributed space next to it are `.symbol`; digits, separators, and the sign are `.figure`. A hyphen-minus
    /// sign becomes U+2212. Hidden mode keeps the symbol in locale order and puts four dots in place of the number.
    /// The runs come from `LumenFigureParts`, so each figure has one formatter.
    public nonisolated static func parts(for value: Value, locale: Locale, signed: Bool = true) -> AttributedString {
        let (money, currency, hidden): (Money?, Currency, Bool) =
            switch value {
            case .amount(let money): (money, money.currency, false)
            case .hidden(let currency): (nil, currency, true)
            }
        var parts = LumenFigureParts.parts(money, currency: currency, hidden: hidden, signed: signed, locale: locale)
        for (role, range) in parts.runs[LumenFigureRoleAttribute.self] {
            parts[range][HeroRoleAttribute.self] = role == .symbol ? .symbol : .figure
            parts[range][LumenFigureRoleAttribute.self] = nil
        }
        return parts
    }

    public var body: some View {
        // A 0.3 floor: a higher floor, such as 0.9, truncates the figure instead of shrinking it.
        // The full height keeps the scale a response to width only; a short height proposal must not shrink it.
        Text(Self.styled(Self.parts(for: value, locale: locale, signed: signed), size: size, scale: scale))
            .lineLimit(1)
            .minimumScaleFactor(0.3)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(roll)
    }

    private var roll: ContentTransition {
        guard !reduceMotion, let value = Self.rollValue(value) else { return .identity }
        return .numericText(value: value)
    }

    /// The value that the digit roll counts to (DESIGN.md section 10, Amount update). Only the changed digits of a
    /// headline roll. A hidden figure has nothing to roll, so it changes in place.
    static func rollValue(_ value: Value) -> Double? {
        guard case .amount(let money) = value else { return nil }
        return (money.amount.decimalValue as NSDecimalNumber).doubleValue
    }

    /// The parts with their fonts, colors, and tracking; `scale` is the Dynamic Type factor of Large Title.
    static func styled(_ parts: AttributedString, size: Size, scale: CGFloat) -> AttributedString {
        let style: VeyrandiTypography.Style = size == .lead ? .heroLead : .hero
        let figure = VeyrandiTypography.font(style).monospacedDigit()
        let symbol = VeyrandiTypography.font(size == .lead ? .heroLeadSymbol : .heroSymbol)
        let tracking = VeyrandiTypography.tracking(style, scale: scale)
        var styled = parts
        for (role, range) in parts.runs[HeroRoleAttribute.self] {
            styled[range].font = role == .symbol ? symbol : figure
            styled[range].foregroundColor = role == .symbol ? Color.secondary : Color.primary
            styled[range].tracking = role == .symbol ? 0 : tracking
        }
        if let sign = styled.characters.firstIndex(where: { $0 == "+" || $0 == "\u{2212}" }) {
            styled[sign..<styled.characters.index(after: sign)].tracking = 0
        }
        return styled
    }
}
