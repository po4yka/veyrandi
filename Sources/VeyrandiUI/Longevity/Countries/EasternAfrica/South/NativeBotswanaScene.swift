#if os(iOS)
    import SwiftUI

    enum NativeBotswanaScene {
        static let delta: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 92, y: 62), radius: 16, ink)
            let grass = ink.leaf.mix(with: ink.pale, by: 0.6)
            context.easternAfricaCrown([(104, 101, 4), (111, 98, 5), (118, 101, 4)], ink)
            context.fill(
                .easternAfricaCurve([
                    (40, 126), (60, 114), (84, 107), (110, 103), (132, 104), (150, 98), (180, 101), (232, 95),
                    (236, 128), (120, 132),
                ]), with: .color(grass))
            for (left, top, width) in [(84.0, 110.0, 18.0), (108.0, 107.6, 20.0), (190.0, 104.0, 22.0)] {
                context.fill(.box(left, top, width, 1.1), with: .color(ink.stone))
            }
        }

        static let island: NativeCountryDrawing = { context, ink in
            for (left, base, height) in [(124.0, 114.0, 46.0), (156.0, 112.0, 58.0), (139.0, 112.0, 82.0)] {
                fanPalm(context.easternAfricaPlaced(left, base), height: height, ink)
            }
            context.fill(
                .polygon([
                    (191, 114), (193, 96), (182, 74), (186, 73), (195, 92), (206, 70), (210, 72), (198, 97), (199, 114),
                ]),
                with: .color(ink.deep))
            for (left, drop) in [(182.0, 7.0), (197.0, 10.0), (209.0, 8.0)] {
                context.fill(.box(left - 0.4, 76, 0.9, drop), with: .color(ink.easternAfricaBush))
                context.fill(
                    Path(ellipseIn: CGRect(x: left - 1.5, y: 75 + drop, width: 3, height: 7)),
                    with: .color(ink.easternAfricaStraw))
            }
            context.easternAfricaCrown(
                [(178, 70, 9), (212, 69, 10), (188, 59, 11), (205, 57, 11), (196, 69, 12)], ink)
            termites(context, ink)
            context.fill(
                .easternAfricaCurve([
                    (88, 124), (100, 114), (126, 110), (160, 110.4), (200, 109), (234, 107), (234, 124), (150, 126),
                ]),
                with: .color(ink.easternAfricaBush))
            for (center, height) in [(108.0, 9.0), (150.0, 8.0), (184.0, 10.0)] {
                context.easternAfricaGrass(center, base: 116, height: height, ink.leaf)
            }
        }

        private static func termites(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaShade(
                .easternAfricaCurve([
                    (162, 116), (166, 105), (165, 97), (168, 90), (168.6, 81), (171, 77), (173.4, 83), (174, 92),
                    (177, 98), (177, 106), (181, 116), (171, 118),
                ]), ink.easternAfricaClay, from: 172, ink.roof)
            for (left, top, height) in [(166.6, 100.0, 7.0), (169.8, 88.0, 6.0), (174.6, 103.0, 8.0)] {
                context.easternAfricaLine(
                    [(left, top), (left + 0.8, top + height)], 0.9, ink.roof.mix(with: ink.deep, by: 0.25))
            }
        }

        private static func fanPalm(_ context: GraphicsContext, height: Double, _ ink: NativeCountryInk) {
            context.fill(
                .polygon([
                    (-1.6, 0), (-1, -height * 0.4), (-1.9, -height * 0.6), (-0.8, -height), (0.8, -height),
                    (1.9, -height * 0.6), (1, -height * 0.4), (1.6, 0),
                ]), with: .color(ink.deep))
            context.fill(
                .polygon([
                    (-2.6, -height + 1), (2.6, -height + 1), (1.6, -height + 8), (0, -height + 6),
                    (-1.8, -height + 8.6),
                ]),
                with: .color(ink.easternAfricaStraw))
            for (index, turn) in [0.84, 2.16, 1.5, 1.2, 1.8, 0.98, 2.02, 1.34, 1.66].enumerated() {
                let angle = Double.pi * turn, reach = 8 + height * 0.05 + (index.isMultiple(of: 2) ? 1.4 : 0)
                let heart = (cos(angle) * reach * 0.5, -height + sin(angle) * reach * 0.5)
                var fan = Path()
                for ray in -3...3 {
                    let spread = angle + Double(ray) * 0.3
                    fan.addPath(
                        .polygon([
                            (heart.0 + sin(spread) * 1.4, heart.1 - cos(spread) * 1.4),
                            (heart.0 + cos(spread) * reach * 0.72, heart.1 + sin(spread) * reach * 0.72),
                            (heart.0 - sin(spread) * 1.4, heart.1 + cos(spread) * 1.4),
                        ]))
                }
                context.easternAfricaLine([(0, -height), heart], 0.9, ink.easternAfricaBush)
                context.fill(fan, with: .color(index < 5 ? ink.easternAfricaBush : ink.leaf))
            }
        }

        static let channel: NativeCountryDrawing = { context, ink in
            context.water(top: 115, from: 32, ink)
            for (center, height) in [(190.0, 24.0), (202.0, 33.0), (213.0, 27.0)] {
                context.easternAfricaPapyrus(center, base: 130, height: height, ink)
            }
            for (left, top) in [(170.0, 122.0), (176.0, 126.0), (60.0, 119.0)] {
                context.fill(Path(ellipseIn: CGRect(x: left, y: top, width: 9, height: 2.6)), with: .color(ink.leaf))
                context.fill(
                    .polygon([(left + 3, top), (left + 4.6, top - 3), (left + 6.2, top)]), with: .color(ink.pale))
            }
            context.ground(ink)
        }

        static func elephants(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (start, base, size) in [(38.0, 127.4, 0.5), (66.0, 128.0, 0.96)] {
                elephant(
                    context.easternAfricaPlaced(start + 42 * travel, base, scale: size), ink,
                    distance: 42 * travel / size + 5, sway: 1.6 * sin(travel * 15 + start))
            }
        }

        private static func elephant(
            _ context: GraphicsContext, _ ink: NativeCountryInk, distance: Double, sway: Double
        ) {
            let hide = ink.slope, shade = ink.mid
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 7.4, y: -17), fore: CGPoint(x: 28, y: -18), width: 9, ankle: 6.4, reach: 4.6,
                lift: 1.6,
                hock: -0.6, toe: 0.7)
            context.easternAfricaPair(walk, distance, near: false, shade, shade)
            context.easternAfricaLine([(1.6, -26), (-0.6, -20), (-0.2, -14 + sway * 0.2)], 1.1, shade)
            context.fill(.polygon([(-0.8, -14.4), (0.4, -14.4), (0.6, -10.6), (-1.2, -10.6)]), with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([
                    (37, -26), (42.6, -31), (45, -24), (46.6 + sway * 0.3, -15), (47.6 + sway * 0.7, -7.6),
                    (50 + sway, -3.4), (52.6 + sway, -3.8), (52 + sway, -1.4), (48 + sway, -1),
                    (44.2 + sway * 0.7, -5.6),
                    (42.6 + sway * 0.3, -13), (40, -20),
                ]), with: .color(hide))
            context.fill(
                .easternAfricaCurve([
                    (1, -20), (2, -28), (7, -32.4), (14, -31.4), (21, -32.6), (27, -36), (32, -36.6), (37, -39.6),
                    (41.6, -37), (43.6, -31), (43, -24), (39, -18.6), (33, -14), (24, -11.6), (12, -11.4), (4, -13),
                ]), with: .color(hide))
            context.fill(
                .easternAfricaCurve([(10, -14), (18, -15.4), (26, -15), (25, -11.8), (17, -11), (11, -11.6)]),
                with: .color(shade))
            context.easternAfricaPair(walk, distance, near: true, hide, hide)
            context.fill(
                .polygon([(39.4, -22), (41.4, -22.6), (45, -17.6), (51.4, -16.6), (46, -15.2), (42.6, -16.8)]),
                with: .color(ink.pale))
            context.fill(
                .easternAfricaCurve([
                    (27.6, -37), (33, -37.4), (35.8, -33), (35.4, -26), (33, -19.4), (30.6, -16), (27, -19.6),
                    (23.6, -26), (23.6, -33),
                ]), with: .color(shade))
            context.fill(
                .easternAfricaCurve([
                    (28.4, -36.4), (32.6, -36.4), (34.6, -32.6), (34.2, -26), (31.8, -20), (30, -18.4), (27, -22),
                    (25, -27), (25, -33),
                ]), with: .color(ink.stone))
            context.disc(CGPoint(x: 39, y: -29.6), 0.95, ink.deep)
        }
    }
#endif
