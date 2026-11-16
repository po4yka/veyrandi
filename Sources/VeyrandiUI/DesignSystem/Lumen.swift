#if os(iOS)
    import SwiftUI
    import VeyrandiCore

    /// The tokens of the Lumen foundation (docs/design/overview-visual-foundation.md). A screen that adopts Lumen
    /// reads its colors, radii, spacing, and figure fonts here, and adds no local value.
    enum Lumen {
        // MARK: Colors (docs/design/color-tokens.json, `lumen` section)

        /// The page under every card.
        static let page = Color("LumenPage", bundle: .module)
        /// An opaque card.
        static let card = Color("LumenCard", bundle: .module)
        /// Secondary text with a 4.5:1 floor in every mode.
        static let secondaryInk = Color("ShellSecondaryLabel", bundle: .module)
        static let income = Color("OverviewPositive", bundle: .module)
        static let warning = Color("OverviewWarning", bundle: .module)
        static let overspend = Color("OverviewNegative", bundle: .module)

        // MARK: Shape and space

        static let cardRadius: CGFloat = 26
        static let innerRadius: CGFloat = 14
        static let pageMargin: CGFloat = 20
        static let cardPadding: CGFloat = 18
        static let cardGap: CGFloat = 14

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

        /// The three stops of the light, from the brightest to the softest.
        func stops(tint: Color) -> [Color] {
            switch self {
            case .surplus:
                [
                    Color("LumenSurplusA", bundle: .module), Color("LumenSurplusB", bundle: .module),
                    Color("LumenSurplusC", bundle: .module),
                ]
            case .deficit:
                [
                    Color("LumenDeficitA", bundle: .module), Color("LumenDeficitB", bundle: .module),
                    Color("LumenDeficitC", bundle: .module),
                ]
            case .neutral:
                [tint.opacity(0.42), tint.opacity(0.26), tint.opacity(0.12)]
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
