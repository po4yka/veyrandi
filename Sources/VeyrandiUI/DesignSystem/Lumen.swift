#if os(iOS)
    import SwiftUI
    import VeyrandiApplication
    import VeyrandiCore

    enum Lumen {
        static let page = Color("LumenPage", bundle: .module)
        static let card = Color("LumenCard", bundle: .module)
        static let veil = Color("LumenVeil", bundle: .module)

        static func surface(reduceTransparency: Bool) -> Color { reduceTransparency ? card : veil }
        static func tile(_ color: Color, in colorScheme: ColorScheme) -> Color {
            card.mix(with: color, by: colorScheme == .dark ? 0.22 : 0.14, in: .device)
        }

        static func track(_ ink: Color, in colorScheme: ColorScheme) -> Color {
            card.mix(with: ink, by: NativeChartStyle.trackOpacity(colorScheme), in: .device)
        }

        static let secondaryInk = Color("ShellSecondaryLabel", bundle: .module)
        static let income = Color("OverviewPositive", bundle: .module)
        static let warning = Color("OverviewWarning", bundle: .module)
        static let overspend = Color("OverviewNegative", bundle: .module)

        static let cardRadius: CGFloat = 30
        static let rowRadius: CGFloat = 26
        static let innerRadius: CGFloat = 14
        static let barRadius: CGFloat = 5
        static let pageMargin: CGFloat = 20
        static let cardPadding: CGFloat = 18
        static let cardGap: CGFloat = 12

        static let minorScale: CGFloat = 0.58

        @MainActor static func figureFont(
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
    }

    struct LumenTile: ShapeStyle {
        let color: Color

        func resolve(in environment: EnvironmentValues) -> Color {
            Lumen.tile(color, in: environment.colorScheme)
        }
    }

    struct LumenTrack: ShapeStyle {
        let ink: Color

        func resolve(in environment: EnvironmentValues) -> Color {
            Lumen.track(ink, in: environment.colorScheme)
        }
    }

    enum LumenMood: Hashable, Sendable {
        case surplus
        case deficit
        case neutral
        case life

        var stops: [Color] {
            let names =
                switch self {
                case .surplus: ["LumenSurplusA", "LumenSurplusB", "LumenSurplusC"]
                case .deficit: ["LumenDeficitA", "LumenDeficitB", "LumenDeficitC"]
                case .neutral: ["LumenSurplusB", "LumenSurplusC", "LumenNeutralC"]
                case .life: ["LumenLifeA", "LumenLifeB", "LumenLifeC"]
                }
            return names.map { Color($0, bundle: .module) }
        }

        func limits(_ colorScheme: ColorScheme) -> [Double] {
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

    extension Lumen {
        static func columnFill(_ color: Color, plain: Bool = false) -> LinearGradient {
            LinearGradient(colors: [color, color.opacity(plain ? 1 : 0.5)], startPoint: .top, endPoint: .bottom)
        }
    }

    extension LumenMood {
        func arc(tint: Color) -> [Color] {
            switch self {
            case .surplus: [Color("LumenArcSurplusB", bundle: .module), Color("LumenArcSurplusA", bundle: .module)]
            case .deficit: [Color("LumenArcDeficitB", bundle: .module), Color("LumenArcDeficitA", bundle: .module)]
            case .neutral, .life: [tint, tint]
            }
        }
    }

    extension DifferenceCardContent {
        var lumenMood: LumenMood {
            guard state == .values || state == .estimate else { return .neutral }
            switch hero {
            case .value(let money): return money.amount.isNegative ? .deficit : .surplus
            case .time(let value): return value.hours.isNegative ? .deficit : .surplus
            case .hidden, .word, .placeholder: return .neutral
            }
        }
    }
#endif
