#if os(iOS)
    import SwiftUI

    enum NativeBurundiScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 104, y: 56), radius: 15, ink)
            context.fill(.hill(50...210, peak: CGPoint(x: 128, y: 50)), with: .color(ink.slope))
            context.fill(.hill(110...320, peak: CGPoint(x: 214, y: 74)), with: .color(ink.mid))
        }

        static let royalHouse: NativeCountryDrawing = { context, ink in
            context.fill(.hill(64...300, peak: CGPoint(x: 182, y: 34)), with: .color(ink.easternAfricaBush))
            for post in 0..<11 {
                let left = 196 + Double(post) * 2.4
                context.fill(.box(left, 88 + Double(post % 2) * 1.4, 1.9, 24), with: .color(ink.easternAfricaClay))
            }
            let shell = Path.easternAfricaDome(162, base: 110, width: 82, height: 74)
            context.easternAfricaShade(shell, ink.easternAfricaStraw, from: 170, ink.easternAfricaClay)
            var thatch = context
            thatch.clip(to: shell)
            for tier in 0..<6 {
                let half = 60.0, middle = 50 + Double(tier) * 11
                thatch.stroke(
                    Path {
                        $0.move(to: CGPoint(x: 162 - half, y: middle - 4))
                        $0.addQuadCurve(
                            to: CGPoint(x: 162 + half, y: middle - 4), control: CGPoint(x: 162, y: middle + 6))
                    }, with: .color(ink.roof), lineWidth: 1.1)
            }
            context.fill(.polygon([(159, 38), (165, 38), (163, 26), (161, 26)]), with: .color(ink.roof))
            context.fill(.easternAfricaDome(148, base: 111, width: 30, height: 33), with: .color(ink.roof))
            context.fill(.easternAfricaDome(148, base: 111, width: 19, height: 25), with: .color(ink.deep))
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.easternAfricaBanana(84, base: 118, height: 30, ink)
            context.easternAfricaBanana(207, base: 118, height: 34, ink)
            for center in [100.0, 114.0, 128.0] { drum(context.easternAfricaPlaced(center, 115), ink) }
            context.water(top: 117, from: 34, ink)
            context.ground(ink)
        }

        private static func drum(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let barrel = Path.polygon([(-6, -15), (6, -15), (5.4, -9), (3.2, 0), (-3.2, 0), (-5.4, -9)])
            context.easternAfricaShade(barrel, ink.accent, from: 1.4, ink.roof)
            for peg in 0..<4 { context.fill(.box(-5 + Double(peg) * 2.9, -12, 1.2, 3.4), with: .color(ink.deep)) }
            context.fill(Path(ellipseIn: CGRect(x: -6.4, y: -17.4, width: 12.8, height: 4.4)), with: .color(ink.pale))
        }

        static func lampBoat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.easternAfricaPlaced(44 + 116 * travel, 127)
            for post in [11.0, 31.0] {
                boat.fill(.box(post - 0.5, -13, 1, 8), with: .color(ink.deep))
                boat.fill(.box(post - 3, -13.6, 6, 1.2), with: .color(ink.deep))
                boat.disc(CGPoint(x: post - 2.6, y: -10.8), 1.8, ink.pale)
                boat.disc(CGPoint(x: post + 2.6, y: -10.8), 1.8, ink.pale)
            }
            boat.fill(
                .polygon([(0, -9), (7, -6), (35, -6), (42, -9), (36, 0), (6, 0)]), with: .color(ink.accent))
            boat.fill(.polygon([(3, -4.4), (39, -4.4), (38.2, -2.8), (4, -2.8)]), with: .color(ink.pale))
            boat.fill(.polygon([(17, -6), (19, -9), (25, -9), (27, -6)]), with: .color(ink.deep))
        }
    }

    enum NativeRwandaScene {
        static let volcanoes: NativeCountryDrawing = { context, ink in
            context.easternAfricaShade(
                .polygon([
                    (58, 132), (84, 92), (94, 72), (99, 60), (103, 62), (107, 50), (112, 58), (116, 66), (126, 84),
                    (150, 132),
                ]), ink.mid, from: 107, ink.ridge)
            context.easternAfricaShade(
                .polygon([(150, 132), (178, 86), (196, 56), (200, 52), (208, 52), (212, 57), (226, 84), (226, 132)]),
                ink.mid, from: 205, ink.ridge)
            let peak = Path.polygon([
                (84, 134), (110, 104), (126, 80), (138, 58), (147, 38), (152, 29), (157, 25), (161, 28), (166, 27),
                (171, 36), (180, 56), (194, 80), (210, 102), (232, 134),
            ])
            context.easternAfricaShade(peak, ink.slope, from: 161, ink.mid)
            for (left, top, width) in [
                (118.0, 66.0, 40.0), (146.0, 74.0, 52.0), (82.0, 78.0, 34.0), (186.0, 82.0, 40.0),
            ] {
                context.fill(
                    Capsule().path(in: CGRect(x: left, y: top, width: width, height: 7)), with: .color(ink.haze))
            }
        }

        static let terraces: NativeCountryDrawing = { context, ink in
            for (span, peak, color) in [
                (110.0...330.0, CGPoint(x: 206, y: 46), ink.easternAfricaBush),
                (44.0...230.0, CGPoint(x: 128, y: 34), ink.leaf),
            ] {
                let hill = Path.hill(span, peak: peak)
                context.fill(hill, with: .color(color))
                var field = context
                field.clip(to: hill)
                for terrace in 1..<6 {
                    field.stroke(
                        hill.applying(CGAffineTransform(translationX: 0, y: Double(terrace) * 7.4)),
                        with: .color(color.mix(with: ink.pale, by: 0.32)), lineWidth: 2)
                }
            }
            for (left, top) in [(140.0, 92.0), (156.0, 90.0)] {
                context.wall(CGRect(x: left, y: top, width: 11, height: 8), ink)
                context.gable(CGRect(x: left, y: top, width: 11, height: 8), height: 5, ink.roof)
                context.fill(.box(left + 3, top + 3, 2.6, 5), with: .color(ink.deep))
            }
        }

        static let bamboo: NativeCountryDrawing = { context, ink in
            context.easternAfricaBanana(92, base: 124, height: 24, ink)
            context.easternAfricaBanana(168, base: 122, height: 28, ink)
            for (left, height, lean) in [
                (192.0, 52.0, -5.0), (199.0, 66.0, 2.0), (206.0, 58.0, -2.0), (213.0, 72.0, 5.0),
            ] {
                context.easternAfricaLine([(left, 130), (left + lean, 130 - height)], 2.4, ink.easternAfricaStraw)
                for node in 1..<6 {
                    let part = Double(node) / 6, center = left + lean * part, top = 130 - height * part
                    context.fill(.box(center - 1.6, top, 3.2, 0.9), with: .color(ink.easternAfricaBush))
                    let side = node.isMultiple(of: 2) ? 1.0 : -1.0
                    context.fill(
                        .polygon([(center, top), (center + side * 9, top - 5), (center + side * 5, top + 0.6)]),
                        with: .color(ink.leaf))
                }
            }
            context.fill(
                .easternAfricaCurve([(38, 134), (70, 125), (130, 123), (190, 125), (232, 122), (232, 136)]),
                with: .color(ink.easternAfricaBush))
            context.ground(ink)
        }

        static func gorilla(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let ape = context.easternAfricaPlaced(48 + 84 * travel, 128, scale: 1.12)
            let step = NativeEasternAfricaGait.step(travel, 2.4)
            ape.easternAfricaLegs([(19.6, -15, 5.4), (8.6, -9, 5.4)], step: step, ink.ridge)
            ape.fill(
                .easternAfricaCurve([
                    (0, -9), (1.6, -16), (7, -20), (14, -23), (19, -26.6), (22, -31), (26, -33), (29.6, -30.6),
                    (31, -27), (32.6, -24), (31, -21.4), (27.6, -20.6), (26.6, -15), (22, -10.6), (14, -8.4), (6, -6.4),
                ]), with: .color(ink.deep))
            ape.fill(
                .easternAfricaCurve([(1.6, -14), (4, -18), (10, -21), (15, -22.6), (16.4, -17), (10, -13), (4, -11.4)]),
                with: .color(ink.stone))
            ape.easternAfricaLegs([(24.6, -17, 6), (4.6, -10, 6.4)], step: -step, ink.deep)
            ape.fill(
                .easternAfricaCurve([(28, -28.4), (30.4, -27.4), (32.2, -24.2), (30.8, -22.2), (28, -23.4)]),
                with: .color(ink.slope))
            ape.disc(CGPoint(x: 29.4, y: -26.4), 0.8, ink.deep)
        }
    }

    enum NativeUgandaScene {
        static let gorge: NativeCountryDrawing = { context, ink in
            for (center, top, radius) in [
                (112.0, 46.0, 9.0), (125.0, 39.0, 11.0), (138.0, 37.0, 9.0), (178.0, 33.0, 11.0), (192.0, 29.0, 13.0),
                (208.0, 31.0, 12.0), (219.0, 34.0, 10.0),
            ] {
                context.disc(CGPoint(x: center, y: top), radius, ink.leaf)
            }
            context.fill(.box(142, 42, 30, 80), with: .color(ink.pale))
            context.fill(
                .polygon([
                    (58, 132), (72, 116), (82, 96), (92, 86), (97, 66), (106, 58), (110, 46), (128, 41), (145, 43),
                    (150, 58), (145, 74), (151, 90), (146, 106), (134, 124), (134, 132),
                ]), with: .color(ink.mid))
            context.fill(
                .polygon([
                    (180, 132), (180, 124), (168, 108), (171, 90), (163, 74), (168, 58), (166, 42), (182, 36),
                    (202, 38),
                    (220, 36), (220, 132),
                ]), with: .color(ink.ridge))
            for points in [
                [
                    (128.0, 41.0), (145.0, 43.0), (150.0, 58.0), (145.0, 74.0), (151.0, 90.0), (146.0, 106.0),
                    (134.0, 124.0), (126.0, 100.0), (134.0, 78.0), (126.0, 62.0),
                ],
                [
                    (97.0, 66.0), (106.0, 58.0), (112.0, 80.0), (104.0, 98.0), (108.0, 124.0), (92.0, 124.0),
                    (96.0, 96.0),
                ],
            ] {
                context.fill(.polygon(points), with: .color(ink.ridge))
            }
            for points in [
                [
                    (182.0, 36.0), (190.0, 37.0), (186.0, 62.0), (194.0, 86.0), (186.0, 124.0), (176.0, 118.0),
                    (180.0, 88.0), (174.0, 64.0),
                ],
                [(204.0, 38.0), (212.0, 37.0), (208.0, 70.0), (214.0, 100.0), (206.0, 124.0), (200.0, 100.0)],
            ] {
                context.fill(.polygon(points), with: .color(ink.mid))
            }
        }

        static let falls: NativeCountryDrawing = { context, ink in
            for points in [
                [(151.0, 44.0), (153.4, 44.0), (152.0, 74.0), (156.0, 112.0), (152.0, 112.0), (149.6, 90.0)],
                [(159.0, 43.0), (161.0, 43.0), (159.6, 72.0), (166.0, 114.0), (162.0, 114.0), (157.4, 80.0)],
            ] {
                context.fill(.polygon(points), with: .color(ink.stone))
            }
            for (center, top, radius) in [
                (134.0, 119.0, 8.0), (145.0, 113.0, 10.0), (158.0, 110.0, 11.0), (171.0, 114.0, 10.0),
                (182.0, 120.0, 8.0),
            ] {
                context.disc(CGPoint(x: center, y: top), radius, ink.haze)
            }
            for (center, top, radius) in [
                (80.0, 112.0, 8.0), (92.0, 108.0, 9.0), (103.0, 113.0, 8.0), (212.0, 108.0, 12.0),
            ] {
                context.disc(CGPoint(x: center, y: top), radius, ink.easternAfricaBush)
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.water(top: 118, from: 34, ink)
            for (left, top, width) in [(112.0, 116.0, 14.0), (192.0, 114.0, 18.0)] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, 124), (left + width * 0.2, top + 1), (left + width * 0.7, top), (left + width, 124),
                    ]), ink.stone, from: left + width * 0.55, ink.slope)
            }
            hippo(context.easternAfricaPlaced(134, 127, scale: 1.3), ink)
            context.easternAfricaPapyrus(212, base: 130, height: 30, ink)
            context.ground(ink)
        }

        private static func hippo(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(
                .easternAfricaCurve([(-1, 0.6), (1, -4.4), (5, -5.4), (9, -8), (13, -8), (16, -4), (16, 0.6)]),
                with: .color(ink.easternAfricaClay))
            context.fill(
                .easternAfricaCurve([(17, 0.6), (21, -4), (28, -4.4), (32, 0.6)]), with: .color(ink.easternAfricaClay))
            context.disc(CGPoint(x: 12.8, y: -8.4), 1.6, ink.roof)
            context.disc(CGPoint(x: 8.6, y: -5.6), 0.9, ink.deep)
            context.disc(CGPoint(x: 1.4, y: -3.4), 0.7, ink.roof)
            context.fill(.box(-3, 0.4, 38, 0.9), with: .color(ink.pale))
        }

        static func crane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.easternAfricaPlaced(52 + 38 * travel, 92 - 62 * travel.squareRoot(), scale: 1.05)
            let lift = 11 + 5 * sin(travel * 24 + 0.6)
            bird.easternAfricaLine([(-6, 1), (-22, 4)], 1.1, ink.deep)
            bird.fill(.polygon([(3, -1), (-5, -1), (-14, -lift), (-4, -lift - 1)]), with: .color(ink.stone))
            bird.easternAfricaLine([(6, -1), (13, -4), (19, -4.6)], 2, ink.slope)
            bird.fill(
                .easternAfricaCurve([(-10, 1.6), (-4, -2.4), (4, -3), (9, -1.6), (5, 2.4), (-3, 3.4)]),
                with: .color(ink.slope))
            bird.fill(.polygon([(-6, 0), (-14, 2), (-7, 3.6)]), with: .color(ink.roof))
            bird.fill(.polygon([(5, -1), (-3, -1), (-9, -lift - 6), (3, -lift - 3)]), with: .color(ink.pale))
            bird.fill(
                .polygon([(-9, -lift - 6), (3, -lift - 3), (3.6, -lift * 0.7), (-6.6, -lift * 0.72)]),
                with: .color(ink.deep))
            for ray in 0..<5 {
                let angle = Double.pi * (1.1 + Double(ray) * 0.13)
                bird.easternAfricaLine(
                    [(19, -5.6), (19 + cos(angle) * 5.6, -5.6 + sin(angle) * 5.6)], 1, ink.accent)
            }
            bird.disc(CGPoint(x: 20, y: -5), 2.1, ink.deep)
            bird.disc(CGPoint(x: 20, y: -4.4), 1, ink.pale)
            bird.fill(.polygon([(21.4, -6), (26, -4), (21.4, -3.8)]), with: .color(ink.deep))
        }
    }
#endif
