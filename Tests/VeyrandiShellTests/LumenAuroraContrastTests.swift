#if os(iOS)
    import SwiftUI
    import Testing
    import VeyrandiApplication
    import VeyrandiCore
    import VeyrandiPresentation
    @testable import VeyrandiUI

    @MainActor struct LumenAuroraContrastTests {
        enum Surface: String, CaseIterable, Sendable {
            case page
            case card
            case veil
        }

        nonisolated static let moods: [LumenMood] = [.surplus, .deficit, .neutral, .life]
        nonisolated static let styles: [UIUserInterfaceStyle] = [.light, .dark]

        @Test(arguments: moods, styles)
        func textKeepsItsContrast(mood: LumenMood, style: UIUserInterfaceStyle) {
            let traits = Self.traits(style, increased: false)
            #expect(Self.color(Lumen.veil, traits)[3] < 1, "The veil is translucent, so the aurora shows through it.")
            for (pair, lowest) in Self.lowest(of: Self.texts, mood: mood, traits: traits, strength: 1) {
                #expect(lowest >= 4.5, "The lowest contrast of the \(pair) is \(lowest).")
            }
        }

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

        @Test(arguments: moods, styles)
        func increaseContrastKeepsTheTextFloor(mood: LumenMood, style: UIUserInterfaceStyle) {
            let traits = Self.traits(style, increased: true)
            let strength = LumenBackdrop.increasedContrast
            #expect((0...1).contains(strength))
            for (pair, lowest) in Self.lowest(of: Self.texts, mood: mood, traits: traits, strength: strength) {
                #expect(lowest >= 7, "The lowest contrast of the \(pair) with Increase Contrast is \(lowest).")
            }
        }

        @Test func increaseContrastNeedsTheWeakerAurora() {
            let traits = Self.traits(.light, increased: true)
            let pairs = Self.moods.flatMap { Self.lowest(of: Self.texts, mood: $0, traits: traits, strength: 1) }
            let lowest = pairs.map(\.1).min() ?? 0
            #expect(lowest < 7)
        }

        @Test(arguments: styles)
        func increaseContrastMakesTheVeilOpaque(style: UIUserInterfaceStyle) {
            #expect(Self.color(Lumen.veil, Self.traits(style, increased: true))[3] == 1)
        }

        @Test func reduceTransparencyMakesTheSurfaceOpaque() {
            #expect(Lumen.surface(reduceTransparency: true) == Lumen.card)
            #expect(Lumen.surface(reduceTransparency: false) == Lumen.veil)
        }

        @Test(arguments: moods, styles)
        func opticalCardKeepsTheTextFloor(mood: LumenMood, style: UIUserInterfaceStyle) {
            let traits = Self.traits(style, increased: false)
            let page = Self.color(Lumen.page, traits)
            let card = Self.color(Lumen.card, traits)
            let veil = Self.color(Lumen.veil, traits)[3]
            let inks = Self.texts.map { Self.resolved(Self.color($0.1, traits)) }
            let stops = mood.stops.map { Self.color($0, traits) }
            let middle = (0..<3).map { page[$0] * (1 - veil) + card[$0] * veil }
            let budget = LumenOpticsLight.textLimit(
                stops: stops.map(Self.resolved), page: Self.resolved(page), card: Self.resolved(card), veil: veil,
                inks: inks)
            #expect(budget >= 0.2, "A card has room for the light: \(budget).")
            for stop in stops {
                let limit = LumenOpticsLight.pageLimit(
                    Self.resolved(stop), page: Self.resolved(page), card: Self.resolved(card), veil: veil,
                    inks: inks)
                #expect(limit >= 0.1, "The page has room for the light: \(limit).")
                let onPage = (0..<3).map { stop[$0] * limit + page[$0] * (1 - limit) }
                let onVeil = (0..<3).map { onPage[$0] * (1 - veil) + card[$0] * veil }
                let inCard = (0..<3).map { stop[$0] * budget + middle[$0] * (1 - budget) }
                for (name, color) in Self.texts {
                    let ink = Self.color(color, traits)
                    for (surface, ground) in [("page", onPage), ("veil", onVeil), ("card", inCard)] {
                        let contrast = Self.contrast(of: ink, on: ground)
                        #expect(contrast >= 4.5, "The contrast of the \(name) on the \(surface) is \(contrast).")
                    }
                }
            }
        }

        @Test(arguments: moods)
        func brightColorIsLighterThanThePaperPage(mood: LumenMood) {
            let traits = Self.traits(.light, increased: false)
            let paper = Self.color(Lumen.page, traits).prefix(3).map { $0 * (1 - LumenOpticsRecipe.paperShade) }
            let first = Self.color(mood.stops[0], traits)
            let lift = LumenOpticsRecipe.brightLift
            let bright = SIMD3((0..<3).map { first[$0] * (1 - lift) + lift })
            let shown = LumenOpticsContrast.luminance(bright, gain: pow(2, LumenOpticsRecipe.brightStops))
            let page = LumenOpticsContrast.luminance(SIMD3(paper))
            #expect(shown > page, "The bright color of \(mood) has the luminance \(shown) on a page of \(page).")
        }

        @Test(arguments: moods, NativePalette.allCases)
        func opticsRecipeGivesEachSurfaceRoomForTheLight(mood: LumenMood, palette: NativePalette) {
            for dark in [false, true] {
                var values = EnvironmentValues()
                values.colorScheme = dark ? .dark : .light
                let recipe = LumenOpticsRecipe(
                    mood: mood, lines: false, day: .both, dark: dark, tuning: [:], palette: palette,
                    environment: values)
                let light = recipe.light(place: LumenOpticsPlace(), scale: 3, still: true, paused: true)
                #expect((light.bright != nil) == !dark, "Only light appearance has a color brighter than white.")
                #expect(dark || light.brightIsLight, "The recipe sees a bright color that is darker than the page.")
                #expect(light.textLimit > 0, "A card has room for the light.")
                #expect(light.stops.allSatisfy { $0.opacity > 0 }, "Each color of the light has room on the page.")
            }
        }

        private static func resolved(_ color: [Double]) -> Color.Resolved {
            Color.Resolved(
                red: Float(color[0]), green: Float(color[1]), blue: Float(color[2]),
                opacity: color.count > 3 ? Float(color[3]) : 1)
        }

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

        private static func color(_ color: Color, _ traits: UITraitCollection) -> [Double] {
            var red: CGFloat = 0
            var green: CGFloat = 0
            var blue: CGFloat = 0
            var alpha: CGFloat = 0
            UIColor(color).resolvedColor(with: traits).getRed(&red, green: &green, blue: &blue, alpha: &alpha)
            return [red, green, blue, alpha].map(Double.init)
        }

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

        private static func luminance(_ color: [Double]) -> Double {
            0.2126 * linear(color[0]) + 0.7152 * linear(color[1]) + 0.0722 * linear(color[2])
        }
    }
#endif
