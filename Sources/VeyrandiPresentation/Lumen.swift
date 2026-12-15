public import SwiftUI
public import VeyrandiCore

public enum Lumen {
    public static let page = Color("LumenPage", bundle: .presentation)
    public static let card = Color("LumenCard", bundle: .presentation)
    public static let veil = Color("LumenVeil", bundle: .presentation)

    public static func surface(reduceTransparency: Bool) -> Color { reduceTransparency ? card : veil }
    public static func tile(_ color: Color, in colorScheme: ColorScheme) -> Color {
        card.mix(with: color, by: colorScheme == .dark ? 0.22 : 0.14, in: .device)
    }

    public static let secondaryInk = Color("ShellSecondaryLabel", bundle: .presentation)
    public static let income = Color("OverviewPositive", bundle: .presentation)
    public static let warning = Color("OverviewWarning", bundle: .presentation)
    public static let overspend = Color("OverviewNegative", bundle: .presentation)

    public static let cardRadius: CGFloat = 30
    public static let rowRadius: CGFloat = 26
    public static let innerRadius: CGFloat = 14
    public static let barRadius: CGFloat = 5
    public static let pageMargin: CGFloat = 20
    public static let cardPadding: CGFloat = 18
    public static let cardGap: CGFloat = 12

    public static let minorScale: CGFloat = 0.58

    @MainActor public static func figureFont(
        _ size: CGFloat, weight: Font.Weight, relativeTo style: Font.TextStyle
    ) -> Font {
        let face =
            switch weight {
            case .bold, .heavy, .black: "Geist-Bold"
            case .semibold: "Geist-SemiBold"
            default: "Geist-Medium"
            }
        guard VeyrandiTypography.availableFaces.contains(face) else {
            return .system(style, weight: weight).monospacedDigit()
        }
        return Font.custom(face, size: size, relativeTo: style).monospacedDigit()
    }

    public static func category(_ color: CategoryColor?) -> Color {
        let role: String
        switch color {
        case .housing: role = "Housing"
        case .eating: role = "Eating"
        case .fees: role = "Fees"
        case .groceries: role = "Groceries"
        case .transport: role = "Transport"
        case .travel: role = "Travel"
        case .subscriptions: role = "Subs"
        case .health: role = "Health"
        case nil: role = "Uncat"
        }
        return Color("OverviewCategory" + role, bundle: .presentation)
    }
}

public struct LumenTile: ShapeStyle {
    public let color: Color

    public init(color: Color) { self.color = color }

    public func resolve(in environment: EnvironmentValues) -> Color {
        Lumen.tile(color, in: environment.colorScheme)
    }
}

public enum LumenMood: Hashable, Sendable {
    case surplus
    case deficit
    case neutral
    case life

    public var stops: [Color] {
        let names =
            switch self {
            case .surplus: ["LumenSurplusA", "LumenSurplusB", "LumenSurplusC"]
            case .deficit: ["LumenDeficitA", "LumenDeficitB", "LumenDeficitC"]
            case .neutral: ["LumenSurplusB", "LumenSurplusC", "LumenNeutralC"]
            case .life: ["LumenLifeA", "LumenLifeB", "LumenLifeC"]
            }
        return names.map { Color($0, bundle: .presentation) }
    }

    public func limits(_ colorScheme: ColorScheme) -> [Double] {
        switch (self, colorScheme) {
        case (.surplus, .dark): [0.33, 0.45, 0.53]
        case (.surplus, _): [0.61, 0.32, 0.44]
        case (.deficit, .dark): [0.32, 0.40, 0.53]
        case (.deficit, _): [0.63, 0.32, 0.46]
        case (.neutral, .dark): [0.45, 0.53, 0.40]
        case (.neutral, _): [0.32, 0.44, 0.52]
        case (.life, .dark): [0.49, 0.49, 0.38]
        case (.life, _): [0.23, 0.26, 0.55]
        }
    }
}
