#if os(iOS)
    import SwiftUI

    extension NativeManxScene {
        static let works: NativeCountryDrawing = { context, ink in
            let wall = ink.pale, dark = ink.stone
            context.westernEuropePierced(
                wall, .box(116, 72, 88, 50),
                holes: [
                    .westernEuropeArch(CGRect(x: 126, y: 95, width: 20, height: 27.1)),
                    .westernEuropeArch(CGRect(x: 160, y: 95, width: 20, height: 27.1)),
                ])
            context.westernEuropeArches(ink.deep, [[126, 95, 20, 27], [160, 95, 20, 27]])
            context.westernEuropeArches(ink.ridge, [[129, 98, 17, 24], [163, 98, 17, 24]])
            context.westernEuropeBars(dark, [[196, 72, 10.4, 50], [116, 90, 80, 1.2]])
            context.westernEuropeArches(ink.deep, [[131, 77, 8, 10], [150, 77, 8, 10], [169, 77, 8, 10]])
            context.westernEuropeBars(ink.haze, [[114.4, 70.4, 91.2, 2.4], [114.4, 119.6, 91.2, 2.4]])
            context.westernEuropeBars(ink.roof, [[115, 65, 90, 1], [115, 67.8, 90, 0.8]])
            for index in 0..<13 { context.westernEuropeBars(ink.roof, [[115 + Double(index) * 7.42, 65, 1, 5.6]]) }
            context.westernEuropeShapes([
                (dark, [(152, 70.6), (155, 61), (165, 61), (168, 70.6)]),
                (ink.deep, [(154.6, 61.4), (154.6, 59), (165.4, 59), (165.4, 61.4)]),
            ])
            context.disc(hub, 3.4, ink.deep)
            context.disc(hub, 1.6, ink.accent)
            turret(context, ink)
            viaduct(context, ink)
        }

        static func turret(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(CGRect(x: 206, y: 16, width: 10, height: 106), light: ink.pale, shade: ink.stone)
            for index in 0..<7 {
                let top = 26 + Double(index) * 14
                context.westernEuropeLine(ink.deep, 1.5, [(205.2, top + 8), (216.8, top)])
            }
            context.westernEuropeBars(ink.stone, [[182, 11, 38, 2.4], [182, 6.2, 38, 1]])
            for index in 0..<7 { context.westernEuropeBars(ink.stone, [[182 + Double(index) * 6, 6.2, 1, 5]]) }
            context.westernEuropeBars(ink.pale, [[205, 13.2, 12, 3.4]])
            context.westernEuropeLine(ink.stone, 1.6, [(191, 13), (206, 24)])
        }

        static func viaduct(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            var holes: [Path] = []
            for index in 0..<3 {
                holes.append(.westernEuropeArch(CGRect(x: 74 + Double(index) * 14, y: 106, width: 10, height: 16.1)))
            }
            context.westernEuropePierced(
                ink.haze, .polygon([(68, 122), (69, 102), (116, 102), (116, 122)]), holes: holes)
            context.westernEuropeBars(ink.pale, [[67, 100.6, 49.4, 2]])
            context.westernEuropeLine(ink.westernEuropeBrown, 1.2, [(66, 97.4), (118, 97.4)])
            for left in [72.0, 85.0, 99.0, 112.0] {
                context.westernEuropeBars(ink.westernEuropeTar, [[left, 97.4, 1.2, 3.4]])
            }
        }

        static let path: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.westernEuropeForest, [(66, 132), (74, 125), (120, 121), (220, 120), (220, 132)])
            for left in [80.0, 101.0, 126.0, 152.0, 178.0, 204.0] {
                context.westernEuropeBush(CGPoint(x: left, y: 129.6), width: 15, bloom: ink.accent, ink)
            }
            context.ground(ink)
        }

        static func turning(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            wheel(context, ink, turn: (travel - 1) * 1.7)
            var local = context
            let distance = 19 * travel * (2 - travel)
            local.translateBy(x: 5 + distance, y: 128.8)
            local.scaleBy(x: 1.14, y: 1.14)
            for (index, size) in [2.2, 2.9, 3.4].enumerated() {
                let drift = Double(index) * 5 + 3 * travel
                local.disc(CGPoint(x: 34 - drift, y: -20 - Double(index) * 3.6 - 2 * travel), size, ink.haze)
            }
            coach(local, ink, distance: distance)
            engine(local, ink, distance: distance)
        }

        static func coach(_ local: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            local.westernEuropeShapes([
                (ink.leaf, [(0, -8), (19, -8), (18.4, -3), (0.6, -3)]),
                (ink.pale, [(0, -13.4), (19, -13.4), (19, -8), (0, -8)]),
                (ink.ridge, [(-1, -13.2), (1, -15), (18, -15), (20, -13.2)]),
            ])
            local.westernEuropeBars(ink.deep, [[1.4, -12.4, 4.4, 4], [7.2, -12.4, 4.4, 4], [13.2, -12.4, 4.4, 4]])
            local.westernEuropeBars(ink.deep, [[1, -3.4, 24, 1.2]])
            for wheel in [4.4, 14.6] {
                local.westernEuropeWheel(
                    CGPoint(x: wheel, y: -2), radius: 2, turn: distance / 2.28, tyre: ink.deep, spoke: ink.slope)
            }
        }

        static func engine(_ local: GraphicsContext, _ ink: NativeCountryInk, distance: Double) {
            let paint = ink.roof
            local.westernEuropeBars(paint, [[23, -12.4, 17, 6.6], [22, -7, 19, 3]])
            local.westernEuropeBars(ink.westernEuropeBrick, [[23, -7.4, 17, 1.6]])
            local.westernEuropeBars(ink.accent, [[26.6, -12.4, 0.9, 6.6], [36, -12.4, 0.9, 6.6]])
            local.westernEuropeShapes([
                (ink.deep, [(35, -12.4), (35.4, -17), (34.6, -18.4), (39, -18.4), (38.2, -17), (38.6, -12.4)]),
                (ink.westernEuropeSand, [(29, -12.4), (29.4, -15), (30.6, -16.2), (31.8, -15), (32.2, -12.4)]),
            ])
            local.westernEuropeBars(ink.westernEuropeTar, [[40.4, -7, 1.2, 4]])
            local.disc(CGPoint(x: 40, y: -10.6), 1.1, ink.pale)
            for wheel in [27.0, 35.6] {
                local.westernEuropeWheel(
                    CGPoint(x: wheel, y: -2.8), radius: 2.8, turn: distance / 3.2, tyre: ink.deep, spoke: ink.accent)
            }
            let crank = distance / 3.2
            local.westernEuropeLine(
                ink.pale, 0.9,
                [(27 + cos(crank) * 1.4, -2.8 + sin(crank) * 1.4), (35.6 + cos(crank) * 1.4, -2.8 + sin(crank) * 1.4)])
        }
    }
#endif
