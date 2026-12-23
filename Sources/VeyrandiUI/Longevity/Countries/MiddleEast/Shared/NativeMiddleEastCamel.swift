#if os(iOS)
    import SwiftUI

    enum NativeMiddleEastCamel {
        static func walk(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait, lead: Bool = true
        ) {
            let coat = ink.middleEastSand.shade.mix(with: ink.roof, by: 0.2), far = coat.mix(with: ink.deep, by: 0.2)
            let nod = sin(gait.phase * 4 * .pi) * 0.7
            limb(context, ink, ([7.6, -19], true), gait.foot(0.5), far)
            limb(context, ink, ([25.6, -18.6], false), gait.foot(0.58), far)
            context.middleEastLine(far, 1.1, [(3.6, -21), (1.2, -17), (2, -12)])
            context.middleEastMold([(ink.deep, [(1.2, -13), (3, -13), (2.4, -9), (1.4, -9)])])
            context.middleEastMold([
                (
                    coat,
                    [
                        (3, -21), (6, -25), (11, -28), (14, -33.4), (18, -34.6), (21.4, -30), (25, -26), (29, -24),
                        (31, -20), (28, -14.6), (21, -14.4), (12, -16.6), (6, -16),
                    ]
                ),
                (
                    coat,
                    [
                        (25, -24), (31, -22.6), (35.6, -24.6), (37, -30), (37.6, -36), (40.4, -37), (41.4, -34),
                        (40.4, -26), (37.4, -19.4), (31.6, -16), (26, -16),
                    ]
                ),
                (far, [(12, -16.8), (20, -14.8), (27, -15), (30, -17.4), (22, -17), (14, -18.4)]),
            ])
            limb(context, ink, ([6.6, -19.4], true), gait.foot(0), coat)
            limb(context, ink, ([24.6, -19], false), gait.foot(0.08), coat)
            saddle(context, ink)
            head(context.middleEastPlaced(39 + nod, -36 + nod * 0.4), ink, coat, lead: lead)
        }

        private static func limb(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ joint: (SIMD2<Double>, Bool), _ step: SIMD2<Double>,
            _ color: Color
        ) {
            let (hip, hind) = joint
            let shape = NativeMiddleEastLimb(
                hip: hip, upper: 9.6, lower: 10.6, width: hind ? [7, 2.8, 2] : [5.4, 3, 2], hind: hind)
            context.middleEastLimb(shape, step, color, hoof: ink.ridge)
        }

        private static func saddle(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let clay = ink.middleEastClay
            context.middleEastMold([
                (
                    clay.shade,
                    [
                        (9.6, -27.6), (13.4, -33.6), (17.8, -35.6), (22.4, -30.4), (24.4, -26.4), (24, -17.6),
                        (17, -16.6), (10, -18),
                    ]
                )
            ])
            context.middleEastLine(ink.accent, 1.3, [(10, -20.6), (17, -19), (24, -20)])
            context.middleEastLine(ink.pale, 1, [(10, -23.4), (17, -22), (24.2, -23)])
            context.middleEastBoxes(ink.accent, stride(from: 10.6, to: 24, by: 3.2).map { [$0, -17.6, 1.1, 3] })
            context.middleEastMold([
                (clay.dark, [(13, -34), (13.4, -37.6), (15, -35.6), (19, -35.4), (21, -37), (21.4, -32), (17.6, -34)])
            ])
        }

        private static func head(_ place: GraphicsContext, _ ink: NativeCountryInk, _ coat: Color, lead: Bool) {
            place.middleEastMold([
                (
                    coat,
                    [
                        (-2, 1.4), (-1.4, -2.2), (1.6, -3.6), (5, -2.8), (9, -0.8), (10.2, 1.4), (8.6, 3), (5, 2.8),
                        (2, 4), (-1, 4),
                    ]
                ),
                (coat, [(-0.8, -2), (-1.8, -5), (0.4, -4.4), (1, -2.6)]),
            ])
            place.middleEastLine(ink.ridge, 0.7, [(6.4, 1.8), (9.6, 1.6)])
            place.disc(CGPoint(x: 3.2, y: -1.4), 0.75, ink.deep)
            place.disc(CGPoint(x: 9.2, y: 0), 0.5, ink.deep)
            place.middleEastLine(ink.accent, 0.9, [(5.8, -2.4), (5.4, 0.4), (5.6, 2.8)])
            if lead { place.middleEastLine(ink.accent, 0.9, [(5.4, 0.6), (1, 1), (-1.8, 0)]) }
        }
    }
#endif
