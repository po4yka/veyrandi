#if os(iOS)
    import SwiftUI

    enum NativeLesothoScene {
        static let mountains: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (54, 132), (74, 104), (88, 92), (100, 84), (112, 70), (124, 78), (150, 72), (168, 52), (182, 46),
                    (196, 56), (208, 50), (220, 58), (220, 132),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([
                    (152, 70), (168, 52), (182, 46), (196, 56), (208, 50), (220, 58), (220, 66), (210, 62), (202, 68),
                    (192, 60), (184, 68), (174, 60), (164, 70),
                ]), with: .color(ink.pale))
        }

        static let hatRock: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (60, 132), (80, 112), (98, 100), (108, 88), (114, 82), (144, 82), (152, 90), (166, 102), (190, 116),
                    (220, 120), (220, 132),
                ]), with: .color(ink.easternAfricaBush))
            let tiers: [[(Double, Double)]] = [
                [(98, 92), (106, 80), (110, 71), (117, 66), (143, 65), (151, 72), (154, 81), (162, 92)],
                [(114, 67), (117, 57), (122, 53), (124, 46), (137, 47), (138, 54), (145, 58), (147, 67)],
                [(124, 48), (126, 38), (121, 34), (122, 27), (129, 21), (139, 23), (143, 30), (139, 36), (137, 48)],
            ]
            for tier in tiers {
                context.easternAfricaShade(.polygon(tier), ink.easternAfricaStraw, from: 132, ink.easternAfricaClay)
                var strata = context
                strata.clip(to: .polygon(tier))
                for (level, tilt) in [(33.0, 1.6), (48.0, -1.0), (60.0, 1.4), (69.0, -1.6), (82.0, 2.0)] {
                    strata.fill(
                        .polygon([(94, level + tilt), (166, level - tilt), (166, level + 2), (94, level + 2.6 + tilt)]),
                        with: .color(ink.roof))
                }
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.fill(.hill(40...360, peak: CGPoint(x: 206, y: 16)), with: .color(ink.leaf))
            rondavel(context.easternAfricaPlaced(152, 124, scale: 0.74), ink)
            rondavel(context.easternAfricaPlaced(192, 127, scale: 1.05), ink)
            for (left, height) in [(172.0, 9.0), (177.0, 12.0), (182.0, 8.0)] {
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
            context.fill(
                .polygon([(-15, -33), (-9.6, -39), (9.6, -39), (15, -33), (0, -31.4)]), with: .color(ink.roof))
            context.fill(.polygon([(-2.6, -47), (2.6, -47), (1, -53), (-1, -53)]), with: .color(ink.roof))
        }

        static func pony(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pony = context.easternAfricaPlaced(46 + 48 * travel, 129, scale: 1.1)
            let step = NativeEasternAfricaGait.step(travel, 2.6), coat = ink.roof.mix(with: ink.deep, by: 0.45)
            pony.easternAfricaLegs([(5, -12, 2.8), (20, -12, 2.8)], step: step, ink.deep)
            pony.fill(
                .easternAfricaCurve([(2, -18), (-2, -17), (-4, -11), (-3, -5), (0, -8), (1.6, -13)]),
                with: .color(ink.deep))
            pony.fill(
                .easternAfricaCurve([
                    (1, -17), (5, -20.4), (13, -19.4), (19, -21), (23, -27), (26.6, -30), (29, -28), (33, -23),
                    (31.6, -21),
                    (27.6, -23), (25, -18), (22.6, -11.4), (14, -10), (6, -11), (1.6, -12.6),
                ]), with: .color(coat))
            pony.easternAfricaLegs([(3.6, -12, 3), (21, -13, 3)], step: -step, coat)
            pony.fill(
                .polygon([(18, -21), (22, -28), (26, -31), (25.4, -26.6), (22, -20.6)]), with: .color(ink.deep))
            pony.fill(.polygon([(8, -21), (18, -21.4), (18.6, -12), (7.4, -12)]), with: .color(ink.accent))
            pony.fill(.box(7.8, -18, 10.6, 1.4), with: .color(ink.pale))
            pony.fill(.box(7.6, -14.4, 10.8, 1.4), with: .color(ink.pale))
            pony.disc(CGPoint(x: 28.6, y: -25.6), 0.8, ink.pale)
        }
    }

    enum NativeEswatiniScene {
        static let granite: NativeCountryDrawing = { context, ink in
            let dome = Path.easternAfricaCurve([
                (70, 136), (92, 108), (110, 78), (130, 52), (152, 36), (176, 32), (200, 42), (220, 62), (238, 90),
                (238, 140),
            ])
            context.easternAfricaShade(dome, ink.stone, from: 260, ink.stone)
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
                        (left + width - 3, 98),
                        (left - 8, 128), (left - 5, 94),
                    ]), with: .color(left < 180 ? ink.slope : ink.mid))
            }
            context.fill(
                .easternAfricaCurve([
                    (58, 136), (84, 112), (112, 100), (150, 98), (190, 92), (232, 90), (232, 138),
                ]), with: .color(ink.easternAfricaBush))
        }

        static let huts: NativeCountryDrawing = { context, ink in
            context.tree(126, base: 122, height: 46, ink)
            for reed in 0..<30 {
                let left = 114 + Double(reed) * 3.6
                context.fill(
                    .box(left, 98 + Double(reed % 3) * 1.5, 2.6, 26),
                    with: .color(reed % 2 == 0 ? ink.roof : ink.easternAfricaClay))
            }
            context.fill(.box(114, 105, 106, 1.4), with: .color(ink.easternAfricaStraw))
            context.fill(.box(114, 115, 106, 1.4), with: .color(ink.easternAfricaStraw))
            beehive(context.easternAfricaPlaced(214, 121, scale: 0.86), ink)
            beehive(context.easternAfricaPlaced(148, 123, scale: 0.8), ink)
            beehive(context.easternAfricaPlaced(184, 126, scale: 1.1), ink)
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
            context.fill(.polygon([(-3, -33), (3, -33), (1, -40), (-1, -40)]), with: .color(ink.roof))
            context.fill(.easternAfricaDome(-4, base: 0.6, width: 19, height: 18), with: .color(ink.accent))
            context.fill(.easternAfricaDome(-4, base: 0.6, width: 13, height: 13.6), with: .color(ink.deep))
        }

        static let garden: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(60, 136), (90, 126), (150, 124), (232, 123), (232, 138)]), with: .color(ink.leaf))
            context.ground(ink)
        }

        static func rhino(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rhino = context.easternAfricaPlaced(46 + 40 * travel, 129)
            let step = NativeEasternAfricaGait.step(travel, 1.8)
            rhino.easternAfricaLegs([(8, -9, 5), (28, -9, 5)], step: step, ink.ridge)
            rhino.fill(
                .easternAfricaCurve([
                    (0, -11), (1, -18), (7, -23), (15, -22), (23, -25), (29, -24.6), (34, -20.6), (39, -16), (45, -9.6),
                    (44, -6), (39, -6), (33.6, -9.4), (29, -7.4), (17, -6), (5, -7),
                ]), with: .color(ink.mid))
            rhino.easternAfricaLegs([(5, -10, 5.4), (25, -10, 5.4)], step: -step, ink.mid)
            rhino.easternAfricaLine([(24, -23), (22.6, -15), (25, -9)], 0.9, ink.ridge)
            rhino.easternAfricaLine([(9, -21), (11, -14), (8, -8)], 0.9, ink.ridge)
            rhino.fill(.polygon([(40.4, -14.6), (44.6, -10.6), (47.6, -21)]), with: .color(ink.deep))
            rhino.fill(.polygon([(37, -17.6), (40, -15), (40.4, -21)]), with: .color(ink.deep))
            rhino.fill(.polygon([(30.6, -22.6), (34, -20.6), (33.4, -27)]), with: .color(ink.ridge))
            rhino.disc(CGPoint(x: 37.4, y: -13), 0.9, ink.deep)
            rhino.easternAfricaLine([(0.6, -17), (-1.8, -11)], 1.1, ink.ridge)
        }
    }
#endif
