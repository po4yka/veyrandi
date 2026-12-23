#if os(iOS)
    import SwiftUI

    extension NativeFinlandScene {
        static func pavilion(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            context.westernEuropeTower(frame, light: ink.pale, shade: ink.stone)
            context.westernEuropeShapes([
                (
                    ink.haze,
                    [
                        (frame.minX - 1.4, frame.minY + 1), (frame.midX, frame.minY - 5),
                        (frame.maxX + 1.4, frame.minY + 1),
                    ]
                )
            ])
            context.westernEuropeArches(ink.ridge, [[frame.midX - 2, frame.minY + 3, 4, frame.height - 3]])
        }

        static let street: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.haze, [(103, 106), (215, 106), (220, 109), (220, 129), (88, 129)])
            for step in 0..<7 {
                let top = 108.4 + Double(step) * 3, left = 102 - Double(step) * 1.9
                context.westernEuropeBars(ink.stone, [[left, top, 220 - left, 1.1]])
            }
            context.westernEuropeShapes([
                (ink.stone, [(128, 106), (133, 106), (128, 129), (121, 129)]),
                (ink.stone, [(186, 106), (191, 106), (198, 129), (191, 129)]),
            ])
            for left in [144.0, 206.0] {
                context.westernEuropeBars(
                    ink.deep, [[left, 108, 1.3, 21], [left - 1.4, 127, 4.1, 2], [left - 3.6, 107.4, 8.6, 1]])
                context.westernEuropeDiscs(ink.accent, [[left - 3.2, 105.4, 1.9], [left + 4.6, 105.4, 1.9]])
            }
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let ease = travel * (2 - travel), distance = 50 * ease
            local.translateBy(x: 14 + distance, y: 128.8)
            local.westernEuropeLine(ink.deep, 1, [(33, -18.6), (28, -22.6), (34, -26)])
            local.westernEuropeBars(ink.deep, [[29, -26.6, 10, 1], [28, -19.4, 10, 1.2]])
            for wheel in [7.0, 14.0, 28.0, 35.0, 49.0, 56.0] {
                local.disc(CGPoint(x: wheel, y: -2.4), 2.4, ink.deep)
                let angle = distance / 2.4
                local.westernEuropeLine(
                    ink.slope, 0.8,
                    [
                        (wheel - cos(angle) * 1.5, -2.4 - sin(angle) * 1.5),
                        (wheel + cos(angle) * 1.5, -2.4 + sin(angle) * 1.5),
                    ])
            }
            for (left, end, nose) in [(0.0, 30.4, -1.0), (32.6, 63.0, 1.0)] {
                carriage(local, ink, left: left, end: end, nose: nose)
            }
            local.westernEuropeBars(ink.deep, [[30.4, -16.4, 2.2, 12.4]])
            local.westernEuropeBars(ink.accent, [[61.6, -7.4, 1.6, 2]])
        }

        static func carriage(
            _ local: GraphicsContext, _ ink: NativeCountryInk, left: Double, end: Double, nose: Double
        ) {
            let first = nose < 0 ? left + 1.4 : left, last = nose > 0 ? end - 1.4 : end
            local.westernEuropeShapes([
                (ink.westernEuropeSand, [(first, -17), (last, -17), (end, -10), (left, -10)]),
                (ink.leaf, [(left, -10), (end, -10), (end, -3.4), (left, -3.4)]),
                (ink.westernEuropeForest, [(left, -5), (end, -5), (end - 0.6, -2.6), (left + 0.6, -2.6)]),
                (ink.ridge, [(first + 1.2, -18.6), (last - 1.2, -18.6), (last, -17), (first, -17)]),
            ])
            for pane in 0..<5 {
                local.westernEuropeBars(ink.deep, [[left + 2.4 + Double(pane) * 5.4, -15.4, 4, 5]])
            }
            local.westernEuropeBars(
                ink.westernEuropeForest, [[left + 13.2, -15.6, 0.9, 12.4], [left + 18, -15.6, 0.9, 12.4]])
            local.westernEuropeBars(ink.westernEuropeSand, [[left, -8.4, end - left, 0.9]])
        }
    }
#endif
