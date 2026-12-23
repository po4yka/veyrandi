#if os(iOS)
    import SwiftUI

    extension NativeIcelandScene {
        static let moss: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.leaf,
                    [
                        (12, 132), (30, 126.6), (60, 124.6), (92, 125.6), (124, 127), (150, 129), (220, 128),
                        (220, 132),
                    ]
                ),
                (ink.westernEuropeMeadow, [(12, 132), (30, 125), (60, 121.6), (92, 122.6), (60, 125), (34, 128)]),
            ])
            for (left, top, width) in [(134.0, 122.0, 11.0), (182.0, 123.0, 15.0), (206.0, 119.0, 14.0)] {
                context.westernEuropeRock(
                    CGRect(x: left, y: top, width: width, height: 130 - top), light: ink.mid, shade: ink.ridge)
                context.westernEuropeShape(
                    ink.leaf,
                    [
                        (left + width * 0.2, top + 3), (left + width * 0.38, top - 0.6),
                        (left + width * 0.64, top + 0.4),
                        (left + width * 0.76, top + 3), (left + width * 0.5, top + 2),
                    ])
            }
            context.ground(ink)
        }

        static func horse(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let walked = 56 * travel, beat = walked / 24 * 2 * .pi
            local.translateBy(x: 34 + walked, y: 129)
            let coat = ink.westernEuropeBrown, dark = ink.westernEuropeTar, mane = ink.westernEuropeSand
            for (left, phase, knee, lift) in [(8.0, 0.5, -1.4, 4.0), (28.4, 0.75, 1.6, 7.0)] {
                let leg = NativeWesternEuropeLeg(
                    hip: CGPoint(x: left, y: -13), phase: phase, knee: knee, width: 2.3, cycle: 24, lift: lift)
                local.westernEuropeLeg(leg, walked: walked, dark, hoof: ink.deep)
            }
            var body = local
            body.translateBy(x: 0, y: sin(beat * 2) * 0.35)
            let flow = sin(beat) * 1.2
            body.westernEuropeCurve(
                mane,
                [
                    (4, -20.6), (-2, -20 + flow * 0.4), (-8, -14 + flow), (-11, -6 + flow), (-6, -6.4 + flow),
                    (-1, -11),
                    (4, -16),
                ])
            body.westernEuropeCurve(
                coat,
                [
                    (3.4, -19), (8, -22), (17, -20.6), (25, -22), (31.4, -19), (32, -13.6), (28, -10), (18, -9.6),
                    (9, -10.6), (3, -13.4),
                ])
            for (left, phase, knee, lift) in [(5.4, 0.0, -1.4, 4.0), (30.0, 0.25, 1.6, 7.0)] {
                let leg = NativeWesternEuropeLeg(
                    hip: CGPoint(x: left, y: -13.4), phase: phase, knee: knee, width: 2.5, cycle: 24, lift: lift)
                local.westernEuropeLeg(leg, walked: walked, coat, hoof: ink.deep)
            }
            head(body, ink, flow: flow)
        }

        static func head(_ body: GraphicsContext, _ ink: NativeCountryInk, flow: Double) {
            let coat = ink.westernEuropeBrown, mane = ink.westernEuropeSand
            body.westernEuropeCurve(
                coat, [(21, -20), (25, -27.6), (31, -33.4), (35, -31), (34.6, -25.6), (33, -17), (28, -13), (22, -15)])
            body.westernEuropeShape(coat, [(31.6, -32.4), (33.2, -37), (34.8, -32)])
            body.westernEuropeCurve(
                coat,
                [
                    (31, -33.4), (35.4, -32.8), (39, -28.6), (42, -24.6), (41, -22.2), (37.6, -23), (34, -25.6),
                    (31, -29),
                ])
            body.westernEuropeCurve(
                mane,
                [
                    (34, -35), (29, -34.6 + flow * 0.4), (22, -30 + flow), (16, -23 + flow), (18.6, -19.4), (24, -20),
                    (27.6, -25), (31.6, -30.4),
                ])
            body.westernEuropeCurve(mane, [(33, -35), (36.4, -33.2), (37.4, -29.6), (35, -31.4)])
            body.disc(CGPoint(x: 36.2, y: -28.8), 0.7, ink.deep)
            body.disc(CGPoint(x: 40.6, y: -24.2), 0.5, ink.deep)
        }
    }
#endif
