#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The tokens of the Lumen foundation (docs/design/overview-visual-foundation.md). A screen that adopts Lumen
    /// reads its colors, radii, spacing, and figure fonts here, and adds no local value.
    enum Lumen {
        // MARK: Colors (docs/design/color-tokens.json, `lumen` section)

        /// The page under every card.
        static let page = Color("LumenPage", bundle: .module)
        /// The opaque card color: the veil with Reduce Transparency.
        static let card = Color("LumenCard", bundle: .module)
        /// The veil (DESIGN.md section 9): the card color at `veilAlpha` of the token source, so the aurora shows
        /// through. The color set is opaque with Increase Contrast.
        static let veil = Color("LumenVeil", bundle: .module)

        /// The fill of a content surface: the veil, or the opaque card with Reduce Transparency.
        static func surface(reduceTransparency: Bool) -> Color { reduceTransparency ? card : veil }
        /// Secondary text with a 4.5:1 floor in every mode.
        static let secondaryInk = Color("ShellSecondaryLabel", bundle: .module)
        static let income = Color("OverviewPositive", bundle: .module)
        static let warning = Color("OverviewWarning", bundle: .module)
        static let overspend = Color("OverviewNegative", bundle: .module)

        // MARK: Shape and space

        static let cardRadius: CGFloat = 30
        /// The corner radius of a row with its own veil; it agrees with the system selection shape of a list.
        static let rowRadius: CGFloat = 26
        static let innerRadius: CGFloat = 14
        /// The corner radius of a small chart bar.
        static let barRadius: CGFloat = 5
        static let pageMargin: CGFloat = 20
        static let cardPadding: CGFloat = 18
        static let cardGap: CGFloat = 12

        /// The part of the figure size that the minor units and the currency symbol take (DESIGN.md section 2).
        static let minorScale: CGFloat = 0.58

        // MARK: Figure fonts

        /// Geist at a size that grows with Dynamic Type, or the system font when Geist is missing.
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
                // The system text style keeps Dynamic Type when Geist is missing.
                return .system(style, weight: weight).monospacedDigit()
            }
            return Font.custom(face, size: size, relativeTo: style).monospacedDigit()
        }
    }

    /// The state of the month that the Lumen light shows. It never replaces a number or a word.
    enum LumenMood: Hashable, Sendable {
        /// Income is equal to or more than spending.
        case surplus
        /// Spending is more than income.
        case deficit
        /// No values to judge: empty, future, hidden, loading, or an error.
        case neutral

        /// The three stops of the light. The neutral mood has no mint, because mint tells a surplus; its third
        /// stop is a sky blue that no other mood has.
        var stops: [Color] {
            let names =
                switch self {
                case .surplus: ["LumenSurplusA", "LumenSurplusB", "LumenSurplusC"]
                case .deficit: ["LumenDeficitA", "LumenDeficitB", "LumenDeficitC"]
                case .neutral: ["LumenSurplusB", "LumenSurplusC", "LumenNeutralC"]
                }
            return names.map { Color($0, bundle: .module) }
        }

        /// The strongest field of each stop on the page: 92 % of the alpha at which the secondary ink still has
        /// 4.5:1 on it. Calculate the values again when a stop, the page, or the secondary ink changes.
        func limits(_ colorScheme: ColorScheme) -> [Double] {
            switch (self, colorScheme) {
            case (.surplus, .dark): [0.33, 0.45, 0.53]
            case (.surplus, _): [0.61, 0.32, 0.44]
            case (.deficit, .dark): [0.32, 0.40, 0.53]
            case (.deficit, _): [0.63, 0.32, 0.46]
            case (.neutral, .dark): [0.45, 0.53, 0.40]
            case (.neutral, _): [0.32, 0.44, 0.52]
            }
        }
    }

    extension Lumen {
        /// A chart column that is lit from its top: the full color at the cap and a softer foot, so a tall day
        /// reads first. `plain` gives one full color, for Increase Contrast.
        static func columnFill(_ color: Color, plain: Bool = false) -> LinearGradient {
            LinearGradient(colors: [color, color.opacity(plain ? 1 : 0.5)], startPoint: .top, endPoint: .bottom)
        }
    }

    extension LumenMood {
        /// The two colors of the lit threads of the hero current, from their start to their head. They are graphics,
        /// so each keeps 3:1 on the page in every mode; the aurora stops do not.
        func arc(tint: Color) -> [Color] {
            switch self {
            case .surplus: [Color("LumenArcSurplusB", bundle: .module), Color("LumenArcSurplusA", bundle: .module)]
            case .deficit: [Color("LumenArcDeficitB", bundle: .module), Color("LumenArcDeficitA", bundle: .module)]
            case .neutral: [tint, tint]
            }
        }
    }

    extension DifferenceCardContent {
        /// The mood of the Overview light. A hidden, empty, or unfinished value gives no judgment.
        var lumenMood: LumenMood {
            guard state == .values || state == .estimate, case .value(let money) = hero else { return .neutral }
            return money.amount.isNegative ? .deficit : .surplus
        }
    }
#endif
