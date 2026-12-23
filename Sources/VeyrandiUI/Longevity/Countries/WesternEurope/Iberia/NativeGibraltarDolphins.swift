#if os(iOS)
    import SwiftUI

    extension NativeGibraltarScene {
        static func dolphins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var above = context
            above.clip(to: .box(0, 0, 220, 121))
            for (start, lag) in [(64.0, 0.0), (33.0, 0.26)] {
                let phase = travel * 2.5 + lag, part = phase - phase.rounded(.down)
                guard part > 0.12, part < 0.9 else { continue }
                let place = CGPoint(x: start + 14 * travel + 12 * (part - 0.5), y: 134 - 38 * sin(.pi * part))
                splash(above, ink, at: place, part: part)
                var local = above
                local.translateBy(x: place.x, y: place.y)
                local.rotate(by: .radians(-0.95 * cos(.pi * part)))
                dolphin(local, ink, bend: 1.6 * sin(.pi * part), beat: sin(part * 3 * .pi) * 1.6)
            }
        }

        static func splash(_ context: GraphicsContext, _ ink: NativeCountryInk, at place: CGPoint, part: Double) {
            guard part > 0.16, part < 0.84 else { return }
            let reach = part < 0.5 ? -9.0 : 11.0, size = abs(part - 0.5) * 7
            context.westernEuropeDiscs(
                ink.pale,
                [
                    [place.x + reach, 121, size], [place.x + reach - 3.4, 120.4, size * 0.6],
                    [place.x + reach + 3.6, 120.6, size * 0.6],
                ])
        }

        static func dolphin(_ local: GraphicsContext, _ ink: NativeCountryInk, bend: Double, beat: Double) {
            let tail = 1 + bend + beat
            local.westernEuropeCurve(
                ink.deep,
                [(-13, tail), (-17, tail - 4.4), (-19, tail - 5), (-17, tail), (-19, tail + 4.4), (-16, tail + 3.6)])
            local.westernEuropeCurve(
                ink.deep, [(-3.6, -4), (-5.4, -8.6), (-4.4, -9.4), (-1, -7), (3, -4.6), (0, -3.6)])
            local.westernEuropeCurve(
                ink.ridge,
                [
                    (-15, tail), (-9, -2.6 + bend * 0.4), (-2, -5.4), (5, -5.2), (9.4, -3.6), (11.4, -1.8), (16, -0.6),
                    (15.6, 0.8), (10.4, 1.8), (3, 3.8), (-6, 3 + bend * 0.2), (-12, tail + 1),
                ])
            local.westernEuropeCurve(
                ink.slope, [(-2, 0.2), (-6, -1.4), (-11, tail * 0.6 - 0.6), (-12, tail * 0.7), (-6, 1.8)])
            local.westernEuropeCurve(
                ink.westernEuropeSand, [(-2.4, 0.4), (1, -2), (6, -2.2), (9, -0.4), (5, 1.6), (0, 1.8)])
            local.westernEuropeCurve(
                ink.pale, [(-9, 2.2 + bend * 0.3), (-3, 1.8), (4, 1.8), (12, 0.6), (9, 2.2), (2, 3.8), (-5, 3.4)])
            local.westernEuropeCurve(ink.deep, [(4, 1.4), (2.6, 5.4), (-0.8, 8), (-1.4, 6.6), (0.4, 2.2)])
            local.westernEuropeLine(ink.deep, 0.7, [(15.4, 0.2), (11, 0.2)])
            local.disc(CGPoint(x: 9, y: -1.8), 0.7, ink.deep)
        }
    }
#endif
