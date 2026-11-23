#if os(iOS)
    import Testing
    import UIKit
    @testable import VeyrandiUI

    /// The small parts of a Lumen figure (the minor units, the separator, the symbol) use the secondary ink. The
    /// aurora and veil grounds are in `LumenAuroraContrastTests`; this test adds the opaque card, and the Increase
    /// Contrast ink at 7:1 on the card and on the veil, which Increase Contrast makes opaque.
    @MainActor struct LumenFigureContrastTests {
        @Test(arguments: [UIUserInterfaceStyle.light, .dark])
        func secondaryInkKeepsItsContrastOnTheCard(style: UIUserInterfaceStyle) throws {
            let ratio = try Self.contrast(ink: "ShellSecondaryLabel", on: "LumenCard", style: style, high: false)
            #expect(ratio >= 4.5, "The contrast of the secondary ink on the card is \(ratio).")
        }

        @Test(arguments: [UIUserInterfaceStyle.light, .dark], ["LumenCard", "LumenVeil", "LumenPage"])
        func increaseContrastInkKeepsSevenToOne(style: UIUserInterfaceStyle, ground: String) throws {
            let ratio = try Self.contrast(ink: "ShellSecondaryLabel", on: ground, style: style, high: true)
            #expect(ratio >= 7, "The Increase Contrast secondary ink on \(ground) is \(ratio).")
        }

        private static func contrast(ink: String, on ground: String, style: UIUserInterfaceStyle, high: Bool) throws
            -> Double
        {
            let traits = UITraitCollection {
                $0.userInterfaceStyle = style; $0.accessibilityContrast = high ? .high : .normal
            }
            let bundle = VeyrandiTypography.localizationBundle
            let back = try #require(UIColor(named: ground, in: bundle, compatibleWith: traits)).resolvedColor(
                with: traits)
            let front = try #require(UIColor(named: ink, in: bundle, compatibleWith: traits)).resolvedColor(
                with: traits)
            let base = Self.components(back)
            try #require(base.alpha == 1, "\(ground) is opaque in this appearance.")
            let text = Self.components(front)
            let blended = (0..<3).map { text.rgb[$0] * text.alpha + base.rgb[$0] * (1 - text.alpha) }
            let first = Self.luminance(base.rgb)
            let second = Self.luminance(blended)
            return (max(first, second) + 0.05) / (min(first, second) + 0.05)
        }

        private static func components(_ color: UIColor) -> (rgb: [Double], alpha: Double) {
            var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
            color.getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return ([Double(red), Double(green), Double(blue)], Double(alpha))
        }

        /// The relative luminance of an encoded sRGB color (WCAG 2.2).
        private static func luminance(_ color: [Double]) -> Double {
            let values = color.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * values[0] + 0.7152 * values[1] + 0.0722 * values[2]
        }
    }
#endif
