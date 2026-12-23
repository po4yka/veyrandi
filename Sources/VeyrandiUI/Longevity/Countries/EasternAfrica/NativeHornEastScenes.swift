#if os(iOS)
    import SwiftUI

    enum NativeEthiopiaScene {
        static let highlands: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (44, 132), (58, 92), (66, 86), (70, 66), (76, 60), (92, 58), (97, 66), (104, 50), (120, 46),
                    (126, 60), (126, 132),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([(92, 58), (97, 66), (104, 50), (120, 46), (126, 60), (126, 132), (90, 132), (96, 84)]),
                with: .color(ink.mid))
            context.fill(
                .polygon([(170, 60), (178, 30), (186, 22), (206, 20), (212, 32), (220, 34), (220, 70)]),
                with: .color(ink.slope))
            context.fill(
                .polygon([(206, 20), (212, 32), (220, 34), (220, 70), (200, 70), (208, 42)]), with: .color(ink.mid))
        }

        static let pit: NativeCountryDrawing = { context, ink in
            let dark = ink.roof.mix(with: ink.deep, by: 0.6), shade = ink.roof.mix(with: ink.deep, by: 0.4)
            context.fill(
                .polygon([
                    (34, 132), (54, 106), (64, 84), (80, 62), (104, 44), (128, 30), (152, 21), (178, 30), (204, 42),
                    (220, 48), (220, 132),
                ]), with: .color(ink.easternAfricaClay))
            context.fill(
                .polygon([(34, 132), (54, 106), (66, 88), (88, 60), (88, 101), (152, 132)]), with: .color(shade))
            context.fill(.polygon([(216, 60), (220, 58), (220, 132), (152, 132), (216, 101)]), with: .color(shade))
            context.fill(.polygon([(152, 28), (88, 60), (88, 106), (152, 76)]), with: .color(dark))
            context.fill(.polygon([(152, 28), (216, 60), (216, 106), (152, 76)]), with: .color(ink.deep))
            context.fill(.polygon([(152, 72), (88, 102), (152, 132), (216, 102)]), with: .color(ink.roof))
        }

        static let church: NativeCountryDrawing = { context, ink in
            for (start, end) in [
                ((-3.0, 1.0), (-1.0, 1.0)), ((1.0, -1.0), (1.0, -3.0)), ((-1.0, 3.0), (1.0, 3.0)),
                ((1.0, 3.0), (1.0, 1.0)), ((1.0, 1.0), (3.0, 1.0)), ((3.0, 1.0), (3.0, -1.0)),
            ] {
                side(context, ink, start, end)
            }
            for (size, color) in [
                (1.0, ink.pale), (0.8, ink.roof), (0.68, ink.pale), (0.46, ink.roof), (0.34, ink.pale),
            ] {
                let cross = [
                    (-1.0, -3.0), (1.0, -3.0), (1.0, -1.0), (3.0, -1.0), (3.0, 1.0), (1.0, 1.0), (1.0, 3.0),
                    (-1.0, 3.0), (-1.0, 1.0), (-3.0, 1.0), (-3.0, -1.0), (-1.0, -1.0),
                ].map { spot(($0.0 * size, $0.1 * size), 0) }
                context.fill(.polygon(cross), with: .color(color))
            }
            for (center, base, height) in [(66.0, 88.0, 16.0), (76.0, 74.0, 18.0), (212.0, 54.0, 24.0)] {
                context.cypress(center, base: base, height: height, ink)
            }
            context.ground(ink)
        }

        private static func spot(_ place: (Double, Double), _ drop: Double) -> (Double, Double) {
            (152 + (place.0 - place.1) * 8, 60 + (place.0 + place.1) * 4 + drop)
        }

        private static func side(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ start: (Double, Double), _ end: (Double, Double)
        ) {
            let lit = start.1 == end.1
            func panel(_ along: ClosedRange<Double>, _ drop: ClosedRange<Double>, _ color: Color) {
                let edges = [along.lowerBound, along.upperBound].map {
                    (start.0 + (end.0 - start.0) * $0, start.1 + (end.1 - start.1) * $0)
                }
                context.fill(
                    .polygon([
                        spot(edges[0], drop.lowerBound), spot(edges[1], drop.lowerBound),
                        spot(edges[1], drop.upperBound), spot(edges[0], drop.upperBound),
                    ]), with: .color(color))
            }
            panel(0...1, 0...46, lit ? ink.easternAfricaStraw : ink.roof)
            for level in [3.0, 17.0, 31.0] {
                panel(0...1, level...(level + 1.6), lit ? ink.pale : ink.easternAfricaClay)
            }
            panel(0.38...0.62, 8...13, ink.deep)
            panel(0.2...0.36, 23...27, ink.deep)
            panel(0.64...0.8, 23...27, ink.deep)
            if start == (1, 1) { panel(0.32...0.68, 35...46, ink.deep) }
            panel(0...1, 44...46, lit ? ink.easternAfricaClay : ink.roof.mix(with: ink.deep, by: 0.3))
        }

        static func vulture(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.easternAfricaPlaced(54 + 40 * travel, 80 - 58 * travel.squareRoot())
            let lift = 3 + 3 * sin(travel * 9 + 2)
            for side in [-1.0, 1.0] {
                bird.fill(
                    .easternAfricaCurve([
                        (side * 21, -lift), (side * 13, -4.6 - lift * 0.7), (side * 4, -3), (0, 0), (side * 6, 2),
                        (side * 14, 0.6 - lift * 0.5),
                    ]), with: .color(ink.ridge))
            }
            bird.fill(.polygon([(-2, 2), (2, 2), (3.6, 9), (0, 14), (-3.6, 9)]), with: .color(ink.deep))
            bird.fill(Path(ellipseIn: CGRect(x: -2.8, y: -6, width: 5.6, height: 11)), with: .color(ink.accent))
            bird.disc(CGPoint(x: 0, y: -6), 1.9, ink.pale)
        }
    }

    enum NativeSomaliaScene {
        static let cape: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 90, y: 74), radius: 16, ink)
            context.water(top: 104, from: 26, ink)
            let cliff = Path.polygon([
                (104, 122), (110, 104), (114, 100), (116, 78), (122, 74), (125, 54), (132, 50), (136, 34), (148, 30),
                (168, 31), (184, 26), (202, 29), (220, 27), (220, 122),
            ])
            context.fill(cliff, with: .color(ink.easternAfricaClay))
            for (points, width) in [
                ([(190.0, 30.0), (189.0, 22.0), (182.0, 16.0)], 2.2), ([(189.0, 23.0), (196.0, 16.0)], 1.8),
            ] {
                context.easternAfricaLine(points, width, ink.deep)
            }
            for (left, top) in [(180.0, 15.0), (188.0, 12.0), (197.0, 15.0)] {
                context.disc(CGPoint(x: left, y: top), 4.6, ink.leaf)
            }
            var strata = context
            strata.clip(to: cliff)
            strata.fill(
                .polygon([
                    (148, 30), (152, 52), (146, 58), (150, 78), (142, 86), (146, 122), (166, 122), (170, 92), (164, 80),
                    (172, 58), (168, 31),
                ]), with: .color(ink.roof))
            strata.fill(
                .polygon([(202, 29), (198, 54), (204, 74), (196, 122), (220, 122), (220, 27)]), with: .color(ink.roof))
            for (level, height) in [(40.0, 2.4), (52.0, 3.4), (66.0, 2.0), (78.0, 3.4), (92.0, 2.4)] {
                strata.fill(.box(90, level, 140, height), with: .color(ink.easternAfricaStraw))
            }
        }

        static let camp: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (62, 134), (88, 118), (120, 112), (166, 108), (232, 104), (232, 136),
                ]), with: .color(ink.easternAfricaStraw))
            hut(context.easternAfricaPlaced(164, 118, scale: 0.74), ink)
            hut(context.easternAfricaPlaced(198, 122, scale: 1.1), ink)
        }

        private static func hut(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let shell = Path.easternAfricaDome(0, base: 0, width: 42, height: 28)
            context.easternAfricaShade(shell, ink.pale, from: 9, ink.stone)
            var mats = context
            mats.clip(to: shell)
            mats.fill(.polygon([(-22, 0), (-22, -30), (-13, -30), (-9, 0)]), with: .color(ink.roof))
            mats.fill(.polygon([(10, 0), (6, -30), (16, -30), (17, 0)]), with: .color(ink.roof))
            for level in [-22.0, -13.0] {
                mats.fill(.box(-30, level, 60, 2.2), with: .color(ink.ridge))
                mats.fill(.box(-30, level + 3.2, 60, 1.1), with: .color(ink.accent))
            }
            context.fill(.easternAfricaDome(-1, base: 0, width: 13, height: 15), with: .color(ink.deep))
            for post in [-14.0, -5.0, 6.0, 15.0] {
                context.easternAfricaLine(
                    [(post, -25 + abs(post) * 0.5), (post * 1.16, -29 + abs(post) * 0.5)], 1, ink.deep)
            }
        }

        static let foreground: NativeCountryDrawing = { context, ink in
            context.disc(CGPoint(x: 172, y: 126), 3.6, ink.leaf)
            context.disc(CGPoint(x: 177, y: 127), 3, ink.leaf)
            context.ground(ink)
        }

        static func camels(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let step = NativeEasternAfricaGait.step(travel, 2.2)
            camel(context.easternAfricaPlaced(30 + 38 * travel, 129, scale: 0.9), ink, step)
            camel(context.easternAfricaPlaced(70 + 40 * travel, 129), ink, -step)
        }

        private static func camel(_ context: GraphicsContext, _ ink: NativeCountryInk, _ step: Double) {
            let coat = ink.roof.mix(with: ink.deep, by: 0.25)
            context.easternAfricaLegs([(6.4, -16, 2), (23, -16, 2)], step: step, ink.roof.mix(with: ink.deep, by: 0.5))
            context.fill(
                .easternAfricaCurve([
                    (1, -19), (4, -23.6), (9, -25.4), (14, -31), (19, -25.6), (23, -23.6), (26, -22), (28.6, -25),
                    (30, -32), (32.6, -35.4), (36, -34.8), (40, -31.6), (38.8, -29.6), (34.6, -30.4), (33.6, -24),
                    (30, -17), (25, -14.6), (15, -14.4), (5, -15),
                ]), with: .color(coat))
            context.easternAfricaLegs([(4.6, -16, 2.4), (24.4, -16, 2.4)], step: -step, coat)
            var frame = Path()
            for (start, rise) in [(-3.0, 16.0), (0.0, 20.0), (3.0, 24.0)] {
                frame.move(to: CGPoint(x: start, y: -20))
                frame.addQuadCurve(
                    to: CGPoint(x: 27 - start * 0.6, y: -24), control: CGPoint(x: 12, y: -26 - rise))
            }
            context.stroke(frame, with: .color(ink.deep), lineWidth: 0.9)
            context.fill(
                Capsule().path(in: CGRect(x: 4.6, y: -31.6, width: 18, height: 6)), with: .color(ink.accent))
            context.fill(.polygon([(7, -27), (20, -27), (21, -17), (6, -17)]), with: .color(ink.pale))
            context.fill(.box(6.2, -23, 14.6, 1.6), with: .color(ink.roof))
            context.disc(CGPoint(x: 35.4, y: -33), 0.7, ink.pale)
        }
    }
#endif
