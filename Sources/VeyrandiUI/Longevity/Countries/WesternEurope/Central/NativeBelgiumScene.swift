#if os(iOS)
    import SwiftUI

    enum NativeBelgiumScene {
        static let belfry: NativeCountryDrawing = { context, ink in
            upper(context, ink)
            lower(context, ink)
            lantern(context, ink)
        }

        static func shade(_ ink: NativeCountryInk) -> Color { ink.westernEuropeSand.mix(with: ink.mid, by: 0.4) }

        static func pinnacle(
            _ context: GraphicsContext, _ ink: NativeCountryInk, at left: Double, base: Double, height: Double
        ) {
            let color = left < 138 ? ink.westernEuropeSand : shade(ink)
            context.westernEuropeBars(color, [[left - 1.5, base - height * 0.6, 3, height * 0.6]])
            context.westernEuropeShape(
                shade(ink),
                [(left - 2.1, base - height * 0.56), (left, base - height), (left + 2.1, base - height * 0.56)])
        }

        static func lower(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let brick = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeBars(brick, [[124, 72, 18, 44]])
            context.westernEuropeBars(dark, [[142, 72, 10, 44]])
            context.westernEuropeBars(brick, [[121.6, 68, 5.4, 14]])
            context.westernEuropeBars(dark, [[149, 68, 5.4, 14]])
            context.westernEuropeBattlement(CGRect(x: 121.6, y: 65.4, width: 5.4, height: 2.8), count: 2, brick)
            context.westernEuropeBattlement(CGRect(x: 149, y: 65.4, width: 5.4, height: 2.8), count: 2, dark)
            context.westernEuropeBattlement(CGRect(x: 128, y: 69.6, width: 20, height: 2.6), count: 5, brick)
            context.westernEuropeArcade(ink.deep, CGRect(x: 127, y: 74.4, width: 22, height: 6.6), count: 5, share: 0.6)
            context.westernEuropeBars(ink.haze, [[124, 82.4, 28, 1.3]])
            context.westernEuropeLancets(ink.deep, [[131, 86, 4, 12], [141, 86, 4, 12]])
        }

        static func upper(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let brick = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeBars(brick, [[127, 49, 15, 25]])
            context.westernEuropeBars(dark, [[142, 49, 7, 25]])
            context.westernEuropeLancets(ink.deep, [[130.4, 54, 3.2, 13], [135.2, 54, 3.2, 13], [141, 54, 3.2, 13]])
            context.westernEuropeBars(ink.haze, [[126, 48, 24, 1.6]])
            context.westernEuropeArcade(dark, CGRect(x: 127, y: 50, width: 22, height: 2.8), count: 8, share: 0.44)
            for left in [127.0, 149.0] { pinnacle(context, ink, at: left, base: 54, height: 15) }
        }

        static func lantern(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let brick = ink.westernEuropeSand, dark = shade(ink), middle = brick.mix(with: ink.mid, by: 0.18)
            context.westernEuropeShapes([
                (brick, [(129.6, 48), (130.6, 14), (134.4, 14), (134, 48)]),
                (middle, [(134, 48), (134.4, 14), (141.6, 14), (142, 48)]),
                (dark, [(142, 48), (141.6, 14), (145.4, 14), (146.4, 48)]),
            ])
            context.westernEuropeLancets(
                ink.deep, [[131.4, 18, 2, 14], [135.2, 17, 2.4, 15], [138.4, 17, 2.4, 15], [142.8, 18, 2, 14]])
            context.westernEuropeBars(ink.haze, [[129.6, 33, 16.6, 1.2], [129.4, 13, 17.2, 1.6]])
            context.disc(CGPoint(x: 138, y: 40.4), 4.4, ink.deep)
            context.disc(CGPoint(x: 138, y: 40.4), 3.4, ink.westernEuropeSand)
            context.westernEuropeLine(ink.deep, 0.9, [(138, 38), (138, 40.4), (139.8, 41.4)])
            context.westernEuropeBattlement(CGRect(x: 130, y: 10.4, width: 16, height: 3), count: 5, brick)
            for left in [130.2, 134.2, 141.8, 145.8] { pinnacle(context, ink, at: left, base: 13, height: 7) }
        }
    }
#endif
