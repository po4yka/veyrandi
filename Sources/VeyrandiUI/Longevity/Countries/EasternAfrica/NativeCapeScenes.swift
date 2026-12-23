#if os(iOS)
    import SwiftUI

    enum NativeSouthAfricaScene {
        static let tableMountain: NativeCountryDrawing = { context, ink in
            context.fill(
                .polygon([
                    (54, 124), (70, 98), (80, 80), (87, 66), (92, 57), (97, 62), (102, 72), (108, 78), (114, 124),
                ]), with: .color(ink.mid))
            let table = Path.polygon([
                (96, 124), (106, 86), (112, 66), (115, 48), (119, 42), (138, 41), (160, 39), (182, 40), (186, 46),
                (189, 62), (196, 80), (210, 96), (214, 124),
            ])
            context.fill(table, with: .color(ink.slope))
            var cliff = context
            cliff.clip(to: table)
            for points in [
                [(124.0, 38.0), (128.0, 38.0), (126.0, 58.0), (120.0, 74.0), (121.0, 56.0)],
                [(136.0, 38.0), (143.0, 38.0), (140.0, 52.0), (143.0, 70.0), (135.0, 74.0), (134.0, 54.0)],
                [(152.0, 36.0), (160.0, 36.0), (157.0, 56.0), (160.0, 90.0), (152.0, 78.0), (153.0, 56.0)],
                [
                    (170.0, 36.0), (200.0, 36.0), (214.0, 124.0), (184.0, 124.0), (178.0, 84.0), (180.0, 62.0),
                    (172.0, 52.0),
                ],
            ] {
                cliff.fill(.polygon(points), with: .color(ink.mid))
            }
            context.fill(
                .easternAfricaCurve([
                    (70, 126), (92, 102), (116, 88), (142, 82), (170, 84), (196, 90), (232, 96), (232, 128),
                ]), with: .color(ink.easternAfricaBush))
            context.easternAfricaShade(
                .polygon([
                    (182, 124), (196, 90), (203, 72), (206, 62), (210, 57), (216, 57), (220, 62), (220, 124),
                ]), ink.mid, from: 212, ink.ridge)
            for (left, top, width) in [(122.0, 35.0, 44.0), (146.0, 31.0, 36.0), (160.0, 37.0, 32.0)] {
                context.fill(
                    Capsule().path(in: CGRect(x: left, y: top, width: width, height: 7)), with: .color(ink.haze))
            }
        }

        static let huts: NativeCountryDrawing = { context, ink in
            context.water(top: 106, from: 38, ink)
            context.fill(.box(56, 116, 60, 2.6), with: .color(ink.pale))
            let paints = [
                (ink.accent, ink.pale), (ink.leaf, ink.pale), (ink.pale, ink.roof), (ink.roof, ink.pale),
                (ink.easternAfricaStraw, ink.leaf), (ink.slope, ink.pale),
            ]
            for (index, paint) in paints.enumerated() {
                hut(context.easternAfricaPlaced(106 + Double(index) * 19.4, 124), ink, wall: paint.0, trim: paint.1)
            }
        }

        private static func hut(
            _ context: GraphicsContext, _ ink: NativeCountryInk, wall: Color, trim: Color
        ) {
            for left in [1.4, 7.0, 12.6] { context.fill(.box(left, -7, 1.5, 8), with: .color(ink.deep)) }
            context.fill(.box(0.6, -26, 14.8, 20), with: .color(wall))
            context.fill(.polygon([(0.6, -26), (8, -35), (15.4, -26)]), with: .color(wall))
            context.fill(
                .polygon([(-1.6, -25), (8, -37), (17.6, -25), (15.4, -25), (8, -33.6), (0.6, -25)]), with: .color(trim))
            context.fill(.box(0.6, -9, 14.8, 1.6), with: .color(trim))
            context.fill(.box(4.6, -21, 6.8, 12), with: .color(trim))
            context.fill(.box(5.6, -20, 4.8, 11), with: .color(ink.deep))
            context.fill(.polygon([(4.4, -7), (11.6, -7), (13, 1), (3, 1)]), with: .color(ink.stone))
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(34, 138), (64, 124), (100, 120), (150, 122), (232, 121), (232, 138)]),
                with: .color(ink.easternAfricaStraw))
            context.ground(ink)
        }

        static func penguins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [44.0, 58.0, 74.0].enumerated() {
                var bird = context.easternAfricaPlaced(
                    start + 58 * travel, 129, scale: 1.06 - Double((index + 1) % 3) * 0.12)
                bird.rotate(by: .degrees(7 * sin(travel * 44 + Double(index) * 2)))
                penguin(bird, ink)
            }
        }

        private static func penguin(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(.box(0.4, -1.6, 5, 1.6), with: .color(ink.accent))
            context.fill(.polygon([(-3, -4), (-6.4, -0.4), (-1, -1.6)]), with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([
                    (-3.6, -4), (-4, -11), (-2, -16), (-1.8, -20), (1, -22.6), (4, -21.6), (5, -18.6), (4.4, -15),
                    (6, -9), (5, -2.4), (1, -1),
                ]), with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([(1.6, -15), (4.4, -14.6), (6.2, -9), (5, -2.6), (1.4, -2), (0.4, -8)]),
                with: .color(ink.pale))
            context.fill(
                .easternAfricaCurve([(0.6, -19.4), (2.6, -20.8), (4.4, -19), (3.4, -16.6), (1, -16.4)]),
                with: .color(ink.pale))
            context.fill(.polygon([(4.4, -20.6), (8.4, -18.8), (4.6, -18)]), with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([(-2, -14.6), (0, -13), (0.4, -7), (-2.8, -4.4)]), with: .color(ink.ridge))
            context.disc(CGPoint(x: 3, y: -19.6), 0.7, ink.deep)
        }
    }
#endif
