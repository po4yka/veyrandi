#if os(iOS)
    import SwiftUI

    extension NativeBritainScene {
        static func clock(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let center = CGPoint(x: 122.5, y: 47.4), wall = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeTower(CGRect(x: 110, y: 37, width: 25, height: 21), light: wall, shade: dark)
            context.westernEuropeBars(ink.haze, [[109, 57, 27, 1.8], [109, 35.6, 27, 1.8]])
            context.westernEuropeBars(ink.accent, [[113.6, 38.6, 17.8, 17.6]])
            context.disc(center, 8, ink.deep)
            context.disc(center, 7, ink.pale)
            for hour in 0..<12 {
                let angle = Double(hour) * .pi / 6
                context.westernEuropeLine(
                    ink.deep, 0.8,
                    [
                        (center.x + cos(angle) * 5, center.y + sin(angle) * 5),
                        (center.x + cos(angle) * 6.4, center.y + sin(angle) * 6.4),
                    ])
            }
            context.westernEuropeLine(ink.deep, 1.3, [(122.5, 47.4), (119.6, 45)])
            context.westernEuropeLine(ink.deep, 1, [(122.5, 47.4), (126, 43.2)])
            context.westernEuropeTower(CGRect(x: 111.4, y: 28.4, width: 22.2, height: 7.4), light: wall, shade: dark)
            context.westernEuropeArcade(
                ink.deep, CGRect(x: 112.6, y: 29.4, width: 19.8, height: 6.2), count: 7, share: 0.6)
        }

        static func spire(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeShapes([
                (ink.slope, [(109.6, 28.8), (115.4, 18.6), (124, 18.6), (125, 28.8)]),
                (ink.ridge, [(125, 28.8), (124, 18.6), (129.6, 18.6), (135.4, 28.8)]),
                (ink.accent, [(116, 18.8), (116, 14.4), (129, 14.4), (129, 18.8)]),
                (ink.slope, [(115, 14.8), (122.5, 3.6), (123.4, 14.8)]),
                (ink.ridge, [(123.4, 14.8), (122.5, 3.6), (130, 14.8)]),
            ])
            context.westernEuropeBars(
                ink.deep,
                [[117.6, 15.2, 1.4, 3.2], [120.4, 15.2, 1.4, 3.2], [123.2, 15.2, 1.4, 3.2], [126, 15.2, 1.4, 3.2]])
            context.westernEuropeBars(ink.accent, [[109.4, 28, 26.2, 1], [122, 0.6, 1, 4]])
            context.westernEuropeShapes([
                (ink.accent, [(117.4, 26), (118.8, 23), (120.2, 26)]),
                (ink.accent, [(121.4, 26), (122.8, 23), (124.2, 26)]),
                (ink.accent, [(126.4, 26), (127.8, 23), (129.2, 26)]),
            ])
        }

        static func lamp(_ context: GraphicsContext, _ ink: NativeCountryInk, at left: Double) {
            context.westernEuropeBars(
                ink.westernEuropeForest,
                [[left - 0.6, 92, 1.2, 15], [left - 4, 95.6, 8, 1], [left - 1.6, 105, 3.2, 3]])
            for (offset, top) in [(-3.8, 91.0), (0.0, 87.6), (3.8, 91.0)] {
                context.westernEuropeShape(
                    ink.accent,
                    [
                        (left + offset - 1.2, top), (left + offset + 1.2, top), (left + offset + 0.8, top + 4),
                        (left + offset - 0.8, top + 4),
                    ])
                context.westernEuropeBars(ink.westernEuropeForest, [[left + offset - 1.4, top - 0.8, 2.8, 1]])
            }
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.mid, [(14, 132), (28, 121), (220, 121), (220, 132)])
            context.westernEuropeShapes([
                (ink.haze, [(39, 132), (39, 113), (51.6, 113), (51.6, 132)]),
                (ink.stone, [(45, 113), (51.6, 113), (51.6, 132), (45, 132)]),
            ])
            let deck = Path.polygon([(44, 110), (220, 110), (220, 129), (50, 129), (50, 116), (44, 114)])
            var holes: [Path] = []
            for index in 0..<4 {
                let left = 57 + Double(index) * 42.6
                holes.append(
                    Path { path in
                        path.move(to: CGPoint(x: left, y: 129.1))
                        path.addCurve(
                            to: CGPoint(x: left + 36, y: 129.1), control1: CGPoint(x: left + 5, y: 113),
                            control2: CGPoint(x: left + 31, y: 113))
                        path.closeSubpath()
                    })
            }
            context.westernEuropePierced(ink.leaf, deck, holes: holes)
            for hole in holes { context.stroke(hole, with: .color(ink.westernEuropeForest), lineWidth: 1.4) }
            context.westernEuropeBars(ink.mid, [[50, 129, 170, 3]])
            for index in 0..<4 {
                let left = 51.6 + Double(index) * 42.6
                context.westernEuropeShape(
                    ink.haze, [(left, 129), (left, 114), (left + 2.7, 111.4), (left + 5.4, 114), (left + 5.4, 129)])
                context.westernEuropeBars(ink.stone, [[left + 3.4, 114, 2, 15]])
            }
            context.westernEuropeBars(ink.westernEuropeMeadow, [[42, 107, 178, 3.4]])
            context.westernEuropeBars(ink.westernEuropeForest, [[42, 110, 178, 1.2]])
            for index in 0..<21 {
                context.westernEuropeBars(ink.westernEuropeForest, [[46 + Double(index) * 8.4, 108.2, 4, 1.2]])
            }
            for left in [142.0, 184.6] { lamp(context, ink, at: left) }
            context.westernEuropeWaves(
                ink.pale, [CGPoint(x: 30, y: 126), CGPoint(x: 74, y: 127), CGPoint(x: 158, y: 127)], width: 10)
            context.ground(ink)
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let distance = 11 * travel * (2 - travel)
            local.translateBy(x: 45 + distance * 1.0, y: 107.4)
            local.translateBy(x: 0, y: sin(travel * 30) * 0.2)
            let red = ink.roof
            local.westernEuropeShape(
                red,
                [
                    (0, -4), (0, -27), (1.6, -29.4), (42.6, -29.4), (44.6, -27.6), (45.4, -21), (45, -15), (38.4, -14),
                    (38.4, -4),
                ])
            local.westernEuropeBars(red, [[0, -15, 38.4, 12]])
            local.westernEuropeShapes([
                (red, [(38, -10.4), (49.6, -9.8), (50.4, -8.4), (50.4, -3), (38, -3)]),
                (ink.westernEuropeBrick, [(0, -5.4), (50.4, -5.4), (50.4, -3), (0, -3)]),
                (ink.haze, [(49.2, -9.4), (51, -9.4), (51, -4.6), (49.2, -4.6)]),
                (ink.westernEuropeBrick, [(1.4, -28.6), (43.4, -28.6), (44.4, -27.2), (0.4, -27.2)]),
            ])
            local.westernEuropeBars(ink.pale, [[0, -16.6, 45, 1.5]])
            for index in 0..<6 {
                local.westernEuropeBars(ink.deep, [[2 + Double(index) * 7.1, -25.6, 5.8, 6]])
                guard index > 0, index < 5 else { continue }
                local.westernEuropeBars(ink.deep, [[2 + Double(index) * 7.1, -13.4, 5.8, 5.4]])
            }
            local.westernEuropeBars(ink.deep, [[1.4, -14, 5, 10.4], [38.4, -14, 3.6, 4.6]])
            local.westernEuropeBars(ink.pale, [[3.2, -14, 0.9, 10.4]])
            for wheel in [11.4, 41.6] {
                local.disc(CGPoint(x: wheel, y: -3.4), 4.4, ink.westernEuropeBrick)
                local.westernEuropeWheel(
                    CGPoint(x: wheel, y: -3.4), radius: 3.4, turn: distance / 3.4, tyre: ink.deep, spoke: ink.haze)
            }
            local.disc(CGPoint(x: 49.4, y: -4.2), 1, ink.accent)
        }
    }
#endif
