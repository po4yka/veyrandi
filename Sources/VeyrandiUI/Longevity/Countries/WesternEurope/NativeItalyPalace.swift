#if os(iOS)
    import SwiftUI

    extension NativeItalyScene {
        static func palace(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand, pink = wall.mix(with: ink.roof, by: 0.34)
            context.westernEuropeBars(wall, [[146, 56, 74, 32]])
            for row in 0..<6 {
                for column in 0..<12 {
                    let left = 149 + Double(column) * 6.2 + (row % 2 == 0 ? 0 : 3.1), top = 60 + Double(row) * 4.8
                    guard left < 219 else { continue }
                    context.westernEuropeShape(
                        pink, [(left, top - 2), (left + 2.4, top), (left, top + 2), (left - 2.4, top)])
                }
            }
            context.westernEuropeBars(ink.pale, [[145, 54.4, 75, 2]])
            for index in 0..<12 {
                let left = 146.4 + Double(index) * 6.2
                context.westernEuropeShape(
                    ink.pale,
                    [
                        (left, 54.6), (left, 51.4), (left + 1, 50.6), (left + 1.9, 47.4), (left + 2.8, 50.6),
                        (left + 3.8, 51.4), (left + 3.8, 54.6),
                    ])
            }
            for left in [151.0, 168.0, 208.6] {
                context.westernEuropeLancets(ink.pale, [[left - 1.2, 62.8, 9, 19]])
                context.westernEuropeLancets(ink.deep, [[left, 64.6, 6.6, 16]])
            }
            context.westernEuropeLancets(ink.pale, [[183.4, 57.4, 17.4, 25]])
            context.westernEuropeLancets(ink.deep, [[186.4, 62, 11.4, 19]])
            context.westernEuropeBars(
                ink.pale,
                [
                    [191.4, 66, 1.4, 16], [182, 80, 20.2, 3.6], [149.4, 80.6, 9.6, 1.4], [166.4, 80.6, 9.6, 1.4],
                    [207, 80.6, 9.6, 1.4],
                ])
            context.westernEuropeShape(ink.pale, [(187, 58), (192.1, 45.6), (197.2, 58)])
            context.westernEuropeBars(ink.pale, [[191.6, 42.6, 1, 4]])
        }

        static func arcades(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.pale, [[145, 86, 75, 30]])
            for index in 0..<14 {
                let left = 146.6 + Double(index) * 5.3
                context.westernEuropeLancets(ink.deep, [[left, 91.6, 3.4, 8]])
                context.disc(CGPoint(x: left + 4.35, y: 90.2), 1.15, ink.deep)
            }
            context.westernEuropeBars(ink.stone, [[145, 86.4, 75, 1.2], [145, 100.8, 75, 1.4]])
            for index in 0..<7 {
                let left = 147 + Double(index) * 10.6
                context.westernEuropeLancets(ink.deep, [[left, 103.4, 8, 12.6]])
                context.westernEuropeBars(ink.stone, [[left + 8.2, 107, 2.2, 1.2]])
            }
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.water(top: 117, from: 14, ink)
            context.westernEuropeBars(ink.stone, [[42, 115.4, 62, 1.8]])
            context.westernEuropeBars(ink.haze, [[96, 115.4, 124, 2.2]])
            context.westernEuropeBars(ink.stone, [[96, 117.6, 124, 1.8]])
            for left in [141.0, 148.0, 178.0, 185.0, 212.0] {
                context.westernEuropeBars(ink.pale, [[left, 106, 2, 24]])
                for band in 0..<4 {
                    let top = 108 + Double(band) * 5
                    context.westernEuropeShape(
                        ink.roof, [(left, top + 1.6), (left + 2, top), (left + 2, top + 2), (left, top + 3.6)])
                }
                context.disc(CGPoint(x: left + 1, y: 105.4), 1.6, ink.accent)
            }
            context.westernEuropeWaves(
                ink.pale,
                [CGPoint(x: 28, y: 126.6), CGPoint(x: 122, y: 125), CGPoint(x: 158, y: 123), CGPoint(x: 194, y: 126)],
                width: 12)
            context.ground(ink)
        }

        static func gondola(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 2 + 32 * travel, y: 126.2 + sin(travel * 14) * 0.5)
            let stroke = sin(travel * 5 * .pi)
            local.westernEuropeShapes([
                (ink.pale, [(8, 1.4), (22, 0), (46, 0), (58, 1.4), (46, 2.4), (20, 2.4)])
            ])
            local.rotate(by: .degrees(sin(travel * 9) * 1.2))
            local.westernEuropeLine(ink.westernEuropeBrown, 1.3, [(17, -11), (2 - stroke * 5, 2.4)])
            local.westernEuropeLine(ink.westernEuropeBrown, 1.4, [(13, -4), (13.6, -8.4), (12, -9.6)])
            local.westernEuropeCurve(
                ink.deep,
                [
                    (0, -14), (3, -9.6), (10, -5.4), (22, -3.4), (38, -3.4), (50, -5.4), (57, -9.4), (59.6, -12),
                    (58, -5.4),
                    (52, -0.4), (42, 1.8), (26, 2.2), (12, 0.6), (4, -4.4),
                ])
            local.westernEuropeLine(
                ink.accent, 0.9, [(6, -5.6), (14, -2.2), (26, -0.8), (40, -0.8), (50, -2.6), (55, -5)])
            local.westernEuropeShapes([
                (ink.roof, [(27, -3.2), (27.4, -9.4), (30, -10), (31, -5.4), (37, -5.2), (37, -3)]),
                (ink.westernEuropeBrick, [(31, -5.4), (37, -5.2), (37, -3), (31, -3)]),
            ])
            local.disc(CGPoint(x: 42, y: -5.4), 1.1, ink.accent)
            ferro(local, ink)
        }

        static func ferro(_ local: GraphicsContext, _ ink: NativeCountryInk) {
            local.westernEuropeCurve(
                ink.ridge,
                [
                    (57.4, -6.4), (59, -12), (58, -17), (59.4, -21.4), (63.4, -20.6), (64.4, -17.4), (61.8, -16.4),
                    (61.6, -11), (60, -5), (58, -3),
                ])
            for tooth in 0..<6 {
                let top = -14.8 + Double(tooth) * 1.7
                local.westernEuropeBars(ink.ridge, [[60.4 - Double(tooth) * 0.24, top, 4.2, 0.9]])
            }
            local.westernEuropeBars(ink.ridge, [[55, -11.6, 4, 1]])
        }
    }
#endif
