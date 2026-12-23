#if os(iOS)
    import SwiftUI

    enum NativeLesothoScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (40, 132), (58, 110), (72, 100), (84, 88), (96, 84), (106, 76), (118, 80), (150, 70), (166, 56),
                    (180, 48), (192, 56), (206, 46), (220, 52), (220, 132),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([(180, 48), (192, 56), (206, 46), (220, 52), (220, 132), (186, 132), (192, 90), (184, 66)]),
                with: .color(ink.mid))
            context.fill(
                .polygon([
                    (158, 62), (166, 56), (180, 48), (192, 56), (206, 46), (220, 52), (220, 62), (212, 56), (204, 64),
                    (194, 60), (184, 68), (177, 58), (166, 66),
                ]), with: .color(ink.pale))
        }

        static let hatRock: NativeCountryDrawing = { context, ink in
            let hill = Path.easternAfricaCone(48...236, 121...150, top: 58)
            context.easternAfricaShade(
                hill, ink.leaf.mix(with: ink.easternAfricaStraw, by: 0.3), from: 140, ink.easternAfricaBush)
            var strata = context
            strata.clip(to: hill)
            for (level, tilt) in [(66.0, 1.0), (76.0, -1.4), (90.0, 1.8)] {
                strata.fill(
                    .polygon([
                        (60, level + 3 + tilt), (112, level + tilt), (136, level + 1.6), (164, level - tilt),
                        (220, level + 4), (220, level + 6.4), (164, level + 2.6 - tilt), (136, level + 5),
                        (112, level + 3 + tilt),
                        (60, level + 5),
                    ]), with: .color(ink.easternAfricaClay))
            }
            for tier in [
                [(116.0, 62.0), (118.0, 53.0), (122.0, 48.6), (149.0, 48.0), (153.0, 53.0), (156.0, 62.0)],
                [
                    (125.0, 50.0), (126.0, 45.0), (122.6, 42.6), (123.0, 36.0), (128.0, 31.0), (143.0, 31.6),
                    (149.0, 36.6), (149.0, 42.0), (145.0, 45.0), (146.6, 50.0),
                ],
            ] {
                let rock = Path.polygon(tier)
                context.easternAfricaShade(rock, ink.easternAfricaStraw, from: 139, ink.easternAfricaClay)
                var bands = context
                bands.clip(to: rock)
                for (level, tilt) in [(36.4, 0.6), (41.4, -0.5), (52.6, 0.7), (57.4, -0.6)] {
                    bands.fill(
                        .polygon([
                            (110, level + tilt), (160, level - tilt), (160, level + 1.3), (110, level + 1.6 + tilt),
                        ]),
                        with: .color(ink.roof))
                }
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (28, 138), (60, 124), (100, 117), (150, 114), (200, 113), (236, 115), (236, 138), (130, 142),
                ]),
                with: .color(ink.leaf))
            rondavel(context.easternAfricaPlaced(154, 122, scale: 0.7), ink)
            rondavel(context.easternAfricaPlaced(194, 126, scale: 1.0), ink)
            for (left, height) in [(169.0, 9.0), (174.0, 12.0), (217.0, 10.0)] {
                for lean in [-4.0, -1.4, 1.4, 4.0] {
                    context.fill(
                        .polygon([(left - 1.4, 129), (left + 1.4, 129), (left + lean, 129 - height)]),
                        with: .color(ink.easternAfricaBush))
                }
                context.easternAfricaLine([(left, 126), (left, 126 - height - 5)], 0.9, ink.easternAfricaBush)
                context.fill(
                    Path(ellipseIn: CGRect(x: left - 1.4, y: 118 - height, width: 2.8, height: 6)),
                    with: .color(ink.accent))
            }
            context.ground(ink)
        }

        private static func rondavel(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.easternAfricaShade(.box(-20, -22, 40, 23), ink.pale, from: 6, ink.stone)
            for row in 0..<4 {
                for block in 0..<5 {
                    let left = -19 + Double(block) * 8 + Double(row % 2) * 3.4
                    context.fill(
                        .box(left, -20 + Double(row) * 5.4, 4.6, 2.6),
                        with: .color(block > 2 ? ink.slope : ink.stone))
                }
            }
            context.fill(.box(-9, -18, 14, 19), with: .color(ink.accent))
            context.fill(.box(-6, -15, 8, 16), with: .color(ink.deep))
            for step in 0..<3 {
                let top = -17 + Double(step) * 6
                context.fill(.polygon([(-9, top), (-6, top + 2.5), (-9, top + 5)]), with: .color(ink.roof))
                context.fill(.polygon([(5, top), (2, top + 2.5), (5, top + 5)]), with: .color(ink.roof))
            }
            context.easternAfricaShade(
                .polygon([(-27, -19), (-15, -33), (-1.6, -48), (1.6, -48), (15, -33), (27, -19), (0, -17.4)]),
                ink.easternAfricaStraw, from: 5, ink.easternAfricaClay)
            for (foot, crown) in [(-20.0, -7.0), (-12.0, -4.4), (-4.0, -1.6), (4.0, 1.6), (12.0, 4.4), (20.0, 7.0)] {
                context.easternAfricaLine([(foot, -21), ((foot + crown) / 2, -31)], 0.9, ink.roof)
            }
            context.fill(
                .polygon([(-14, -34), (-9.6, -39), (9.6, -39), (14, -34), (0, -32.4)]), with: .color(ink.roof))
            context.fill(.polygon([(-2.6, -47), (2.6, -47), (1, -53), (-1, -53)]), with: .color(ink.roof))
        }

        static func pony(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pony = context.easternAfricaPlaced(44 + 40 * travel, 129, scale: 1.06)
            let coat = ink.roof.mix(with: ink.deep, by: 0.42), far = ink.roof.mix(with: ink.deep, by: 0.7)
            let walk = NativeEasternAfricaWalk(
                hind: CGPoint(x: 5.4, y: -15), fore: CGPoint(x: 22, y: -15), width: 5.4, ankle: 2, reach: 5, lift: 2.8,
                hock: 1.7, toe: 1)
            let distance = 40 * travel / 1.06 + 4
            pony.easternAfricaPair(walk, distance, near: false, far, ink.deep)
            pony.fill(
                .easternAfricaCurve([(2.4, -20), (-1.4, -19), (-3.6, -12), (-2.8, -4), (-0.4, -8), (1.6, -14)]),
                with: .color(ink.deep))
            pony.fill(
                .easternAfricaCurve([
                    (0.8, -17), (4, -21.4), (11, -20.6), (17.6, -22), (21.6, -27), (25, -32.4), (28.4, -32),
                    (32, -27.6),
                    (35, -24), (33.4, -21.6), (29, -24.4), (27, -20.6), (25.6, -15.4), (22.6, -12), (13, -11),
                    (5.6, -11.8),
                ]), with: .color(coat))
            pony.easternAfricaPair(walk, distance, near: true, coat, ink.deep)
            pony.fill(
                .easternAfricaCurve([(17, -21.6), (20.6, -28), (24.6, -33.4), (26.4, -31.6), (24, -26), (20.6, -20)]),
                with: .color(ink.deep))
            pony.fill(.polygon([(25.4, -31.6), (25.4, -35.6), (27.6, -32)]), with: .color(coat))
            pony.fill(.polygon([(29, -31), (30.6, -29.8), (34, -24.6), (32.8, -25)]), with: .color(ink.pale))
            pony.fill(.polygon([(8, -22), (17.4, -22.8), (18.4, -11.6), (7.4, -11.6)]), with: .color(ink.accent))
            for level in [-19.4, -14.6] { pony.fill(.box(7.6, level, 10.6, 1.5), with: .color(ink.pale)) }
            pony.fill(.box(7.6, -17, 10.6, 1.3), with: .color(ink.roof))
            pony.fill(
                .easternAfricaCurve([(8, -21.6), (8.4, -24.6), (12.4, -23), (16.6, -25), (17.4, -22), (13, -21)]),
                with: .color(ink.deep))
            pony.disc(CGPoint(x: 28.8, y: -28.6), 0.85, ink.pale)
            pony.easternAfricaLine([(31.4, -23), (24, -21), (17, -22.6)], 0.8, ink.pale)
        }
    }
#endif
