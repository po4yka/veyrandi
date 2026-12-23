#if os(iOS)
    import SwiftUI

    enum NativeKenyaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (66, 132), (96, 104), (112, 96), (126, 78), (136, 72), (144, 52), (149, 48), (155, 30), (159, 36),
                    (162, 33), (167, 24), (173, 42), (178, 46), (183, 60), (196, 72), (206, 86), (220, 94), (220, 132),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([
                    (167, 24), (173, 42), (178, 46), (183, 60), (196, 72), (206, 86), (220, 94), (220, 132), (160, 132),
                    (172, 96), (164, 74), (170, 54), (165, 38),
                ]), with: .color(ink.mid))
            context.fill(
                .polygon([
                    (144, 52), (149, 48), (155, 30), (159, 36), (162, 33), (165, 38), (164, 48), (158, 46), (155, 56),
                    (150, 54), (146, 64), (141, 60),
                ]), with: .color(ink.pale))
            context.fill(
                .polygon([(168, 38), (173, 42), (178, 46), (181, 56), (176, 54), (173, 60), (170, 50)]),
                with: .color(ink.haze))
        }

        static let acacia: NativeCountryDrawing = { context, ink in
            context.fill(
                .hill(50...330, peak: CGPoint(x: 210, y: 28)), with: .color(ink.easternAfricaStraw))
            for (points, width) in [
                ([(192.0, 124.0), (193.0, 104.0), (180.0, 84.0)], 2.8), ([(193.0, 106.0), (206.0, 84.0)], 2.4),
                ([(192.4, 100.0), (192.0, 82.0)], 2.0),
            ] {
                context.easternAfricaLine(points, width, ink.deep)
            }
            for (left, top, width) in [(160.0, 78.0, 44.0), (174.0, 70.0, 46.0), (190.0, 78.0, 40.0)] {
                context.fill(
                    .easternAfricaCurve([
                        (left, top + 7), (left + width * 0.2, top + 1), (left + width * 0.55, top - 1),
                        (left + width * 0.9, top + 2.6), (left + width, top + 8), (left + width * 0.5, top + 9.4),
                    ]), with: .color(ink.leaf))
            }
        }

        static let plain: NativeCountryDrawing = { context, ink in
            giraffe(context.easternAfricaPlaced(162, 126, scale: -1), ink)
            giraffe(context.easternAfricaPlaced(122, 126, scale: -0.56), ink)
            context.fill(.hill(20...180, peak: CGPoint(x: 90, y: 11)), with: .color(ink.easternAfricaClay))
            context.fill(.hill(110...330, peak: CGPoint(x: 210, y: 9)), with: .color(ink.easternAfricaClay))
            for (left, base) in [(74.0, 126.0), (106.0, 124.0), (170.0, 127.0), (206.0, 126.0)] {
                for blade in 0..<4 {
                    let root = left + Double(blade) * 2
                    context.fill(
                        .polygon([(root - 0.8, base), (root + 0.8, base), (root + Double(blade) - 1.5, base - 7)]),
                        with: .color(ink.leaf))
                }
            }
            context.ground(ink)
        }

        private static func giraffe(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let coat = ink.easternAfricaStraw
            context.easternAfricaLegs([(5, -24, 2.8), (18, -24, 2.8)], step: 1.6, ink.easternAfricaClay)
            let body = Path.easternAfricaCurve([
                (0.6, -25), (3, -31), (10, -34), (17, -39), (22, -50), (26, -61), (28, -66), (31, -66), (37, -61.4),
                (36, -59.4), (30.6, -60), (28.4, -52), (25, -40), (22.6, -28), (18, -22), (8, -21), (2, -21.6),
            ])
            context.fill(body, with: .color(coat))
            var hide = context
            hide.clip(to: body)
            for (left, top, size) in [
                (3.0, -31.0, 4.0), (8.6, -33.0, 4.6), (14.6, -35.0, 4.4), (5.0, -26.0, 3.6), (10.6, -27.4, 4.0),
                (16.4, -29.4, 4.0), (19.4, -40.0, 3.6), (22.0, -46.4, 3.0), (23.6, -52.0, 2.6), (25.4, -57.6, 2.4),
            ] {
                hide.fill(
                    .polygon([
                        (left, top + 0.8), (left + size * 0.6, top), (left + size, top + size * 0.5),
                        (left + size * 0.7, top + size), (left + 0.4, top + size * 0.8),
                    ]), with: .color(ink.roof))
            }
            context.easternAfricaLegs([(3, -24, 3), (20.4, -26, 3)], step: -1, coat)
            context.easternAfricaLine([(1, -28), (-1.4, -20), (-1, -16)], 0.9, ink.roof)
            context.easternAfricaLine([(28.8, -65), (28, -69.4)], 1.1, ink.roof)
            context.easternAfricaLine([(27.2, -64.4), (24.4, -65.4)], 1.4, coat)
            context.disc(CGPoint(x: 31, y: -63.4), 0.8, ink.deep)
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.balloon(&context, ink, CGPoint(x: 62 + 42 * travel, y: 84 - 48 * travel))
        }
    }

    enum NativeSouthSudanScene {
        static let river: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 116, y: 60), radius: 17, ink)
            context.water(top: 106, from: 30, ink)
            for (left, width) in [(70.0, 34.0), (112.0, 40.0), (190.0, 44.0)] {
                context.fill(
                    Capsule().path(in: CGRect(x: left, y: 101.6, width: width, height: 6)),
                    with: .color(ink.easternAfricaBush))
            }
        }

        static let homestead: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (74, 136), (98, 121), (130, 116), (180, 113), (232, 112), (232, 138),
                ]), with: .color(ink.leaf))
            tukul(context.easternAfricaPlaced(116, 120, scale: 0.5), ink)
            tukul(context.easternAfricaPlaced(168, 122), ink)
        }

        private static func tukul(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaShade(.box(-28, -24, 56, 26), ink.easternAfricaClay, from: 8, ink.roof)
            for post in 0..<8 {
                context.fill(.box(-28 + Double(post) * 7.8, -22, 1.6, 24), with: .color(ink.deep))
            }
            context.fill(.easternAfricaDome(-4, base: 2, width: 16, height: 22), with: .color(ink.deep))
            for tier in 0..<4 {
                let base = -20 - Double(tier) * 18.5, half = 42 - Double(tier) * 9.8, even = tier.isMultiple(of: 2)
                context.easternAfricaShade(
                    .polygon([
                        (-half, base), (-half + 11.4, base - 19.5), (half - 11.4, base - 19.5), (half, base),
                        (half * 0.5, base + 2.4), (0, base + 3), (-half * 0.5, base + 2.4),
                    ]), even ? ink.easternAfricaStraw : ink.accent.mix(with: ink.pale, by: 0.52), from: 6,
                    even ? ink.easternAfricaClay : ink.roof.mix(with: ink.pale, by: 0.38))
            }
            context.fill(.polygon([(-2.4, -93), (2.4, -93), (0.8, -100), (-0.8, -100)]), with: .color(ink.roof))
        }

        static let swamp: NativeCountryDrawing = { context, ink in
            for (center, height) in [(66.0, 22.0), (214.0, 38.0)] {
                context.easternAfricaPapyrus(center, base: 130, height: height, ink)
            }
            shoebill(context.easternAfricaPlaced(200, 129, scale: -1.08), ink)
            context.ground(ink)
        }

        private static func shoebill(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for left in [-2.6, 2.0] { context.fill(.box(left, -14, 1.5, 14), with: .color(ink.deep)) }
            context.fill(
                .easternAfricaCurve([
                    (-13, -10), (-9, -20), (-5, -28), (1, -31), (6, -29), (8, -22), (5, -15), (-1, -12.6), (-8, -11.6),
                ]), with: .color(ink.slope))
            context.fill(
                .easternAfricaCurve([(-14, -9), (-9, -20), (-4, -26), (1, -23), (0, -16), (-6, -12.4)]),
                with: .color(ink.ridge))
            context.fill(
                .easternAfricaCurve([
                    (0, -29), (1.4, -36), (-1.6, -41), (3.4, -41.6), (8, -42.4), (11.4, -39), (11, -34.6), (8, -30),
                    (5, -26),
                ]), with: .color(ink.slope))
            context.fill(
                .easternAfricaCurve([
                    (9.4, -40.6), (15, -40), (20.6, -37), (22, -32.4), (20, -33.6), (14, -32.6), (9, -34),
                ]),
                with: .color(ink.accent))
            context.easternAfricaLine([(10, -36), (15, -36), (20.6, -34.6)], 0.8, ink.roof)
            context.disc(CGPoint(x: 8.4, y: -38.4), 1.4, ink.pale)
            context.disc(CGPoint(x: 8.6, y: -38.4), 0.7, ink.deep)
        }

        static func cattle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let step = NativeEasternAfricaGait.step(travel, 2)
            let brown = ink.roof.mix(with: ink.deep, by: 0.35)
            cow(context.easternAfricaPlaced(38 + 34 * travel, 128, scale: 0.92), ink, step, brown)
            cow(context.easternAfricaPlaced(80 + 38 * travel, 129), ink, -step, ink.pale)
        }

        private static func cow(_ context: GraphicsContext, _ ink: NativeCountryInk, _ step: Double, _ coat: Color) {
            context.easternAfricaLegs([(6, -11, 2.6), (22, -11, 2.6)], step: step, ink.ridge)
            context.easternAfricaLine([(1, -18), (-1.6, -12), (-1, -6)], 1.1, ink.ridge)
            context.fill(
                .easternAfricaCurve([
                    (0.4, -15), (3, -19.6), (12, -19.4), (19, -21), (22, -23), (25.6, -21), (29, -22.6), (32, -21),
                    (35.4, -15.4), (33.6, -13.6), (29.6, -15.6), (27, -11), (22, -8.6), (9, -9.4), (2, -10.6),
                ]), with: .color(coat))
            context.easternAfricaLegs([(3.8, -11, 2.8), (23.6, -12, 2.8)], step: -step, coat)
            context.fill(
                .easternAfricaCurve([(8, -18.6), (14, -19), (17, -15), (12, -12), (7, -14)]), with: .color(ink.stone))
            for side in [-1.0, 1.0] {
                var horn = Path()
                horn.move(to: CGPoint(x: 30, y: -20.6))
                horn.addCurve(
                    to: CGPoint(x: 30 + side * 8.6, y: -46), control1: CGPoint(x: 30 + side * 17, y: -22),
                    control2: CGPoint(x: 30 + side * 17, y: -37))
                horn.addCurve(
                    to: CGPoint(x: 30, y: -23.8), control1: CGPoint(x: 30 + side * 13, y: -37),
                    control2: CGPoint(x: 30 + side * 12.4, y: -26))
                context.fill(horn, with: .color(ink.deep))
            }
            context.disc(CGPoint(x: 31.4, y: -18.8), 0.8, ink.deep)
        }
    }

    enum NativeTanzaniaScene {
        static let kilimanjaro: NativeCountryDrawing = { context, ink in
            let massif = Path.polygon([
                (46, 132), (72, 112), (94, 92), (108, 74), (120, 52), (128, 35), (134, 28), (146, 26), (152, 29),
                (162, 26), (170, 29), (178, 43), (186, 58), (192, 63), (198, 54), (202, 50), (205, 56), (209, 51),
                (214, 62), (220, 72), (220, 132),
            ])
            context.fill(massif, with: .color(ink.slope))
            var side = context
            side.clip(to: massif)
            side.fill(
                .polygon([
                    (158, 20), (156, 48), (166, 70), (158, 92), (176, 132), (194, 132), (190, 90), (192, 63), (178, 43),
                    (170, 20),
                ]), with: .color(ink.mid))
            side.fill(
                .polygon([(202, 48), (200, 70), (208, 90), (204, 132), (224, 132), (224, 60)]), with: .color(ink.ridge))
            side.fill(
                .polygon([
                    (119, 54), (128, 35), (134, 28), (146, 26), (152, 29), (158, 27), (157, 44), (150, 60), (146, 46),
                    (140, 62), (135, 48), (129, 66), (125, 56), (118, 64),
                ]), with: .color(ink.pale))
            side.fill(
                .polygon([
                    (158, 27), (162, 26), (170, 29), (178, 43), (183, 52), (176, 50), (172, 62), (166, 48), (161, 58),
                    (157, 44),
                ]), with: .color(ink.haze))
            for (left, top, width) in [
                (70.0, 88.0, 46.0), (104.0, 80.0, 62.0), (152.0, 86.0, 50.0), (180.0, 78.0, 46.0),
            ] {
                context.fill(
                    Capsule().path(in: CGRect(x: left, y: top, width: width, height: 8)), with: .color(ink.haze))
            }
        }

        static let kopje: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(44, 136), (74, 114), (110, 104), (150, 102), (190, 98), (232, 98), (232, 138)]),
                with: .color(ink.easternAfricaBush))
            context.easternAfricaLine([(204, 104), (204, 84)], 3, ink.deep)
            for (lean, rise) in [
                (-13.0, 20.0), (-9.0, 26.0), (-4.6, 30.0), (0.0, 32.0), (4.6, 30.0), (9.0, 26.0), (13.0, 20.0),
            ] {
                context.easternAfricaLine(
                    [(204, 86), (204 + lean * 0.8, 83 - abs(lean) * 0.3), (204 + lean, 86 - rise)], 2.6, ink.leaf)
            }
            for (left, top, width) in [(152.0, 104.0, 30.0), (196.0, 100.0, 34.0), (168.0, 94.0, 40.0)] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, 124), (left + 1, top + 8), (left + width * 0.2, top + 1), (left + width * 0.6, top),
                        (left + width * 0.95, top + 5), (left + width, 124),
                    ]), ink.pale, from: left + width * 0.6, ink.stone)
            }
            lion(context.easternAfricaPlaced(174, 95), ink)
        }

        private static func lion(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaLine([(24, -2.4), (30, -1), (33, 3)], 1.1, ink.roof)
            context.fill(
                .easternAfricaCurve([
                    (2, 0), (3, -5), (8, -7.6), (16, -7), (22, -7.6), (26, -4), (25.6, 0.6), (14, 1), (-3, 1),
                    (-4, -0.6),
                ]), with: .color(ink.easternAfricaStraw))
            context.disc(CGPoint(x: 4, y: -7.4), 5.4, ink.roof)
            context.fill(
                .easternAfricaCurve([(-1.6, -6), (0, -10), (4, -10.4), (6, -7.4), (4, -4.4), (0, -4)]),
                with: .color(ink.easternAfricaStraw))
            context.disc(CGPoint(x: 1.6, y: -7.8), 0.7, ink.deep)
        }

        static let grass: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(36, 138), (70, 124), (120, 118), (170, 119), (232, 116), (232, 138)]),
                with: .color(ink.easternAfricaStraw))
            for (left, base) in [(72.0, 125.0), (150.0, 121.0), (204.0, 122.0), (186.0, 126.0)] {
                for blade in 0..<5 {
                    let root = left + Double(blade) * 1.8
                    context.fill(
                        .polygon([(root - 0.8, base), (root + 0.8, base), (root + Double(blade) - 2, base - 6)]),
                        with: .color(ink.accent))
                }
            }
            context.ground(ink)
        }

        static func herd(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(20.0, 128.0), (53.0, 129.0), (88.0, 129.0)].enumerated() {
                let stride = travel * 34 + Double(index) * 1.6
                let runner = context.easternAfricaPlaced(
                    start.0 + 32 * travel, start.1 - 1.4 * abs(sin(stride)), scale: 0.84 + Double(index) * 0.08)
                wildebeest(runner, ink, sin(stride) * 3.4)
            }
        }

        private static func wildebeest(_ context: GraphicsContext, _ ink: NativeCountryInk, _ step: Double) {
            context.easternAfricaLegs([(4, -10, 1.9), (18, -10, 1.9)], step: step, ink.ridge)
            context.easternAfricaLine([(1, -15), (-4, -14), (-6, -9)], 1.3, ink.deep)
            context.fill(
                .easternAfricaCurve([
                    (0, -13), (3, -16.6), (10, -18), (17, -22), (22, -21), (26, -20.6), (30, -15), (31, -9.6),
                    (28.4, -8.6), (26, -13), (22, -10), (12, -8.6), (3, -9.4),
                ]), with: .color(ink.ridge))
            context.easternAfricaLegs([(3, -10, 2.2), (20, -11, 2.2)], step: -step, ink.deep)
            context.fill(.polygon([(15, -21.4), (24.6, -22), (22, -10), (19.4, -14.6)]), with: .color(ink.deep))
            context.fill(.polygon([(25, -13), (29, -9), (26, -6)]), with: .color(ink.deep))
            for left in [8.0, 11.0, 14.0] { context.fill(.box(left, -17, 0.9, 6), with: .color(ink.deep)) }
            context.easternAfricaLine([(25, -20), (28, -19), (30, -22.4)], 1.1, ink.deep)
        }
    }
#endif
