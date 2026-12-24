#if os(iOS)
    import SwiftUI

    extension NativeFranceScene {
        static func platforms(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let iron = ink.westernEuropeBrown, shade = ink.westernEuropeTar, axis = 152.0
            for (top, half, height) in [(92.4, 14.4, 4.0), (73.6, 8.6, 3.0), (24.6, 4.0, 3.0)] {
                context.westernEuropeBars(iron, [[axis - half, top, half * 2, height]])
                context.westernEuropeBars(shade, [[axis + half * 0.24, top, half * 0.76, height]])
                context.westernEuropeBars(ink.westernEuropeSand, [[axis - half - 0.6, top - 0.6, half * 2 + 1.2, 1]])
            }
            context.westernEuropeArcade(
                ink.westernEuropeSand, CGRect(x: axis - 13.4, y: 93.8, width: 26.8, height: 2.2), count: 9, share: 0.5)
            context.westernEuropeBars(iron, [[axis - 2.6, 19.4, 5.2, 5], [axis - 1.6, 14.4, 3.2, 4]])
            context.westernEuropeBars(shade, [[axis + 0.6, 19.4, 2, 5]])
            context.westernEuropeBars(ink.accent, [[axis - 1.6, 20.8, 3.2, 1.6]])
            context.westernEuropeDome(
                CGRect(x: axis - 2.6, y: 16.4, width: 5.2, height: 3.2), light: iron, shade: shade)
            context.westernEuropeDome(
                CGRect(x: axis - 1.6, y: 12.2, width: 3.2, height: 2.4), light: iron, shade: shade)
            context.westernEuropeBars(shade, [[axis - 0.5, 6.2, 1, 6.4]])
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (ink.mid, [(22, 132), (38, 119.4), (220, 119.4), (220, 132)]),
                (ink.stone, [(34, 122), (44, 117), (220, 117), (220, 119.6), (42, 119.6)]),
            ])
            let deck = Path.box(82, 116.6, 138, 12.6)
            var holes: [Path] = []
            for index in 0..<5 {
                let left = 88 + Double(index) * 26.4
                var hole = Path()
                hole.move(to: CGPoint(x: left, y: 129.2))
                hole.addQuadCurve(to: CGPoint(x: left + 21.4, y: 129.2), control: CGPoint(x: left + 10.7, y: 112.6))
                hole.closeSubpath()
                holes.append(hole)
            }
            context.westernEuropePierced(ink.haze, deck, holes: holes)
            context.westernEuropeBars(ink.pale, [[80, 114.8, 140, 2.2]])
            context.westernEuropeBars(ink.stone, [[82, 117, 138, 0.9]])
            for index in 0..<5 {
                let left = 109.4 + Double(index) * 26.4
                context.westernEuropeBars(ink.stone, [[left, 119, 5, 10]])
                guard index == 0 || index > 2 else { continue }
                context.westernEuropeBars(ink.deep, [[left + 2, 107.6, 1, 7.4]])
                context.disc(CGPoint(x: left + 2.5, y: 106.6), 1.5, ink.accent)
            }
            context.westernEuropeWaves(ink.pale, [CGPoint(x: 42, y: 125), CGPoint(x: 60, y: 122.4)], width: 12)
            context.ground(ink)
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let ease = travel * (2 - travel)
            local.translateBy(x: 56 + 34 * ease + sin(travel * 9) * 1.6, y: 84 - 44 * ease)
            local.rotate(by: .degrees(sin(travel * 10) * 3.4))
            let blue = ink.ridge, gold = ink.accent
            local.westernEuropeCurve(
                blue,
                [
                    (0, -18.4), (10.6, -14.4), (16, -4), (13.6, 6.6), (6.4, 14.4), (4.6, 17.4), (-4.6, 17.4),
                    (-6.4, 14.4),
                    (-13.6, 6.6), (-16, -4), (-10.6, -14.4),
                ])
            local.westernEuropeCurve(
                ink.deep,
                [(5, -17), (12, -12.6), (16, -4), (13.6, 6.6), (6.4, 14.4), (4.6, 17.4), (2, 17.4), (8, 5), (9.4, -6)])
            ornament(local, ink, gold)
            let flare = 1 + 0.3 * sin(travel * 46)
            local.westernEuropeCurve(gold, [(0, 16.4 - 3 * flare), (1.8, 18.6), (0, 20.4), (-1.8, 18.6)])
            local.westernEuropeShapes([
                (ink.westernEuropeSand, [(-6.8, 19.4), (6.8, 19.4), (5.8, 24), (-5.8, 24)]),
                (ink.westernEuropeBrown, [(-7.2, 18.8), (7.2, 18.8), (7, 20.2), (-7, 20.2)]),
                (ink.westernEuropeBrown, [(2.4, 20.2), (6.6, 20.2), (5.8, 24), (2.4, 24)]),
            ])
        }

        static func ornament(_ local: GraphicsContext, _ ink: NativeCountryInk, _ gold: Color) {
            for (top, half) in [(-9.0, 14.2), (6.0, 13.8)] {
                local.westernEuropeShape(
                    gold, [(-half, top), (half, top), (half - 0.4, top + 1.8), (-half + 0.4, top + 1.8)])
            }
            for index in 0..<4 {
                let left = -12.6 + Double(index) * 6.3
                var swag = Path()
                swag.move(to: CGPoint(x: left, y: -6))
                swag.addQuadCurve(to: CGPoint(x: left + 6.3, y: -6), control: CGPoint(x: left + 3.15, y: 0.4))
                local.stroke(swag, with: .color(gold), lineWidth: 1.2)
                local.disc(CGPoint(x: left + 3.15, y: 1.4), 1.5, gold)
            }
            local.disc(CGPoint(x: 0, y: -13.4), 1.9, gold)
            local.westernEuropeShape(ink.roof, [(-10.6, 10), (10.6, 10), (7.6, 13), (-7.6, 13)])
            local.westernEuropeBars(ink.westernEuropeBrown, [[-5, 16.6, 0.9, 3], [4.1, 16.6, 0.9, 3]])
        }
    }
#endif
