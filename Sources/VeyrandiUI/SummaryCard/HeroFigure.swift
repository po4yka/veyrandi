import Foundation
public import SwiftUI
public import VeyrandiCore
import VeyrandiPresentation

public enum HeroRole: Hashable, Sendable {
    case figure
    case symbol
}

public enum HeroRoleAttribute: AttributedStringKey {
    public typealias Value = HeroRole
    public static let name = "dev.po4yka.veyrandi.heroRole"
}

public struct HeroFigure: View {
    public enum Size: Hashable, Sendable {
        case lead
        case card
    }

    public enum Value: Hashable, Sendable {
        case amount(Money)
        case hidden(Currency)
    }

    let value: Value
    let size: Size
    let signed: Bool
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .largeTitle) private var scale: CGFloat = 1
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(_ value: Value, size: Size = .lead, signed: Bool = true) {
        self.value = value
        self.size = size
        self.signed = signed
    }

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
        Text(
            Self.styled(
                Self.parts(for: value, locale: locale, signed: signed), size: size, scale: scale, locale: locale)
        )
        .lineLimit(1)
        .minimumScaleFactor(0.3)
        .fixedSize(horizontal: false, vertical: true)
        .contentTransition(roll)
    }

    private var roll: ContentTransition {
        guard !reduceMotion, let value = Self.rollValue(value) else { return .identity }
        return .numericText(value: value)
    }

    static func rollValue(_ value: Value) -> Double? {
        guard case .amount(let money) = value else { return nil }
        return NativeChartValue.plotted(money)
    }

    static func styled(_ parts: AttributedString, size: Size, scale: CGFloat, locale: Locale) -> AttributedString {
        let style: VeyrandiTypography.Style = size == .lead ? .heroLead : .hero
        let figure = VeyrandiTypography.font(style).monospacedDigit()
        let symbol = VeyrandiTypography.font(size == .lead ? .heroLeadSymbol : .heroSymbol)
        let tracking = VeyrandiTypography.tracking(style, scale: scale, locale: locale)
        var styled = parts
        for (role, range) in parts.runs[HeroRoleAttribute.self] {
            styled[range].font = role == .symbol ? symbol : figure
            styled[range].foregroundColor =
                role == .symbol ? Color("ShellSecondaryLabel", bundle: .presentation) : Color.primary
            styled[range].tracking = role == .symbol ? 0 : tracking
        }
        if let sign = styled.characters.firstIndex(where: { $0 == "+" || $0 == "\u{2212}" }) {
            styled[sign..<styled.characters.index(after: sign)].tracking = 0
        }
        return styled
    }
}
