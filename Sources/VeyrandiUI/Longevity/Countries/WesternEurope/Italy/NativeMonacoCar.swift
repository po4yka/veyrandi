#if os(iOS)
    import SwiftUI

    extension NativeMonacoScene {
        static let road: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.ridge, [(16, 132), (30, 118), (220, 118), (220, 132)])
            context.westernEuropeBars(ink.stone, [[40, 111, 180, 1], [40, 113.6, 180, 1]])
            for index in 0..<13 { context.westernEuropeBars(ink.stone, [[41 + Double(index) * 14.8, 111, 1.4, 7]]) }
            for index in 0..<19 {
                let left = 30 + Double(index) * 10
                context.westernEuropeShape(
                    index % 2 == 0 ? ink.roof : ink.pale,
                    [(left, 117), (left + 10, 117), (left + 9, 120), (left - 1, 120)])
            }
            context.ground(ink)
        }

        static func car(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let ease = travel * (2 - travel), distance = 84 * ease
            local.translateBy(x: 34 + distance, y: 128.6)
            let paint = ink.accent, shade = ink.accent.mix(with: ink.deep, by: 0.3), bounce = sin(travel * 40) * 0.3
            for left in [10.4, 36.0] { local.disc(CGPoint(x: left, y: -5.4), 4.8, ink.deep) }
            var body = local
            body.translateBy(x: 0, y: bounce)
            body.westernEuropeBars(ink.deep, [[8, -6, 30, 1.4]])
            body.westernEuropeCurve(
                paint, [(-3, -8), (4, -12), (12, -13.6), (17, -12.6), (17, -5), (8, -4.4), (0, -5.6)])
            body.westernEuropeShapes([
                (paint, [(14, -12.8), (22, -12.6), (40, -11.8), (41, -5), (14, -4.6)]),
                (shade, [(-2, -7), (14, -7.4), (41, -7), (41, -5), (14, -4.6), (4, -4.8)]),
                (ink.deep, [(15, -13), (22, -12.8), (21, -10.4), (16, -10.4)]),
                (ink.haze, [(22, -16), (23.4, -16), (24.4, -12.4), (22.4, -12.4)]),
                (ink.stone, [(39.6, -12.4), (42.4, -11.6), (43, -5), (39.6, -5)]),
                (ink.ridge, [(41, -11), (42.4, -10.6), (42.8, -5.6), (41, -5.6)]),
            ])
            body.westernEuropeLine(ink.deep, 1, [(18.4, -12.4), (20.6, -15.6)])
            body.westernEuropeLine(ink.haze, 1.3, [(36, -8.4), (22, -7.8), (3, -6)])
            body.westernEuropeBars(
                ink.deep,
                [[26, -11.4, 0.9, 2.6], [28.4, -11.4, 0.9, 2.6], [30.8, -11.4, 0.9, 2.6], [33.2, -11.4, 0.9, 2.6]])
            body.disc(CGPoint(x: 8, y: -10), 2.2, ink.pale)
            for left in [6.0, 37.0] {
                local.westernEuropeWheel(
                    CGPoint(x: left, y: -5.2), radius: 5.2, turn: distance / 5.2, tyre: ink.deep, spoke: ink.haze)
                local.disc(CGPoint(x: left, y: -5.2), 1.3, ink.deep)
            }
        }
    }
#endif
