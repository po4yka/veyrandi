#if os(iOS)
    import SwiftUI

    enum NativeEswatiniScene {
        static let granite: NativeCountryDrawing = { context, ink in
            let dome = Path.easternAfricaCurve([
                (64, 138), (88, 110), (108, 80), (130, 53), (152, 37), (176, 32), (200, 42), (220, 62), (238, 90),
                (238, 142),
            ])
            context.fill(dome, with: .color(ink.stone))
            var face = context
            face.clip(to: dome)
            face.fill(
                .easternAfricaCurve([
                    (186, 26), (178, 52), (190, 78), (182, 108), (186, 140), (250, 140), (250, 30),
                ]), with: .color(ink.slope))
            for (left, width) in [(122.0, 2.0), (138.0, 4.0), (161.0, 2.4), (197.0, 3.4), (212.0, 2.0)] {
                face.fill(
                    .easternAfricaCurve([
                        (left, 60), (left + 14, 34), (left + 14 + width, 35), (left + width + 2, 62),
                        (left + width - 3, 98), (left - 8, 128), (left - 5, 94),
                    ]), with: .color(left < 180 ? ink.slope : ink.mid))
            }
            context.fill(
                .easternAfricaCurve([
                    (46, 138), (76, 116), (112, 102), (150, 98), (190, 92), (234, 90), (234, 138), (140, 142),
                ]), with: .color(ink.easternAfricaBush))
        }

        static let huts: NativeCountryDrawing = { context, ink in
            context.fill(.box(125.6, 80, 2.4, 40), with: .color(ink.deep))
            context.easternAfricaLine([(127, 100), (134, 90)], 1.6, ink.deep)
            context.easternAfricaCrown([(118, 87, 7.4), (136, 86, 7), (127, 78, 10)], ink)
            for reed in 0..<27 {
                let left = 124 + Double(reed) * 3.6
                context.fill(
                    .box(left, 98 + Double(reed % 3) * 1.5, 2.6, 26),
                    with: .color(reed % 2 == 0 ? ink.roof : ink.easternAfricaClay))
            }
            context.fill(.box(124, 105, 96, 1.4), with: .color(ink.easternAfricaStraw))
            context.fill(.box(124, 115, 96, 1.4), with: .color(ink.easternAfricaStraw))
            beehive(context.easternAfricaPlaced(216, 121, scale: 0.8), ink)
            beehive(context.easternAfricaPlaced(152, 123, scale: 0.8), ink)
            beehive(context.easternAfricaPlaced(187, 126, scale: 1.06), ink)
        }

        private static func beehive(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let shell = Path.easternAfricaDome(0, base: 0, width: 46, height: 35)
            context.easternAfricaShade(shell, ink.easternAfricaStraw, from: 9, ink.easternAfricaClay)
            var weave = context
            weave.clip(to: shell)
            for strand in -5...5 {
                let foot = Double(strand) * 9
                for lean in [-1.0, 1.0] {
                    weave.stroke(
                        Path {
                            $0.move(to: CGPoint(x: foot, y: 1))
                            $0.addQuadCurve(
                                to: CGPoint(x: foot * 0.3 + lean * 11, y: -36), control: CGPoint(x: foot * 0.94, y: -20)
                            )
                        }, with: .color(ink.roof), lineWidth: 0.9)
                }
            }
            weave.fill(.box(-24, -4, 48, 1.4), with: .color(ink.roof))
            context.fill(.polygon([(-3, -33), (3, -33), (1, -40), (-1, -40)]), with: .color(ink.roof))
            context.fill(.easternAfricaDome(-4, base: 0.6, width: 19, height: 18), with: .color(ink.accent))
            context.fill(.easternAfricaDome(-4, base: 0.6, width: 13, height: 13.6), with: .color(ink.deep))
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(36, 140), (76, 126), (150, 124), (234, 123), (234, 138), (130, 142)]),
                with: .color(ink.leaf))
            for (center, height) in [(132.0, 8.0), (170.0, 7.0), (208.0, 9.0)] {
                context.easternAfricaGrass(center, base: 129, height: height, ink.easternAfricaBush)
            }
            context.ground(ink)
        }

        static func rhino(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rhino = context.easternAfricaPlaced(32 + 36 * travel, 129.4, scale: 1.04),
                distance = 36 * travel / 1.04 + 4
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 7, y: -13), fore: CGPoint(x: 28, y: -13), width: 8, ankle: 5, reach: 3.8, lift: 1.6,
                hock: 0.6, toe: 1)
            let hide = ink.slope, fold = ink.mid
            rhino.easternAfricaPair(walk, distance, near: false, fold, ink.ridge)
            rhino.easternAfricaLine([(1, -20), (-1.4, -14), (-1, -10)], 1.2, fold)
            rhino.fill(
                .easternAfricaCurve([
                    (0.6, -14), (1.6, -21), (6, -25), (13, -25.4), (20, -25), (26, -28.6), (31, -28.6), (35, -25.6),
                    (39, -21.4), (43.6, -16.4), (47.6, -12), (48.4, -7), (45, -5), (39.6, -7), (35, -10), (31, -9.6),
                    (26, -8.4), (17, -7.4), (7, -8), (2, -10),
                ]), with: .color(hide))
            rhino.easternAfricaPair(walk, distance, near: true, hide, fold)
            rhino.fill(
                .easternAfricaCurve([(12, -9), (19, -10.6), (26, -10.4), (25, -7.8), (18, -6.8)]), with: .color(fold))
            rhino.easternAfricaLine([(23.6, -25), (22, -18), (24, -11)], 1, fold)
            rhino.easternAfricaLine([(10, -24), (12.4, -17), (10.6, -10)], 1, fold)
            rhino.easternAfricaLine([(32.6, -26), (31.6, -19), (34, -12)], 1, fold)
            for (left, color) in [(33.6, fold), (30.4, hide)] {
                rhino.fill(
                    .polygon([
                        (left - 1.6, -26), (left - 2, -29), (left - 0.4, -31.6), (left + 1.4, -29), (left + 1.4, -25.6),
                    ]),
                    with: .color(color))
            }
            rhino.fill(
                .easternAfricaCurve([(43.4, -16.8), (46, -19.4), (49.6, -26.4), (49.6, -18.6), (47.8, -11.8)]),
                with: .color(ink.easternAfricaStraw))
            rhino.fill(.polygon([(38.6, -22), (42.4, -25.4), (42.8, -17.4)]), with: .color(ink.easternAfricaStraw))
            rhino.disc(CGPoint(x: 38.6, y: -17), 0.95, ink.deep)
            rhino.disc(CGPoint(x: 46.6, y: -9.6), 0.8, ink.ridge)
        }
    }
#endif
