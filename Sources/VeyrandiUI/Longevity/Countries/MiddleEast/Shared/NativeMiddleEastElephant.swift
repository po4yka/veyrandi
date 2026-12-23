#if os(iOS)
    import SwiftUI

    enum NativeMiddleEastElephant {
        static func draw(_ context: GraphicsContext, _ ink: NativeCountryInk, _ gait: NativeMiddleEastGait) {
            let hide = ink.mid, shade = ink.ridge, sway = sin(gait.phase * 2 * .pi)
            leg(context, ([28, -13], false), gait.foot(0.75), shade, ink)
            leg(context, ([10.6, -13], true), gait.foot(0.5), shade, ink)
            context.middleEastLine(shade, 1.2, [(2.6, -22), (0.4, -17), (0.8 + sway * 0.8, -10)])
            context.middleEastMold([
                (shade, [(-0.2 + sway * 0.8, -11), (2 + sway * 0.8, -11), (1.8 + sway, -6.8), (0.2 + sway, -7)])
            ])
            trunk(context, ink, sway)
            context.middleEastMold([
                (
                    hide,
                    [
                        (2, -15), (2.6, -22), (6.6, -28), (13, -31.4), (20, -31.6), (26, -29.4), (31, -27.6), (34, -21),
                        (31.6, -12.6), (25, -10), (16, -8.8), (8, -9.8), (3.4, -11),
                    ]
                ),
                (shade, [(6, -11.4), (14, -11.6), (24, -12), (31, -15), (26, -10), (16, -8.8), (8, -9.6)]),
                (ink.slope, [(8, -27.8), (14, -30.4), (20, -30.6), (24, -29), (18, -28.6), (12, -27)]),
            ])
            leg(context, ([7.6, -13.4], true), gait.foot(0), hide, ink)
            leg(context, ([26, -13.4], false), gait.foot(0.25), hide, ink)
            head(context, ink)
            egret(context, ink, sway)
        }

        private static func leg(
            _ context: GraphicsContext, _ joint: (SIMD2<Double>, Bool), _ step: SIMD2<Double>, _ color: Color,
            _ ink: NativeCountryInk
        ) {
            let (hip, hind) = joint
            let limb = NativeMiddleEastLimb(
                hip: hip, upper: 6.8, lower: 6.8, width: hind ? [9, 5.4, 4.8] : [7.6, 5.2, 4.8], hind: hind)
            context.middleEastLimb(limb, step, color, hoof: color)
            for toe in [-0.6, 0.9, 2.2] {
                context.disc(CGPoint(x: hip.x + step.x + toe + 0.6, y: step.y + 1.2), 0.65, ink.slope)
            }
        }

        private static func trunk(_ context: GraphicsContext, _ ink: NativeCountryInk, _ sway: Double) {
            context.middleEastMold([
                (
                    ink.mid,
                    [
                        (39, -26), (43.6, -23), (45.2, -16), (45.2 + sway * 0.6, -9), (47 + sway, -4.4),
                        (45.4 + sway, -2.2), (42.4 + sway, -4), (41.6 + sway * 0.6, -9), (41, -15), (38, -17),
                    ]
                )
            ])
            for level in [-13.6, -10.6, -7.6] {
                context.middleEastLine(
                    ink.ridge, 0.7, [(42.4 + sway * 0.4, level), (44.6 + sway * 0.5, level + 0.3)])
            }
        }

        private static func head(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.middleEastMold([
                (
                    ink.mid,
                    [
                        (29, -26), (31, -31.6), (34.4, -33.4), (36.6, -31.8), (39.4, -32), (42.4, -28.4), (44, -22.4),
                        (42.6, -17), (39.4, -13.2), (36, -13.6), (32, -16),
                    ]
                ),
                (ink.slope, [(33, -31.6), (35, -32.4), (38, -30.6), (40.6, -29), (41.6, -25.6), (38.6, -27.8)]),
                (
                    ink.ridge,
                    [(27, -27), (31.6, -28.6), (35.4, -26), (35.6, -20.6), (32.6, -14.4), (29.6, -16.4), (27.4, -21)]
                ),
                (ink.mid, [(28.4, -26), (31.6, -27.2), (34, -25), (33.8, -20.6), (31.8, -17.4), (29.6, -20.6)]),
            ])
            context.disc(CGPoint(x: 39.4, y: -23.6), 0.85, ink.deep)
            context.middleEastLine(ink.ridge, 0.7, [(38, -25.4), (39.6, -26), (41, -25)])
        }

        private static func egret(_ context: GraphicsContext, _ ink: NativeCountryInk, _ sway: Double) {
            let bird = context.middleEastPlaced(14.6, -31.2, scale: 1)
            bird.middleEastLine(ink.deep, 0.7, [(0, 0.6), (0.2, -2.6)])
            bird.middleEastMold([
                (ink.pale, [(-3.4, -2.6), (-0.6, -5.4), (1.8, -5.2), (2, -3.2), (0, -1.8)]),
                (
                    ink.pale,
                    [(1, -4.6), (1.4 + sway * 0.3, -7.6), (2.8 + sway * 0.4, -9), (4, -8.4), (2.8, -7), (2.4, -4)]
                ),
                (ink.accent, [(3.6 + sway * 0.4, -8.8), (6.6 + sway * 0.4, -8), (3.6 + sway * 0.4, -7.8)]),
            ])
        }
    }
#endif
