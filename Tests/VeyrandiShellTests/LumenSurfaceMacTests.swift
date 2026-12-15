#if os(macOS)
    import SwiftUI
    import Testing
    import VeyrandiCore
    import VeyrandiPresentation

    @MainActor struct LumenSurfaceMacTests {
        private static let side: CGFloat = 100

        private static func environment(_ scheme: ColorScheme) -> EnvironmentValues {
            var values = EnvironmentValues()
            values.colorScheme = scheme
            return values
        }

        private static func fill(hue: Color? = nil) throws -> PresentationRender {
            try PresentationRender(LumenVeilFill(hue: hue).frame(width: side, height: side))
        }

        @Test(arguments: [ColorScheme.light, .dark])
        func theVeilIsTranslucentAndReduceTransparencyGivesTheOpaqueCard(scheme: ColorScheme) {
            let values = Self.environment(scheme)
            #expect(Lumen.surface(reduceTransparency: false).resolve(in: values).opacity < 1)
            #expect(Lumen.surface(reduceTransparency: true).resolve(in: values).opacity == 1)
        }

        @Test func theVeilRendersTranslucent() throws {
            let center = Int(Self.side) / 2
            #expect(try Self.fill().alpha(column: center, row: center) < 255)
        }

        @Test func aHueTintsTheVeil() throws {
            let corner = Int(Self.side) / 4
            let tinted = try Self.fill(hue: .red).color(column: corner, row: corner)
            #expect(try tinted != Self.fill().color(column: corner, row: corner))
        }

        @Test func theVeilModifierPadsTheContentWithTheCardPadding() throws {
            let render = try PresentationRender(Color.clear.frame(width: 10, height: 10).lumenVeil())
            #expect(render.width == 10 + 2 * Int(Lumen.cardPadding))
            #expect(render.height == 10 + 2 * Int(Lumen.cardPadding))
            #expect(render.alpha(column: render.width / 2, row: render.height / 2) > 0)
            let tighter = try PresentationRender(Color.clear.frame(width: 10, height: 10).lumenVeil(padding: 4))
            #expect(tighter.width == 18)
        }

        @Test(arguments: [ColorScheme.light, .dark])
        func eachCategoryHasItsOwnOpaqueColor(scheme: ColorScheme) {
            let values = Self.environment(scheme)
            let roles: [CategoryColor?] = [nil] + CategoryColor.allCases
            let colors = roles.map { Lumen.category($0).resolve(in: values) }
            #expect(colors.allSatisfy { $0.opacity == 1 })
            #expect(Set(colors.map(\.description)).count == CategoryColor.allCases.count + 1)
        }

        @Test func aCategoryTileIsOpaqueAndAMarkTileKeepsItsTintStrength() {
            let light = Self.environment(.light)
            let dark = Self.environment(.dark)
            let tile = LumenTile(color: .red)
            let lightTile: Color.Resolved = tile.resolve(in: light).resolve(in: light)
            let darkTile: Color.Resolved = tile.resolve(in: dark).resolve(in: dark)
            #expect(lightTile.opacity == 1)
            #expect(lightTile != darkTile)
            let lightMix: Color.Resolved = NativeTileMix(.red).resolve(in: light).resolve(in: light)
            let darkMix: Color.Resolved = NativeTileMix(.red).resolve(in: dark).resolve(in: dark)
            #expect(abs(lightMix.opacity - 0.14) < 0.001)
            #expect(abs(darkMix.opacity - 0.22) < 0.001)
        }

        @Test(arguments: [LumenMood.surplus, .deficit, .neutral, .life], [ColorScheme.light, .dark])
        func eachMoodGivesTheShaderThreeVisibleStops(mood: LumenMood, scheme: ColorScheme) {
            let values = Self.environment(scheme)
            #expect(mood.stops.count == 3)
            #expect(mood.stops.allSatisfy { $0.resolve(in: values).opacity == 1 })
            #expect(mood.limits(scheme).count == 3)
            #expect(mood.limits(scheme).allSatisfy { $0 > 0 && $0 < 1 })
        }

        @Test func theLightFieldDrawsTheMoodWithTheBundledShader() throws {
            func light(_ mood: LumenMood) throws -> PresentationRender {
                try PresentationRender(
                    LumenLightField(mood: mood, seed: .zero, time: 1, top: 0.2, reach: 0.8, crown: 0.5, base: 0.5)
                        .frame(width: Self.side, height: Self.side))
            }
            let surplus = try light(.surplus)
            #expect(surplus != (try light(.deficit)))
            #expect(surplus.color(column: 50, row: 20) != [255, 255, 255, 255])
        }
    }
#endif
