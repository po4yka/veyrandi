#if os(iOS)
    import SwiftUI

    enum NativeMiddleEastBirds {
        static func hoopoe(_ context: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            let shade = ink.accent.mix(with: ink.deep, by: 0.25)
            wing(context, ink.ridge, ink.stone, flap: flap * 0.8, shift: -1.4)
            context.middleEastLine(ink.deep, 0.9, [(10.6, -3), (15, -2.4), (18.6, -0.6)])
            context.middleEastPaint([
                (ink.deep, [(-7, -0.6), (-17, -2.4), (-17.6, 2), (-7, 1.8)]),
                (ink.pale, [(-11, -1.3), (-13, -1.7), (-13.2, 1.9), (-11.2, 1.8)]),
                (ink.accent, [(7, -4.4), (0.6, -8.6), (2.6, -10.6), (5, -11.8), (7.6, -11.4), (10.4, -4.6)]),
                (ink.deep, [(0.6, -8.6), (2.6, -10.6), (3.4, -9.4), (1.8, -7.8)]),
                (ink.deep, [(5, -11.8), (7.6, -11.4), (7.6, -9.8), (5.4, -10)]),
            ])
            context.middleEastMold([
                (
                    ink.accent,
                    [(-9, 0.6), (-3, -2.6), (4, -4), (9, -5.8), (11.4, -3.6), (8, -0.4), (3, 2.2), (-3, 2.6)]
                ),
                (shade, [(-8, 1), (-2, 1.4), (5, 0.6), (1, 2.6), (-4, 2.6)]),
            ])
            wing(context, ink.deep, ink.pale, flap: flap, shift: -4)
            context.disc(CGPoint(x: 9, y: -4), 0.7, ink.deep)
        }

        static func sunbird(_ context: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            context.middleEastMold([
                (ink.mid, [(2, -1), (5, -6 * flap), (3, -11 * flap), (-1, -10 * flap), (-2, -4 * flap)])
            ])
            context.middleEastLine(ink.deep, 0.9, [(9, -3), (13, -3.4), (16.6, -0.4)])
            context.middleEastPaint([(ink.deep, [(-6, 0), (-13, 1.4), (-12.4, 4), (-5, 2.4)])])
            context.middleEastMold([
                (ink.ridge, [(-7, 1), (-2, -2.4), (4, -3.4), (8, -5.6), (10.6, -3.4), (8, 0), (3, 3.2), (-3, 3.4)]),
                (ink.leaf, [(4, -3.6), (8, -5.6), (10.6, -3.4), (8, -0.8), (5, -0.6)]),
                (ink.accent, [(2.6, 0.2), (5, -0.2), (4.6, 2), (2.4, 2.6)]),
                (
                    ink.slope,
                    [(1, -1), (2, -7 * flap), (-2.4, -13 * flap), (-6, -11.6 * flap), (-5, -4 * flap), (-3, 0)]
                ),
            ])
            context.disc(CGPoint(x: 8.2, y: -3.6), 0.6, ink.pale)
        }

        static func flamingo(_ context: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            let coat = ink.roof.mix(with: ink.pale, by: 0.45)
            context.middleEastMold([
                (ink.roof, [(4, -1), (6, -7 * flap), (3, -13 * flap), (-1, -12 * flap), (0, -5 * flap), (-1, 0)])
            ])
            context.middleEastLine(ink.roof, 1, [(-7, 0.6), (-14, 1.6), (-21, 2)])
            context.middleEastLine(coat, 1.8, [(6, -0.4), (12, 0.8), (18, -1)])
            context.middleEastMold([
                (coat, [(-9, 0.4), (-3, -2.6), (4, -2.4), (8, -0.2), (3, 2.4), (-4, 2.4)]),
                (coat, [(16.6, -2), (19, -2.6), (20.6, -1.2), (18.8, 0)]),
            ])
            context.middleEastPaint([
                (ink.deep, [(20, -1.8), (23.4, 0.2), (22.4, 1.6), (19.4, -0.2)]),
                (coat, [(3, -1.4), (3, -8 * flap), (-3, -15 * flap), (-6, -14 * flap), (-5, -6 * flap), (-5, -1)]),
                (ink.deep, [(-1.6, -13.2 * flap), (-3, -15 * flap), (-6, -14 * flap), (-5.4, -8.6 * flap)]),
            ])
        }

        static func crane(_ context: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            context.middleEastPaint([
                (ink.slope, [(5, -1), (8, -8 * flap), (5, -16 * flap), (1, -14 * flap), (0, -6 * flap), (-1, 0)]),
                (ink.deep, [(6.4, -12 * flap), (5, -16 * flap), (1, -14 * flap), (0.6, -9.6 * flap)]),
            ])
            context.middleEastLine(ink.deep, 1, [(-8, 0.8), (-15, 2), (-22, 2.2)])
            context.middleEastLine(ink.deep, 1.8, [(6, -0.6), (13, -0.4), (20, -2.6)])
            context.middleEastMold([
                (ink.stone, [(-10, 0.6), (-3, -2.8), (5, -2.6), (9, -0.6), (4, 2.6), (-4, 2.8)]),
                (ink.deep, [(-6, -0.6), (-12, -1), (-13, 2.4), (-7, 2.4)]),
                (ink.deep, [(18.4, -3.6), (21, -4.4), (22.8, -2.8), (20.6, -1.4)]),
            ])
            context.middleEastPaint([
                (ink.roof, [(19.4, -4.2), (22, -4.2), (22.4, -3), (19.8, -3)]),
                (ink.stone, [(22.2, -3.4), (27, -2.2), (22.2, -1.8)]),
                (ink.pale, [(4, -1.6), (4, -9 * flap), (-2, -18 * flap), (-7, -17 * flap), (-6, -7 * flap), (-6, -1)]),
                (ink.deep, [(0.8, -13.8 * flap), (-2, -18 * flap), (-7, -17 * flap), (-6.4, -11 * flap)]),
            ])
        }

        private static func wing(
            _ context: GraphicsContext, _ color: Color, _ bar: Color, flap: Double, shift: Double
        ) {
            context.middleEastMold([
                (
                    color,
                    [
                        (4 + shift, -1), (5 + shift, -8 * flap), (shift, -15 * flap), (shift - 7, -15 * flap),
                        (shift - 8, -8 * flap), (shift - 4, -1),
                    ]
                )
            ])
            for (left, right, reach) in [(-6.4, 4, 5.4), (-7.2, 3.4, 9.0), (-6.6, 1, 12.6)] {
                context.middleEastLine(bar, 1.4, [(shift + left, -reach * flap), (shift + right, -reach * flap)])
            }
        }
    }
#endif
