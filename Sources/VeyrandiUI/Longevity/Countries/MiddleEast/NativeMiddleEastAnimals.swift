#if os(iOS)
    import SwiftUI

    enum NativeMiddleEastAnimals {
        static func camel(_ context: GraphicsContext, _ ink: NativeCountryInk, stride: Double, load: Color) {
            let coat = ink.accent.mix(with: ink.pale, by: 0.35), shade = ink.accent.mix(with: ink.deep, by: 0.2)
            context.middleEastLegs(shade, 2, [(9, -12), (23, -12)], stride: stride + 1.2, reach: 3)
            context.middleEastLine(shade, 1.2, [(4.5, -17), (2.2, -14), (2.4, -9)])
            context.middleEastLegs(coat, 2.2, [(6.8, -12), (25.4, -12)], stride: stride, reach: 3)
            context.middleEastLine(coat, 3.6, [(26, -15.5), (30.8, -14), (34, -18.5), (35, -26)])
            context.middleEastMold([
                (
                    coat,
                    [
                        (3.5, -15), (4.5, -18.5), (9, -20.5), (12.5, -24), (16, -27.5), (19.5, -24.5), (23, -20.5),
                        (27, -18.5), (29, -15.5), (27, -12), (21, -10.8), (12, -11.5), (6, -11.8),
                    ]
                ),
                (
                    coat,
                    [
                        (33.4, -27.5), (36, -29.2), (39, -27.8), (42, -26.6), (41.6, -24.6), (37.5, -24.6),
                        (34.2, -24.4),
                    ]
                ),
            ])
            context.middleEastPaint([
                (coat, [(34, -28), (33.8, -31), (36, -28.8)]),
                (load, [(10.6, -21.6), (14, -25.6), (18.2, -25.6), (21.6, -21.6), (21, -13.6), (11.4, -13.6)]),
                (ink.pale, [(11, -17.6), (21.4, -17.6), (21.2, -15.8), (11.2, -15.8)]),
            ])
            context.disc(CGPoint(x: 37, y: -27.2), 0.6, ink.deep)
        }

        static func elephant(_ context: GraphicsContext, _ ink: NativeCountryInk, stride: Double) {
            let hide = ink.mid, shade = ink.ridge
            context.middleEastLegs(shade, 5, [(11, -11), (27, -11)], stride: stride + 1.2, reach: 2)
            context.middleEastLine(shade, 1.1, [(3, -20), (0.6, -15), (1, -9)])
            context.middleEastLegs(hide, 5.6, [(7, -11), (24, -11)], stride: stride, reach: 2)
            context.middleEastMold([
                (
                    hide,
                    [
                        (2, -13), (3, -21), (8, -27), (16, -29), (24, -27.5), (30, -25), (32, -18), (30, -11),
                        (24, -8.5), (10, -8.5), (4, -9),
                    ]
                ),
                (
                    hide,
                    [
                        (37, -23), (42.4, -21), (43.8, -13), (43.4, -6.5), (46, -4), (44.6, -2), (40.8, -3.4),
                        (39.8, -8), (39, -14),
                    ]
                ),
                (hide, [(27, -25), (31, -30), (36, -31), (40.4, -27.6), (42, -21), (40, -16), (35, -14), (29, -16)]),
                (ink.pale, [(37.6, -15.4), (41, -11.6), (46, -12.2), (41.8, -9.6), (37.2, -12.6)]),
                (shade, [(26.6, -26), (31.6, -27.4), (34.4, -22), (32, -15.4), (28.6, -14), (25.6, -20)]),
            ])
            context.disc(CGPoint(x: 37.4, y: -23.4), 0.8, ink.deep)
        }

        static func yak(_ context: GraphicsContext, _ ink: NativeCountryInk, stride: Double) {
            context.middleEastLegs(ink.deep, 3.2, [(8, -7), (28, -7)], stride: stride, reach: 2)
            context.middleEastLine(ink.pale, 1.5, [(35, -19), (33.6, -23.4), (36.4, -27)])
            context.middleEastLine(ink.pale, 1.5, [(37, -18.6), (40.4, -21), (40.6, -25.6)])
            context.middleEastMold([
                (ink.deep, [(4, -19), (-0.6, -16), (-2.4, -8), (0.4, -4), (3, -8), (5, -13)]),
                (
                    ink.deep,
                    [
                        (2, -14), (5, -20.6), (12, -22), (20, -23), (26, -26), (31, -23.6), (33.6, -17), (31.4, -7),
                        (28, -3.6), (24, -5.4), (20, -3), (16, -5), (12, -3), (8, -5), (4, -5),
                    ]
                ),
                (ink.deep, [(30, -20), (35, -21), (38.6, -17), (41, -11), (39, -8.6), (34.6, -10), (31, -13)]),
                (ink.stone, [(38, -11.6), (41, -11.4), (40.8, -8.8), (38.2, -8.8)]),
            ])
            context.middleEastPaint([
                (ink.accent, [(9, -22.4), (21, -23.8), (22, -11.4), (9.4, -11.4)]),
                (ink.roof, [(9.2, -18), (21.4, -18.6), (21.6, -15.6), (9.3, -15)]),
                (ink.accent, [(29.6, -20.6), (31.6, -21.4), (32.6, -9.6), (30.6, -9)]),
            ])
            context.disc(CGPoint(x: 36.4, y: -16.4), 0.7, ink.pale)
        }

        static func donkey(_ context: GraphicsContext, _ ink: NativeCountryInk, stride: Double) {
            let coat = ink.stone, shade = ink.ridge
            context.middleEastLegs(shade, 1.9, [(8.6, -11), (22, -11)], stride: stride + 1.2, reach: 2.6)
            context.middleEastLine(shade, 1, [(4.6, -17), (2.6, -13), (2.8, -8)])
            context.middleEastLegs(coat, 2.1, [(6.4, -11), (24.4, -11)], stride: stride, reach: 2.6)
            context.middleEastMold([
                (shade, [(29, -25.6), (28.6, -32), (30.6, -33), (31.4, -26)]),
                (
                    coat,
                    [
                        (4, -13), (5, -18), (10, -19.6), (18, -18.8), (24, -19.8), (27.4, -17), (26.4, -12.4),
                        (20, -11), (12, -10.8), (6, -11),
                    ]
                ),
                (coat, [(21.6, -18.6), (27, -25.6), (31, -24), (28, -14)]),
                (coat, [(27, -26), (31, -27), (35.6, -21.4), (36.6, -18.6), (34.4, -17.4), (30, -20.6)]),
                (coat, [(27.6, -25.6), (25.4, -32.4), (27.6, -32.6), (30, -26.4)]),
                (ink.pale, [(34.2, -21), (36.4, -20), (37, -18), (34.6, -17)]),
                (ink.leaf, [(10, -18), (12, -22.4), (16, -23.6), (20, -22.4), (21.6, -18)]),
            ])
            context.middleEastPaint([
                (ink.accent, [(10, -18.8), (21.4, -18.8), (19.8, -9.6), (11.6, -9.6)]),
                (ink.roof, [(10.4, -16.6), (21, -16.6), (20.7, -14.8), (10.7, -14.8)]),
                (ink.roof, [(11, -13), (20.4, -13), (20.1, -11.4), (11.3, -11.4)]),
            ])
            context.disc(CGPoint(x: 31.4, y: -23.6), 0.6, ink.deep)
        }

        static func oryx(_ context: GraphicsContext, _ ink: NativeCountryInk, stride: Double) {
            context.middleEastLegs(ink.ridge, 1.8, [(9.4, -13), (23, -13)], stride: stride + 1.2, reach: 2.8)
            context.middleEastLegs(ink.deep, 1.9, [(7, -13), (25, -13)], stride: stride, reach: 2.8)
            context.middleEastLine(ink.ridge, 1.1, [(31, -29), (28, -37), (22.6, -45)])
            context.middleEastLine(ink.deep, 1.1, [(29.8, -29), (25.6, -36), (19.4, -43)])
            context.middleEastLine(ink.pale, 1.2, [(4.6, -20), (2.6, -16), (2.4, -12)])
            context.middleEastMold([
                (ink.deep, [(1.6, -12.4), (3.4, -12.4), (3, -7), (1.6, -7)]),
                (
                    ink.pale,
                    [
                        (4, -16), (5, -21), (11, -22), (19, -21.4), (25, -23.4), (28.6, -19), (26.6, -14),
                        (18, -12.6), (9, -12.8), (5, -13),
                    ]
                ),
                (ink.pale, [(22.6, -21.6), (27.6, -29), (31.4, -27.6), (29, -16)]),
                (ink.pale, [(27.6, -29.4), (31.4, -30), (36.8, -25), (36.4, -22.8), (33.6, -22.8), (30, -25)]),
                (ink.deep, [(32, -28.6), (35, -26), (34, -23.4), (31.6, -25.6)]),
                (ink.stone, [(9, -13.6), (18, -13.6), (26, -15), (18, -12), (9, -12.2)]),
            ])
            context.middleEastPaint([(ink.pale, [(28, -29), (24.6, -30.4), (28.6, -27)])])
        }
    }
#endif
