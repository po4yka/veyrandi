#if os(iOS)
    import SwiftUI

    extension NativeMiddleEastAnimals {
        static func gazelle(_ context: GraphicsContext, _ ink: NativeCountryInk, leap: Double) {
            let coat = ink.accent, shade = ink.accent.mix(with: ink.deep, by: 0.3), spread = 5 + 5 * leap
            for (color, shift) in [(shade, 1.8), (coat, 0.0)] {
                context.middleEastLine(
                    color, 1.5, [(6 + shift, -13), (5 + shift - spread * 0.4, -7), (4 + shift - spread, -1 - leap * 2)])
                context.middleEastLine(
                    color, 1.5,
                    [(21 + shift, -13), (24 + shift + spread * 0.3, -8), (21 + shift + spread, -1 - leap * 5)])
            }
            context.middleEastLine(ink.deep, 1, [(26, -26.4), (24, -29), (24.4, -33.6)])
            context.middleEastLine(ink.deep, 1, [(27.4, -26.6), (26.6, -29.6), (28, -33.8)])
            context.middleEastMold([
                (ink.pale, [(7, -12), (14, -12), (22, -13), (22, -11), (14, -10.6), (7, -11)]),
                (
                    coat,
                    [(3.4, -14), (6, -18), (13, -18.4), (20, -18.6), (23.6, -16.6), (22, -13), (14, -12), (6, -12)]
                ),
                (coat, [(18.6, -17.6), (23.6, -25.4), (26.4, -24.8), (24, -14)]),
                (coat, [(23.4, -26.4), (26.6, -27.2), (31, -23.8), (30.4, -22.2), (26, -23)]),
                (ink.pale, [(2.6, -17), (4.4, -17), (4.4, -13), (3, -12.6)]),
                (ink.deep, [(1.4, -17.6), (3.4, -17.4), (2.6, -13.4), (1.4, -14)]),
            ])
            context.disc(CGPoint(x: 27.2, y: -24.8), 0.6, ink.deep)
        }

        static func cheetah(_ context: GraphicsContext, _ ink: NativeCountryInk, gather: Double) {
            let coat = ink.accent, shade = ink.accent.mix(with: ink.deep, by: 0.3), reach = 1 - gather
            for (color, shift) in [(shade, 2.4), (coat, 0.0)] {
                context.middleEastLine(
                    color, 2, [(9 + shift, -11), (6 + shift + gather * 7, -6), (shift - 6 * reach + 16 * gather, -1)])
                context.middleEastLine(
                    color, 1.9,
                    [
                        (31 + shift, -11), (35 + shift - gather * 6, -6),
                        (42 * reach + 20 * gather + shift, -1 - reach * 3),
                    ])
            }
            context.middleEastLine(coat, 1.7, [(7, -13.6), (-1, -15), (-7, -12), (-13, -13.6)])
            context.middleEastLine(ink.deep, 1.8, [(-10.6, -13), (-13, -13.6)])
            context.middleEastMold([
                (
                    coat,
                    [
                        (4.6, -12), (8, -16.4), (15, -15.4 - gather * 2), (24, -16.4 - gather), (31, -16.8),
                        (34.4, -13.6), (31, -9.6), (24, -9.4), (15, -10.6 - gather), (8, -8.6),
                    ]
                ),
                (ink.pale, [(12, -11), (20, -10.8), (30, -10.6), (24, -9.2), (15, -10)]),
                (coat, [(31.6, -16.6), (35.6, -21), (39.6, -20.4), (42.6, -17), (41.4, -14.8), (36, -13.6)]),
                (coat, [(34.8, -20), (35.2, -23), (37.4, -22.6), (38, -20)]),
                (ink.pale, [(39.8, -16.6), (42.6, -17), (41.8, -14.8), (39.4, -14.6)]),
            ])
            context.middleEastLine(ink.deep, 0.8, [(39.6, -18), (39.2, -15.4)])
            for (left, top) in [
                (9.0, 14.0), (12, 11.6), (13, 14.6), (16.4, 13), (19, 15.2), (20.6, 12.4), (23.4, 14.4), (26, 12.4),
                (28, 15), (30.6, 13), (7, 11.6), (33.8, 17),
            ] { context.disc(CGPoint(x: left, y: -top - gather * 0.6), 0.75, ink.deep) }
        }

        static func goat(_ context: GraphicsContext, _ ink: NativeCountryInk, coat: Color, stride: Double) {
            let shade = coat.mix(with: ink.deep, by: 0.35)
            context.middleEastLegs(shade, 1.5, [(6.4, -8), (15.6, -8)], stride: stride + 1.2, reach: 2)
            context.middleEastLegs(coat, 1.6, [(4.6, -8), (17.2, -8)], stride: stride, reach: 2)
            context.middleEastLine(ink.stone, 1.3, [(21.6, -19), (19.4, -21.6), (17, -20.6)])
            context.middleEastMold([
                (
                    coat,
                    [
                        (2.6, -10), (3, -13.6), (8, -14.4), (14, -13.8), (18.4, -14), (19.6, -11), (17, -7), (9, -6.6),
                        (4, -7.4),
                    ]
                ),
                (coat, [(15.4, -13), (19.6, -19), (22.6, -18), (20, -9.6)]),
                (coat, [(19.6, -19.2), (22.8, -19.6), (26.4, -15.8), (25.4, -14.2), (21.6, -15.6)]),
                (shade, [(20, -18), (17, -17.6), (17.4, -15.8), (20.4, -16.6)]),
                (coat, [(1, -15.6), (2.6, -15.6), (4, -12), (2.8, -11.4)]),
            ])
            context.middleEastPaint([(shade, [(23.4, -14.8), (25.2, -14.4), (23.8, -11.4)])])
            context.disc(CGPoint(x: 22.8, y: -17.6), 0.6, ink.deep)
        }

        static func fennec(_ context: GraphicsContext, _ ink: NativeCountryInk, stride: Double) {
            let coat = ink.accent.mix(with: ink.pale, by: 0.25), shade = ink.accent.mix(with: ink.deep, by: 0.2)
            context.middleEastLegs(shade, 1.5, [(9.6, -6), (17.6, -6)], stride: stride + 1.2, reach: 2.4)
            context.middleEastLegs(coat, 1.6, [(7.6, -6), (19, -6)], stride: stride, reach: 2.4)
            context.middleEastMold([
                (coat, [(7, -9.6), (0, -12), (-7, -9.6), (-10, -5.6), (-5, -4.4), (2, -5.6), (7, -7)]),
                (ink.deep, [(-6.6, -9.4), (-10, -5.6), (-6.6, -4.8), (-5.6, -7)]),
                (
                    coat,
                    [(5, -7), (6, -10.6), (11, -11.6), (17, -11.4), (21, -9.4), (19.4, -5.4), (12, -4.8), (7, -4.8)]
                ),
                (ink.pale, [(10, -5.8), (16, -6), (20.6, -8.6), (19.6, -5.2), (14, -4.6)]),
                (coat, [(18, -10), (19.6, -14), (24, -15), (28, -12), (30.8, -9.8), (28, -8.4), (22, -8)]),
                (ink.pale, [(24, -9.6), (28, -10.4), (30.6, -9.6), (28, -8.2), (23.6, -8)]),
            ])
            context.middleEastPaint([
                (coat, [(19.4, -13), (15.4, -23), (19, -22), (23.4, -14.4)]),
                (ink.pale, [(19.8, -14.4), (17, -21), (18.8, -20.4), (21.8, -14.8)]),
                (coat, [(22.6, -14), (24, -24.4), (27, -21.6), (27, -13)]),
                (ink.pale, [(23.8, -14.8), (24.6, -22), (26, -20), (25.8, -14.4)]),
            ])
            context.disc(CGPoint(x: 26, y: -11.8), 0.7, ink.deep)
            context.disc(CGPoint(x: 30.6, y: -9.7), 0.8, ink.deep)
        }

        static func waddan(_ context: GraphicsContext, _ ink: NativeCountryInk, stride: Double) {
            let coat = ink.accent, shade = ink.accent.mix(with: ink.deep, by: 0.3)
            context.middleEastLegs(shade, 1.9, [(9, -10), (22, -10)], stride: stride + 1.2, reach: 2.4)
            context.middleEastLegs(coat, 2.1, [(6.6, -10), (24, -10)], stride: stride, reach: 2.4)
            context.middleEastMold([
                (
                    coat,
                    [
                        (3.6, -13), (4.6, -18), (10, -19.6), (17, -20), (24, -22), (28, -18.6), (26.4, -12), (19, -10),
                        (11, -9.8), (5.6, -10),
                    ]
                ),
                (coat, [(20.6, -20.6), (26.4, -27), (30.4, -26), (28.6, -14)]),
                (coat, [(26.6, -27.4), (31, -28), (36, -22.6), (35.2, -20.4), (30.6, -21.8)]),
                (coat, [(2, -18.6), (4.6, -17.6), (4, -13.6), (2.4, -13.8)]),
            ])
            context.middleEastPaint([
                (
                    ink.accent.mix(with: ink.pale, by: 0.5),
                    [
                        (30.4, -22), (32, -19), (30.4, -18), (31, -14.6), (29, -14), (28.6, -9.6), (26.6, -10),
                        (25.6, -6),
                        (23.8, -9), (24.6, -15),
                    ]
                )
            ])
            context.middleEastLine(ink.ridge, 2, [(28.4, -27), (23.6, -32), (17, -30), (15.6, -24.6)])
            context.middleEastLine(ink.deep, 2.4, [(29.6, -27), (25.6, -33.6), (18.4, -32.4), (15.6, -26.4)])
            context.disc(CGPoint(x: 31.4, y: -25), 0.7, ink.deep)
        }
    }
#endif
