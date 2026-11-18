#if os(iOS)
    import SwiftUI
    import Testing
    @testable import VeyrandiUI

    /// The secondary ink keeps 4.5:1 on the strongest aurora that page text can be on
    /// (docs/design/overview-visual-foundation.md, Concept). A mix of two stops is darker than each of them, so
    /// the test goes around the full circle of mixes, as the `lumenAurora` shader makes them.
    @MainActor struct LumenAuroraContrastTests {
        @Test(arguments: [LumenMood.surplus, .deficit, .neutral], [ColorScheme.light, .dark])
        func secondaryInkKeepsItsContrast(mood: LumenMood, scheme: ColorScheme) {
            var environment = EnvironmentValues()
            environment.colorScheme = scheme
            let page = Lumen.page.resolve(in: environment)
            let ink = Lumen.secondaryInk.resolve(in: environment)
            let stops = mood.stops.map { $0.resolve(in: environment) }
            let limits = mood.limits(scheme)
            let part = LumenBackdrop.crown * (scheme == .dark ? LumenBackdrop.dark : 1)
            var lowest = Double.infinity
            for step in 0..<360 {
                let hue = Double(step) * .pi / 180
                let weights = (0..<3).map { index -> Double in
                    let wave = 0.5 + 0.5 * cos(hue - Double(index) * 2 * .pi / 3)
                    return wave * wave / 1.125
                }
                // The shader can get encoded or linear colors; the layers above it always mix encoded values.
                for linear in [false, true] {
                    let alpha = (0..<3).reduce(0.0) { $0 + weights[$1] * limits[$1] * part }
                    let ground = (0..<3).map { channel -> Double in
                        var color = (0..<3).reduce(0.0) {
                            $0 + weights[$1] * limits[$1] * part * Self.value(stops[$1], channel, linear)
                        }
                        if linear { color = Self.encoded(color / alpha) * alpha }
                        return color + Self.value(page, channel, false) * (1 - alpha)
                    }
                    let cover = Double(ink.opacity)
                    let text = (0..<3).map { Self.value(ink, $0, false) * cover + ground[$0] * (1 - cover) }
                    let first = Self.luminance(ground)
                    let second = Self.luminance(text)
                    lowest = min(lowest, (max(first, second) + 0.05) / (min(first, second) + 0.05))
                }
            }
            #expect(lowest >= 4.5, "The lowest contrast is \(lowest).")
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
