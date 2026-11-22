#if os(iOS)
    import SwiftUI
    import Testing
    import VeyrandiApplication
    @testable import VeyrandiUI

    /// The secondary ink keeps 4.5:1 on the strongest aurora that page text can be on
    /// (docs/design/overview-visual-foundation.md, Concept). A mix of two stops is darker than each of them, so
    /// the test goes around the full circle of mixes, as the `lumenAurora` shader makes them.
    @MainActor struct LumenAuroraContrastTests {
        @Test(arguments: [LumenMood.surplus, .deficit, .neutral], [ColorScheme.light, .dark])
        func secondaryInkKeepsItsContrast(mood: LumenMood, scheme: ColorScheme) {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            let ink = Lumen.secondaryInk.resolve(in: environment)
            let lowest = Self.grounds(mood, in: environment).map { Self.contrast(of: ink, on: $0) }.min() ?? 0
            #expect(lowest >= 4.5, "The lowest contrast is \(lowest).")
        }

        /// Text on a veil keeps 4.5:1 over each aurora mix (DESIGN.md section 9, Surfaces, glass, and light).
        @Test(arguments: [LumenMood.surplus, .deficit, .neutral], [ColorScheme.light, .dark])
        func textKeepsItsContrastOnTheVeil(mood: LumenMood, scheme: ColorScheme) {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            let veil = Lumen.veil.resolve(in: environment)
            #expect(veil.opacity < 1, "The veil is translucent, so the aurora shows through it.")
            let grounds = Self.grounds(mood, in: environment).map { Self.blend(veil, over: $0) }
            let texts =
                [
                    ("secondary ink", Lumen.secondaryInk), ("income", Lumen.income), ("warning", Lumen.warning),
                    ("overspend", Lumen.overspend),
                ]
                + NativePalette.allCases.map { ("\($0) tint", ShellTint.color(for: $0)) }
            for (name, color) in texts {
                let ink = color.resolve(in: environment)
                let lowest = grounds.map { Self.contrast(of: ink, on: $0) }.min() ?? 0
                #expect(lowest >= 4.5, "The lowest contrast of the \(name) on the veil is \(lowest).")
            }
        }

        /// The veil color set is opaque with Increase Contrast, in light and dark appearance.
        @Test(arguments: [UIUserInterfaceStyle.light, .dark])
        func increaseContrastMakesTheVeilOpaque(style: UIUserInterfaceStyle) throws {
            let traits = UITraitCollection {
                $0.userInterfaceStyle = style; $0.accessibilityContrast = .high
            }
            let bundle = VeyrandiTypography.localizationBundle
            let veil = try #require(UIColor(named: "LumenVeil", in: bundle, compatibleWith: traits))
            #expect(veil.resolvedColor(with: traits).cgColor.alpha == 1)
        }

        @Test func reduceTransparencyMakesTheSurfaceOpaque() {
            #expect(Lumen.surface(reduceTransparency: true) == Lumen.card)
            #expect(Lumen.surface(reduceTransparency: false) == Lumen.veil)
        }

        /// The encoded colors of the page under the strongest aurora, for each mix of the stops of a mood.
        private static func grounds(_ mood: LumenMood, in environment: EnvironmentValues) -> [[Double]] {
            let scheme = environment.colorScheme
            let page = Lumen.page.resolve(in: environment)
            let stops = mood.stops.map { $0.resolve(in: environment) }
            let limits = mood.limits(scheme)
            let part = LumenBackdrop.crown * (scheme == .dark ? LumenBackdrop.dark : 1)
            var grounds: [[Double]] = []
            for step in 0..<360 {
                let hue = Double(step) * .pi / 180
                let weights = (0..<3).map { index -> Double in
                    let wave = 0.5 + 0.5 * cos(hue - Double(index) * 2 * .pi / 3)
                    return wave * wave / 1.125
                }
                // The shader can get encoded or linear colors; the layers above it always mix encoded values.
                for linear in [false, true] {
                    let alpha = (0..<3).reduce(0.0) { $0 + weights[$1] * limits[$1] * part }
                    grounds.append(
                        (0..<3).map { channel -> Double in
                            var color = (0..<3).reduce(0.0) {
                                $0 + weights[$1] * limits[$1] * part * Self.value(stops[$1], channel, linear)
                            }
                            if linear { color = Self.encoded(color / alpha) * alpha }
                            return color + Self.value(page, channel, false) * (1 - alpha)
                        })
                }
            }
            return grounds
        }

        /// A color at its opacity above an opaque ground, in encoded values.
        private static func blend(_ color: Color.Resolved, over ground: [Double]) -> [Double] {
            let cover = Double(color.opacity)
            return (0..<3).map { Self.value(color, $0, false) * cover + ground[$0] * (1 - cover) }
        }

        private static func contrast(of ink: Color.Resolved, on ground: [Double]) -> Double {
            let first = Self.luminance(ground)
            let second = Self.luminance(Self.blend(ink, over: ground))
            return (max(first, second) + 0.05) / (min(first, second) + 0.05)
        }

        private static func value(_ color: Color.Resolved, _ channel: Int, _ linear: Bool) -> Double {
            switch (channel, linear) {
            case (0, false): Double(color.red)
            case (1, false): Double(color.green)
            case (2, false): Double(color.blue)
            case (0, true): Double(color.linearRed)
            case (1, true): Double(color.linearGreen)
            default: Double(color.linearBlue)
            }
        }

        private static func encoded(_ value: Double) -> Double {
            value <= 0.0031308 ? value * 12.92 : 1.055 * pow(value, 1 / 2.4) - 0.055
        }

        /// The relative luminance of an encoded sRGB color (WCAG 2.2).
        private static func luminance(_ color: [Double]) -> Double {
            let values = color.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
            return 0.2126 * values[0] + 0.7152 * values[1] + 0.0722 * values[2]
        }
    }
#endif
