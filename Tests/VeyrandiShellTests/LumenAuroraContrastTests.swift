#if os(iOS)
    import SwiftUI
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    @testable import VeyrandiUI

    /// The contrast gate of the three surface layers (DESIGN.md section 9, Surfaces, glass, and light): text and
    /// graphic marks on the open page, on a card, and on the veil, under the strongest aurora that can be behind
    /// them. A mix of two stops is darker than each of them, so each case goes around the full circle of mixes,
    /// as the `lumenAurora` shader makes them. A pair below its floor gets a new color in the token source; the
    /// floor does not change.
    @MainActor struct LumenAuroraContrastTests {
        /// A surface that text or a mark can be on.
        enum Surface: String, CaseIterable, Sendable {
            /// The page with the aurora on it.
            case page
            /// The opaque card: the veil with Reduce Transparency.
            case card
            /// The veil above the aurora.
            case veil
        }

        nonisolated static let moods: [LumenMood] = [.surplus, .deficit, .neutral]
        nonisolated static let styles: [UIUserInterfaceStyle] = [.light, .dark]

        /// Text keeps 4.5:1 on each surface over each aurora mix.
        @Test(arguments: moods, styles)
        func textKeepsItsContrast(mood: LumenMood, style: UIUserInterfaceStyle) {
            let traits = Self.traits(style, increased: false)
            #expect(Self.color(Lumen.veil, traits)[3] < 1, "The veil is translucent, so the aurora shows through it.")
            for (pair, lowest) in Self.lowest(of: Self.texts, mood: mood, traits: traits, strength: 1) {
                #expect(lowest >= 4.5, "The lowest contrast of the \(pair) is \(lowest).")
            }
        }

        /// A graphic mark keeps 3:1 on each surface over each aurora mix. A category color also keeps 3:1 on its
        /// tile and on the track; these two come from the opaque card color.
        @Test(arguments: moods, styles)
        func graphicMarksKeepTheirContrast(mood: LumenMood, style: UIUserInterfaceStyle) {
            let traits = Self.traits(style, increased: false)
            for (pair, lowest) in Self.lowest(of: Self.marks, mood: mood, traits: traits, strength: 1) {
                #expect(lowest >= 3, "The lowest contrast of the \(pair) is \(lowest).")
            }
            let card = Array(Self.color(Lumen.card, traits)[..<3])
            let scheme: ColorScheme = style == .dark ? .dark : .light
            for (name, category) in Self.categories {
                let mark = Self.color(category, traits)
                let tile = Self.color(Lumen.tile(category, in: scheme), traits)
                #expect(tile[3] == 1, "The tile mix is opaque.")
                let part = scheme == .dark ? 0.22 : 0.14
                for channel in 0..<3 {
                    let mixed = card[channel] * (1 - part) + mark[channel] * part
                    #expect(abs(tile[channel] - mixed) < 0.01, "The \(name) tile comes from the card.")
                }
                let onTile = Self.contrast(of: mark, on: Array(tile[..<3]))
                #expect(onTile >= 3, "The contrast of the \(name) on its tile is \(onTile).")
                for palette in NativePalette.allCases {
                    let track = Self.color(Lumen.track(OverviewColors(palette: palette).ink, in: scheme), traits)
                    #expect(track[3] == 1, "The track is opaque.")
                    let onTrack = Self.contrast(of: mark, on: Array(track[..<3]))
                    #expect(onTrack >= 3, "The contrast of the \(name) on the \(palette) track is \(onTrack).")
                }
            }
        }

        /// With Increase Contrast, text keeps 7:1 on each surface. The aurora has `LumenBackdrop.increasedContrast`
        /// of its strength; lower that value, down to 0, when a pair is below the floor.
        @Test(arguments: moods, styles)
        func increaseContrastKeepsTheTextFloor(mood: LumenMood, style: UIUserInterfaceStyle) {
            let traits = Self.traits(style, increased: true)
            let strength = LumenBackdrop.increasedContrast
            #expect((0...1).contains(strength))
            for (pair, lowest) in Self.lowest(of: Self.texts, mood: mood, traits: traits, strength: strength) {
                #expect(lowest >= 7, "The lowest contrast of the \(pair) with Increase Contrast is \(lowest).")
            }
        }

        /// The full aurora is below 7:1 for one text pair, so the strength for Increase Contrast is a real bound.
        @Test func increaseContrastNeedsTheWeakerAurora() {
            let traits = Self.traits(.light, increased: true)
            let pairs = Self.moods.flatMap { Self.lowest(of: Self.texts, mood: $0, traits: traits, strength: 1) }
            let lowest = pairs.map(\.1).min() ?? 0
            #expect(lowest < 7)
        }

        /// The system `.secondary` style is the system secondary label. In light appearance it is below the text
        /// floor on each surface, also on the opaque card, so text on these surfaces uses `Lumen.secondaryInk`.
        /// The known issue keeps each pair in the test record until no screen puts `.secondary` text there.
        @Test(arguments: moods, styles)
        func systemSecondaryTextKeepsItsContrast(mood: LumenMood, style: UIUserInterfaceStyle) {
            let traits = Self.traits(style, increased: false)
            let texts = [("system secondary text", Color(uiColor: .secondaryLabel))]
            withKnownIssue("The system secondary label is below 4.5:1 on each surface.") {
                for (pair, lowest) in Self.lowest(of: texts, mood: mood, traits: traits, strength: 1) {
                    #expect(lowest >= 4.5, "The lowest contrast of the \(pair) is \(lowest).")
                }
            } when: {
                style == .light
            }
        }

        /// The veil color set is opaque with Increase Contrast, in light and dark appearance.
        @Test(arguments: styles)
        func increaseContrastMakesTheVeilOpaque(style: UIUserInterfaceStyle) {
            #expect(Self.color(Lumen.veil, Self.traits(style, increased: true))[3] == 1)
        }

        @Test func reduceTransparencyMakesTheSurfaceOpaque() {
            #expect(Lumen.surface(reduceTransparency: true) == Lumen.card)
            #expect(Lumen.surface(reduceTransparency: false) == Lumen.veil)
        }

        // MARK: Colors

        /// The text colors that a screen puts on a surface: the secondary ink, the status colors, and each tint.
        private static var texts: [(String, Color)] {
            [
                ("secondary ink", Lumen.secondaryInk), ("income", Lumen.income), ("warning", Lumen.warning),
                ("overspend", Lumen.overspend),
            ] + NativePalette.allCases.map { ("\($0) tint", ShellTint.color(for: $0)) }
        }

        private static var categories: [(String, Color)] {
            CategoryColor.allCases.map { ("\($0) color", OverviewColors.category($0)) }
                + [("uncategorized color", OverviewColors.category(nil as CategoryColor?))]
        }

        /// The graphic marks: the chart ink and the neutral chart color of each palette, and each category color.
        private static var marks: [(String, Color)] {
            NativePalette.allCases.flatMap { palette -> [(String, Color)] in
                let colors = OverviewColors(palette: palette)
                return [("\(palette) chart ink", colors.ink), ("\(palette) chart neutral", colors.neutral)]
            } + categories
        }

        private static func traits(_ style: UIUserInterfaceStyle, increased: Bool) -> UITraitCollection {
            UITraitCollection {
                $0.userInterfaceStyle = style
                $0.accessibilityContrast = increased ? .high : .normal
            }
        }

        /// The encoded sRGB values and the opacity of a color for `traits`.
        private static func color(_ color: Color, _ traits: UITraitCollection) -> [Double] {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            UIColor(color).resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return [red, green, blue, alpha].map(Double.init)
        }

        // MARK: Calculation

        /// The lowest contrast of each color on each surface, as "name on the surface" pairs.
        private static func lowest(
            of colors: [(String, Color)], mood: LumenMood, traits: UITraitCollection, strength: Double
        ) -> [(String, Double)] {
            Surface.allCases.flatMap { surface -> [(String, Double)] in
                let grounds = Self.grounds(surface, mood: mood, traits: traits, strength: strength)
                return colors.map { name, color in
                    let ink = Self.color(color, traits)
                    return ("\(name) on the \(surface.rawValue)", grounds.map { contrast(of: ink, on: $0) }.min() ?? 0)
                }
            }
        }

        /// The opaque encoded colors that `surface` can have over the aurora of `mood` at `strength`.
        private static func grounds(
            _ surface: Surface, mood: LumenMood, traits: UITraitCollection, strength: Double
        ) -> [[Double]] {
            let card = color(Lumen.card, traits)
            switch surface {
            case .card: return [Array(card[..<3])]
            case .page: return page(mood, traits: traits, strength: strength)
            case .veil:
                let veil = color(Lumen.veil, traits)
                return page(mood, traits: traits, strength: strength).map { blend(veil, over: $0) }
            }
        }

        /// The encoded colors of the page under the strongest aurora, for each mix of the stops of a mood.
        private static func page(_ mood: LumenMood, traits: UITraitCollection, strength: Double) -> [[Double]] {
            let dark = traits.userInterfaceStyle == .dark
            let page = color(Lumen.page, traits)
            let stops = mood.stops.map { color($0, traits) }
            let limits = mood.limits(dark ? .dark : .light)
            let part = LumenBackdrop.crown * strength * (dark ? LumenBackdrop.dark : 1)
            var grounds: [[Double]] = []
            for step in 0..<360 {
                let hue = Double(step) * .pi / 180
                let weights = (0..<3).map { index -> Double in
                    let wave = 0.5 + 0.5 * cos(hue - Double(index) * 2 * .pi / 3)
                    return wave * wave / 1.125
                }
                // The shader can get encoded or linear colors; the layers above it always mix encoded values.
                for isLinear in [false, true] {
                    let alpha = (0..<3).reduce(0.0) { $0 + weights[$1] * limits[$1] * part }
                    grounds.append(
                        (0..<3).map { channel -> Double in
                            var value = (0..<3).reduce(0.0) {
                                let stop = stops[$1][channel]
                                return $0 + weights[$1] * limits[$1] * part * (isLinear ? linear(stop) : stop)
                            }
                            if isLinear, alpha > 0 { value = encoded(value / alpha) * alpha }
                            return value + page[channel] * (1 - alpha)
                        })
                }
            }
            return grounds
        }

        /// A color at its opacity above an opaque ground, in encoded values.
        private static func blend(_ color: [Double], over ground: [Double]) -> [Double] {
            (0..<3).map { color[$0] * color[3] + ground[$0] * (1 - color[3]) }
        }

        private static func contrast(of ink: [Double], on ground: [Double]) -> Double {
            let first = luminance(ground)
            let second = luminance(blend(ink, over: ground))
            return (max(first, second) + 0.05) / (min(first, second) + 0.05)
        }

        private static func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }

        private static func encoded(_ value: Double) -> Double {
            value <= 0.0031308 ? value * 12.92 : 1.055 * pow(value, 1 / 2.4) - 0.055
        }

        /// The relative luminance of an encoded sRGB color (WCAG 2.2).
        private static func luminance(_ color: [Double]) -> Double {
            0.2126 * linear(color[0]) + 0.7152 * linear(color[1]) + 0.0722 * linear(color[2])
        }
    }
#endif
