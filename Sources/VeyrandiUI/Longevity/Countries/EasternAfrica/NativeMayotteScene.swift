#if os(iOS)
    import SwiftUI

    enum NativeMayotteScene {
        static let choungui: NativeCountryDrawing = { context, ink in
            context.easternAfricaCloud(58, 52, width: 36, ink.haze)
            context.fill(
                .easternAfricaCurve([
                    (40, 118), (62, 104), (84, 98), (104, 92), (124, 94), (150, 90), (234, 84), (234, 122), (130, 126),
                ]),
                with: .color(ink.slope))
            let cone = Path.easternAfricaCurve([
                (56, 126), (66, 118), (90, 101), (111, 82), (126, 67), (139, 50), (149.5, 32), (160.6, 21), (172, 32),
                (184.5, 50), (199, 67), (221, 87), (262, 118), (270, 126),
            ])
            context.fill(cone, with: .color(ink.leaf))
            ravines(context, ink, cone)
            context.fill(
                .easternAfricaCurve([
                    (74, 122), (98, 108), (120, 104), (146, 107), (176, 102), (204, 106), (234, 100), (234, 126),
                    (140, 130),
                ]),
                with: .color(ink.easternAfricaBush))
            context.easternAfricaCrown(
                [(104, 107, 4), (111, 104, 5), (119, 105, 4), (150, 106, 4), (158, 104, 5)], ink)
        }

        private static func ravines(_ context: GraphicsContext, _ ink: NativeCountryInk, _ cone: Path) {
            var side = context
            side.clip(to: cone)
            side.fill(
                .polygon([(161, 18), (164, 40), (158, 60), (168, 82), (162, 120), (262, 120), (262, 18)]),
                with: .color(ink.easternAfricaBush))
            for points in [
                [(152.0, 34.0), (155.0, 40.0), (149.0, 62.0), (138.0, 84.0), (144.0, 60.0)],
                [(136.0, 76.0), (139.0, 82.0), (126.0, 98.0), (108.0, 108.0), (122.0, 92.0)],
                [(154.0, 70.0), (156.0, 80.0), (146.0, 102.0), (138.0, 112.0), (146.0, 90.0)],
            ] {
                side.fill(.polygon(points), with: .color(ink.easternAfricaBush))
            }
            for points in [
                [(172.0, 44.0), (178.0, 56.0), (184.0, 78.0), (174.0, 62.0)],
                [(182.0, 70.0), (194.0, 86.0), (206.0, 102.0), (190.0, 92.0)],
            ] {
                side.fill(.polygon(points), with: .color(ink.leaf))
            }
        }

        static let bangas: NativeCountryDrawing = { context, ink in
            context.palm(206, base: 114, height: 52, lean: 5, ink)

            context.fill(
                .easternAfricaCurve([(100, 124), (122, 113.6), (152, 110), (234, 107), (234, 126), (160, 128)]),
                with: .color(ink.easternAfricaStraw))

            banga(context.easternAfricaPlaced(140, 112), ink, ink.accent, ink.pale)
            banga(context.easternAfricaPlaced(168, 111.4), ink, ink.pale, ink.roof)
            context.fill(
                .easternAfricaCurve([(194, 107.6), (205, 109.6), (218, 106.6), (214, 112), (201, 113), (196, 111)]),
                with: .color(ink.roof))
            context.easternAfricaLine([(197, 114.6), (216, 114.4)], 1.2, ink.deep)
            for left in [200.0, 211.0] { context.easternAfricaLine([(left, 108.6), (left - 1, 114.6)], 0.9, ink.deep) }
        }

        private static func banga(_ context: GraphicsContext, _ ink: NativeCountryInk, _ wall: Color, _ paint: Color) {
            context.easternAfricaShade(.box(0, -17, 22, 18), wall, from: 17, wall.mix(with: ink.deep, by: 0.22))
            for tooth in 0..<5 {
                let left = Double(tooth) * 4.4
                context.fill(.polygon([(left, 0), (left + 2.2, -4), (left + 4.4, 0)]), with: .color(paint))
            }
            context.fill(.box(2, -14, 6, 6), with: .color(paint))
            context.fill(.box(3, -13, 4, 4), with: .color(ink.deep))
            context.fill(.box(11, -14.4, 6.4, 15.4), with: .color(paint))
            context.fill(.box(12, -13.4, 4.4, 14.4), with: .color(ink.deep))
            context.fill(.polygon([(-3, -16), (-1, -22), (25, -19.6), (25, -16)]), with: .color(ink.ridge))
            for seam in 0..<6 {
                let left = 1 + Double(seam) * 4
                context.fill(.box(left, -20.6 + Double(seam) * 0.3, 1, 4.4), with: .color(ink.slope))
            }
        }

        static let reef: NativeCountryDrawing = { context, ink in
            context.water(top: 116, from: 24, ink)
            context.fill(.box(112, 117.4, 108, 1.2), with: .color(ink.haze))
            for (left, top, width) in [(150.0, 122.0, 20.0), (184.0, 125.0, 16.0), (128.0, 126.0, 12.0)] {
                context.fill(.box(left, top, width, 1), with: .color(ink.haze))
            }
            context.ground(ink)
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rise = 1 - (1 - travel) * (1 - travel), foot = CGPoint(x: 58 + 18 * travel, y: 121)
            var sea = context
            sea.clip(to: .box(0, 0, 220, 121.6))
            var whale = sea.easternAfricaPlaced(foot.x, foot.y, scale: 1.08)
            whale.rotate(by: .degrees(-66 + 12 * rise))
            whale.translateBy(x: -36 + 34 * rise, y: 0)
            let sweep = 3 * sin(travel * 9)
            whale.fill(
                .easternAfricaCurve([
                    (30, -6), (28 - sweep, -12), (22 - sweep, -20), (18 - sweep, -21.6), (18, -14), (22, -6),
                ]),
                with: .color(ink.ridge))
            let body = Path.easternAfricaCurve([
                (-18, -3), (-4, -6), (4, -8), (8, -11), (12, -9.4), (26, -11), (38, -9.6), (48, -5.6), (54.6, -1),
                (54, 3),
                (47, 7.4), (36, 10.4), (22, 10), (6, 7), (-18, 3),
            ])
            whale.fill(body, with: .color(ink.deep))
            var skin = whale
            skin.clip(to: body)
            skin.fill(
                .easternAfricaCurve([
                    (56, 1.4), (46, 2.4), (38, 4), (28, 3.4), (14, 5), (2, 8), (20, 16), (46, 14), (58, 6),
                ]),
                with: .color(ink.pale))
            for (start, level) in [(16.0, 6.4), (18.0, 8.4), (34.0, 5.0)] {
                skin.easternAfricaLine([(start, level + 0.8), (40, level), (54, level - 3)], 0.8, ink.slope)
            }
            whale.fill(
                .easternAfricaCurve([
                    (31, 4), (30.4, 9), (32 + sweep, 15), (31.6 + sweep, 21), (29 + sweep, 26), (26.4 + sweep, 25),
                    (25.6, 17), (24, 9), (25, 4),
                ]), with: .color(ink.stone))
            whale.fill(
                .easternAfricaCurve([(25, 4), (24, 9), (25.6, 17), (26.4 + sweep, 25), (27.6, 17), (27, 9), (28, 4)]),
                with: .color(ink.mid))
            whale.disc(CGPoint(x: 37, y: 2), 0.95, ink.pale)
            for (left, top) in [(42.0, -5.0), (46.0, -3.6), (50.0, -1.8), (45.0, -0.4)] {
                whale.disc(CGPoint(x: left, y: top), 0.8, ink.mid)
            }
            splash(context.easternAfricaPlaced(foot.x, foot.y), ink, travel)
        }

        private static func splash(_ context: GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let lift = 0.7 + 0.3 * sin(travel * 7 + 0.4)
            context.fill(
                .polygon([
                    (-21, 1), (-19, -7 * lift), (-14, -3), (-12, -14 * lift), (-7, -4), (-3, -9 * lift), (3, -3),
                    (9, -10 * lift),
                    (13, -4), (19, -15 * lift), (21, -4), (27, -7 * lift), (28, 1),
                ]), with: .color(ink.haze))
            context.fill(
                .easternAfricaCurve([
                    (-25, 1.4), (-18, -3), (-11, -5 * lift), (-3, -3), (5, -4.4), (13, -3), (20, -6 * lift), (26, -2.4),
                    (33, 1.4), (4, 3),
                ]), with: .color(ink.pale))
            for (left, top, radius) in [
                (-17.0, -13.0, 1.2), (-9.0, -19.0, 1.0), (24.0, -18.0, 1.3), (30.0, -11.0, 1.0),
            ] {
                context.disc(CGPoint(x: left, y: top * lift), radius, ink.haze)
            }
            context.fill(.box(-34, 4, 26, 1), with: .color(ink.haze))
            context.fill(.box(12, 5, 28, 1), with: .color(ink.haze))
        }
    }
#endif
