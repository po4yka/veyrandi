#if os(iOS)
    import SwiftUI

    enum NativeMiddleEastHorse {
        static func gallop(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let coat = ink.roof.mix(with: ink.deep, by: 0.3), shade = ink.roof.mix(with: ink.deep, by: 0.6)
            let beat = sin(gait.phase * 2 * .pi)
            var body = context
            body.translateBy(x: 16, y: -20 - 1.6 * (1 + beat))
            body.rotate(by: .degrees(-4 * beat))
            body.translateBy(x: -16, y: 20)
            leg(body, ([25.4, -17], false), gait.foot(0.62), shade, ink)
            leg(body, ([8, -18], true), gait.foot(0.12), shade, ink)
            tail(body, ink, beat)
            body.middleEastMold([
                (
                    coat,
                    [
                        (2.6, -20), (4, -24.6), (9, -26.4), (15.6, -24.8), (22, -26.4), (27.6, -24.8), (30, -20),
                        (27.4, -15.6), (20, -14.2), (12, -15.8), (6, -15.4),
                    ]
                ),
                (coat, [(20, -25.8), (25.6, -31), (30.6, -37.4), (35, -36), (33.6, -30), (30.4, -21), (25, -18)]),
                (shade, [(11, -16.4), (17, -16), (24, -16.4), (28.4, -19), (26, -15), (19, -14.2)]),
                (shade, [(31, -34), (33.8, -32), (32.6, -26), (30.2, -20.6), (30, -26)]),
            ])
            leg(body, ([6.4, -18.4], true), gait.foot(0), coat, ink)
            leg(body, ([24.4, -17.6], false), gait.foot(0.5), coat, ink)
            head(body, ink, coat, beat)
        }

        private static func leg(
            _ context: GraphicsContext, _ joint: (SIMD2<Double>, Bool), _ step: SIMD2<Double>, _ color: Color,
            _ ink: NativeCountryInk
        ) {
            let (hip, hind) = joint
            let limb = NativeMiddleEastLimb(
                hip: hip, upper: 9.2, lower: 9.6, width: hind ? [7.4, 2.4, 1.7] : [5.2, 2.3, 1.7], hind: hind)
            context.middleEastLimb(limb, step, color, hoof: ink.deep)
        }

        private static func tail(_ context: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            context.middleEastMold([
                (
                    ink.deep,
                    [
                        (4.6, -25), (0, -27), (-6, -25.4 - beat), (-11, -20.6 + beat * 1.6), (-14, -14.6 - beat),
                        (-9, -16.6), (-5, -20), (0, -21.4), (3.4, -21.6),
                    ]
                ),
                (ink.ridge, [(2, -24.4), (-4, -23.6 - beat * 0.6), (-9, -19 + beat), (-4, -21.4), (1, -22.8)]),
            ])
        }

        private static func head(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ coat: Color, _ beat: Double
        ) {
            context.middleEastPaint([(coat, [(31.8, -37), (32.4, -41.4), (35, -37.4)])])
            context.middleEastMold([
                (
                    coat,
                    [
                        (30.6, -36.6), (33, -38.4), (36, -37.4), (39.4, -33.6), (42, -30.4), (41.4, -28.4), (39, -28.2),
                        (35.8, -30.4), (32.2, -31.6),
                    ]
                ),
                (
                    ink.deep,
                    [
                        (34, -38.8), (30.4, -39), (26.4, -36 - beat), (21.4, -33.4 + beat), (17, -29.6 - beat * 0.6),
                        (20.6, -27), (25, -29.4), (29, -33.4), (32, -36),
                    ]
                ),
                (ink.pale, [(37, -36), (39.6, -33), (40.8, -31), (39.2, -31.6), (37, -34)]),
            ])
            context.disc(CGPoint(x: 35.6, y: -34.4), 0.7, ink.pale)
            context.disc(CGPoint(x: 41, y: -29.6), 0.55, ink.deep)
        }
    }
#endif
