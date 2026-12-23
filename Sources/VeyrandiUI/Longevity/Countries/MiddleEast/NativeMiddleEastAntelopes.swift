#if os(iOS)
    import SwiftUI

    enum NativeMiddleEastAntelopes {
        static func oryx(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let coat = ink.pale, shade = ink.stone, mark = ink.deep
            let fore = SIMD2(23.4, -14.0), hind = SIMD2(7.0, -14.6)
            limb(context, (fore + [1.2, 0.4], false), gait.foot(0.75), shade, ink.ridge)
            limb(context, (hind + [1.4, 0.4], true), gait.foot(0.5), shade, ink.ridge)
            context.middleEastLine(shade, 1, [(4.4, -20.6), (2.2, -17), (2, -12)])
            context.middleEastMold([(mark, [(0.8, -13), (2.8, -13), (3, -8), (1.6, -5.6), (0.6, -9)])])
            horns(context, ink)
            context.middleEastMold([
                (
                    coat,
                    [
                        (3.6, -17), (5, -21.4), (9.4, -22.6), (16, -21.8), (21, -23.4), (26, -22), (28, -17.4),
                        (24.6, -12.6), (18, -11.4), (11, -12.6), (5.6, -12.4),
                    ]
                ),
                (coat, [(20, -22.6), (24.4, -26.6), (28, -31.6), (31.6, -30.6), (30.6, -25), (28.2, -17), (23, -15)]),
                (shade, [(8, -13.4), (13, -13.6), (19, -12.8), (25, -14), (20, -11.4), (12, -12)]),
                (shade, [(27.2, -18), (30, -25), (31.2, -28.6), (30.4, -22), (28, -15.4), (25.6, -13)]),
            ])
            limb(context, (hind, true), gait.foot(0), coat, mark)
            limb(context, (fore, false), gait.foot(0.25), coat, mark)
            context.middleEastMold([
                (
                    coat,
                    [(27.6, -31.4), (30, -33.2), (33, -32), (38.2, -25.8), (37.6, -23.8), (35, -23.8), (30.6, -26.4)]
                ),
                (mark, [(31.4, -32), (33.6, -31.2), (36, -27.6), (34.8, -27), (32.4, -29.4)]),
                (mark, [(31, -29), (32.6, -28.4), (33.4, -25.2), (32, -25), (30.6, -27)]),
                (coat, [(28.6, -30.6), (25.4, -32.6), (24.6, -31.2), (27.4, -29.2)]),
            ])
            context.disc(CGPoint(x: 32.4, y: -29.4), 0.55, ink.pale)
            context.disc(CGPoint(x: 37.4, y: -24.8), 0.7, mark)
        }

        static func gazelle(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let coat = ink.middleEastSand.shade, belly = ink.pale, beat = sin(gait.phase * 2 * .pi)
            var body = context
            body.translateBy(x: 14, y: -17 - 1.8 * (1 + beat))
            body.rotate(by: .degrees(-5 * beat))
            body.translateBy(x: -14, y: 17)
            limb(body, ([22.6, -13], false), gait.foot(0.6), belly, ink.stone)
            limb(body, ([6.6, -13.6], true), gait.foot(0.1), belly, ink.stone)
            body.middleEastMold([
                (
                    ink.deep,
                    [(4, -19), (0.6, -19.4 - beat), (-3.4, -18 - beat * 1.6), (-0.6, -16.6 - beat), (3, -16.6)]
                ),
                (
                    coat,
                    [
                        (2.6, -17), (5, -20.4), (11, -21), (18, -20), (24, -20.6), (26.6, -16.8), (23, -13),
                        (12, -13.4), (5, -13.6),
                    ]
                ),
                (belly, [(6, -14), (13, -14.8), (20, -14.6), (25, -15), (21, -11.6), (13, -11.8), (8, -12.6)]),
                (ink.middleEastClay.shade, [(8, -15), (14, -16), (21, -15.6), (24, -15.4), (18, -14.2), (12, -14.2)]),
                (coat, [(20, -20), (24, -24.6), (26, -29.6), (29.4, -28.6), (28.6, -23.6), (26, -15.6)]),
                (belly, [(26.4, -17), (28.4, -22.6), (29.2, -27), (30, -23), (28.2, -17), (26, -14.6)]),
            ])
            limb(body, ([5.4, -14.4], true), gait.foot(0), coat, belly)
            limb(body, ([21.8, -14], false), gait.foot(0.5), coat, belly)
            face(body, ink, coat)
        }

        private static func face(_ body: GraphicsContext, _ ink: NativeCountryInk, _ coat: Color) {
            body.middleEastLine(ink.ridge, 1.1, [(29, -30.4), (26.8, -34), (28.4, -38.6)])
            body.middleEastLine(ink.deep, 1.2, [(27.8, -30.2), (24.8, -34), (25.6, -39)])
            body.middleEastMold([
                (
                    ink.pale,
                    [(25.6, -29.4), (28, -31), (31, -29.8), (35.2, -25.6), (34.4, -24), (31.6, -24.2), (28, -26)]
                ),
                (coat, [(26, -29.8), (28.4, -31), (31.4, -29.4), (33.4, -27.4), (30.6, -28), (27.6, -28.6)]),
                (coat, [(26.6, -29.6), (22.6, -30.8), (22.2, -29.4), (25.6, -28.2)]),
            ])
            body.middleEastLine(ink.deep, 0.7, [(30.4, -27.6), (32.6, -25.6)])
            body.disc(CGPoint(x: 29.8, y: -28.2), 0.7, ink.deep)
            body.disc(CGPoint(x: 34.6, y: -25), 0.65, ink.deep)
        }

        private static func horns(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastPaint([
                (ink.ridge, [(30.8, -32), (31.9, -32), (28.0, -41), (22.6, -49.2), (26.6, -41)]),
                (ink.deep, [(29.2, -32), (30.4, -32), (25.8, -40.6), (19.4, -48), (24.4, -40.4)]),
            ])
        }

        private static func limb(
            _ context: GraphicsContext, _ joint: (SIMD2<Double>, Bool), _ step: SIMD2<Double>, _ color: Color,
            _ shin: Color
        ) {
            let (hip, hind) = joint
            let limb = NativeMiddleEastLimb(
                hip: hip, upper: 7.4, lower: 7.8, width: hind ? [5, 1.8, 1.4] : [3.6, 1.8, 1.4], hind: hind)
            context.middleEastLimb(limb, step, color, shin: shin, hoof: shin)
        }
    }
#endif
