#if os(iOS)
    import SwiftUI

    enum NativeSouthAfricaScene {
        static let tableMountain: NativeCountryDrawing = { context, ink in
            context.easternAfricaShade(
                .polygon([
                    (40, 124), (56, 108), (66, 96), (72, 82), (78, 71), (82, 62), (85, 58), (88, 63), (92, 72),
                    (100, 82),
                    (112, 124),
                ]), ink.slope, from: 85, ink.mid)
            context.easternAfricaShade(
                .polygon([
                    (190, 124), (197, 94), (203, 80), (206, 68), (209, 63), (212, 63), (215, 70), (218, 82), (228, 98),
                    (228, 124),
                ]),
                ink.slope, from: 211, ink.mid)
            let table = Path.polygon([
                (78, 124), (88, 98), (96, 80), (101, 66), (103, 50), (107, 45), (124, 44), (142, 43), (166, 43.6),
                (184, 42), (190, 45), (192, 58), (196, 74), (204, 92), (216, 124),
            ])
            context.fill(table, with: .color(ink.slope))
            cliffs(context, ink, table)
            context.fill(
                .easternAfricaCurve([
                    (50, 128), (74, 108), (92, 92), (112, 84), (128, 79), (142, 88), (158, 79), (180, 82), (200, 92),
                    (232, 98), (232, 128), (140, 132),
                ]), with: .color(ink.easternAfricaBush))
            context.fill(
                .easternAfricaCurve([
                    (101, 48), (105, 42.4), (118, 39.6), (132, 41), (146, 38), (162, 39.6), (178, 37), (190, 40),
                    (196, 47),
                    (193, 51), (184, 46), (171, 48), (157, 45.6), (143, 49), (127, 45.6), (112, 49),
                ]), with: .color(ink.haze))
        }

        private static func cliffs(_ context: GraphicsContext, _ ink: NativeCountryInk, _ table: Path) {
            var cliff = context
            cliff.clip(to: table)
            for points in [
                [(109.0, 42.0), (114.0, 42.0), (112.0, 58.0), (106.0, 72.0), (107.0, 56.0)],
                [(122.0, 42.0), (128.0, 42.0), (125.0, 56.0), (128.0, 68.0), (119.0, 74.0), (120.0, 56.0)],
                [
                    (139.0, 40.0), (147.0, 40.0), (143.0, 54.0), (147.0, 72.0), (143.0, 92.0), (137.0, 76.0),
                    (139.0, 56.0),
                ],
                [(157.0, 40.0), (163.0, 40.0), (160.0, 56.0), (164.0, 72.0), (155.0, 74.0), (156.0, 54.0)],
                [
                    (174.0, 40.0), (196.0, 40.0), (220.0, 124.0), (190.0, 124.0), (181.0, 88.0), (183.0, 64.0),
                    (176.0, 54.0),
                ],
            ] {
                cliff.fill(.polygon(points), with: .color(ink.mid))
            }
            cliff.fill(.polygon([(100, 57), (192, 54), (192, 55.4), (100, 58.4)]), with: .color(ink.stone))
            cliff.fill(
                .polygon([(141, 54), (145, 54), (144, 66), (147, 78), (143, 90), (141, 76)]), with: .color(ink.ridge))
        }

        static let huts: NativeCountryDrawing = { context, ink in
            for (left, height, width) in [
                (112.0, 7.0, 6.0), (119.0, 10.0, 5.0), (125.0, 6.0, 7.0), (133.0, 9.0, 5.0), (139.0, 6.0, 8.0),
            ] {
                context.easternAfricaShade(
                    .box(left, 107 - height, width, height), ink.pale, from: left + width * 0.6, ink.stone)
            }
            context.water(top: 106, from: 34, ink)
            context.fill(
                .easternAfricaCurve([(52, 120), (90, 115), (140, 117), (232, 114), (232, 120), (140, 121)]),
                with: .color(ink.haze))
            let paints = [
                (ink.accent, ink.pale), (ink.leaf, ink.pale), (ink.pale, ink.roof), (ink.roof, ink.pale),
                (ink.easternAfricaStraw, ink.leaf),
            ]
            for (index, paint) in paints.enumerated() {
                hut(
                    context.easternAfricaPlaced(131 + Double(index) * 16.8, 123, scale: 0.88), ink, wall: paint.0,
                    trim: paint.1)
            }
        }

        private static func hut(
            _ context: GraphicsContext, _ ink: NativeCountryInk, wall: Color, trim: Color
        ) {
            for left in [1.4, 7.0, 12.6] { context.fill(.box(left, -7, 1.5, 8), with: .color(ink.deep)) }
            context.fill(.box(0.6, -26, 14.8, 20), with: .color(wall))
            context.fill(.polygon([(0.6, -26), (8, -35), (15.4, -26)]), with: .color(wall))
            for level in [-24.0, -20.6, -17.2, -13.8] {
                context.fill(.box(0.6, level, 14.8, 0.9), with: .color(wall.mix(with: ink.deep, by: 0.18)))
            }
            context.fill(
                .polygon([(-1.6, -25), (8, -37), (17.6, -25), (15.4, -25), (8, -33.6), (0.6, -25)]), with: .color(trim))
            context.fill(.box(0.6, -9, 14.8, 1.6), with: .color(trim))
            context.fill(.box(4.6, -21, 6.8, 12), with: .color(trim))
            context.fill(.box(5.6, -20, 4.8, 11), with: .color(ink.deep))
            context.fill(.polygon([(4.4, -7), (11.6, -7), (13, 1), (3, 1)]), with: .color(ink.stone))
            context.fill(.polygon([(4, -5), (12, -5), (12.4, -3.8), (3.6, -3.8)]), with: .color(ink.slope))
        }

        static let sand: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([(26, 140), (54, 126), (92, 120), (150, 122), (234, 120.6), (234, 140), (120, 144)]
                ),
                with: .color(ink.easternAfricaStraw))
            for (left, top, width) in [(199.0, 122.0, 11.0), (207.0, 117.0, 18.0)] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, 130), (left + 0.6, top + 5), (left + width * 0.4, top), (left + width * 0.85, top + 3),
                        (left + width, 130),
                    ]), ink.stone, from: left + width * 0.55, ink.slope)
            }
            context.ground(ink)
        }

        static func penguins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [40.0, 58.0, 78.0].enumerated() {
                let beat = travel * 34 + Double(index) * 2
                var bird = context.easternAfricaPlaced(
                    start + 38 * travel, 129, scale: 1.04 - Double((index + 1) % 3) * 0.1)
                for side in [-1.0, 1.0] {
                    let stride = sin(beat) * side
                    bird.fill(
                        .polygon([
                            (-0.6 + stride * 2.2, -3), (2.6 + stride * 2.2, -3),
                            (5.6 + stride * 2.2, -max(0, cos(beat) * side)),
                            (-0.6 + stride * 2.2, 0),
                        ]), with: .color(side > 0 ? ink.deep : ink.ridge))
                }
                bird.rotate(by: .degrees(5 * sin(beat)))
                penguin(bird, ink, flap: 1.6 * sin(beat))
            }
        }

        private static func penguin(_ context: GraphicsContext, _ ink: NativeCountryInk, flap: Double) {
            context.fill(
                .easternAfricaCurve([
                    (-5.8, -1.6), (-4.8, -6), (-4.8, -11), (-3.4, -16), (-2.2, -19.4), (-1.6, -22.8), (1, -25),
                    (4, -24.4),
                    (5.6, -22), (5.2, -18.6), (7, -14), (7.6, -8), (6, -2.6), (1.4, -1.2), (-2.6, -2.6),
                ]), with: .color(ink.deep))
            context.fill(
                .easternAfricaCurve([
                    (1.4, -17.4), (4.8, -17.2), (6.9, -13), (7.3, -8), (5.7, -3), (1.6, -2), (-0.6, -6.4), (-0.4, -13),
                ]), with: .color(ink.pale))
            context.easternAfricaLine([(1, -3.6), (0.9, -10), (2.4, -14.4), (5, -15.2), (6.6, -14.2)], 1.2, ink.deep)
            context.easternAfricaLine(
                [(3.4, -23.4), (0.9, -22.8), (0, -20.4), (0.8, -17.8), (2.6, -16.8)], 1.5, ink.pale)
            context.fill(.polygon([(4.8, -22.8), (9.6, -20.4), (9, -19.6), (4.8, -20)]), with: .color(ink.deep))
            context.disc(CGPoint(x: 3.6, y: -22), 1, ink.easternAfricaClay)
            context.fill(
                .easternAfricaCurve([
                    (-2.6, -15.6), (-0.6, -14.4), (-1.6 - flap * 0.5, -9.4), (-4.4 - flap, -5.4), (-5 - flap, -7),
                    (-3.6 - flap * 0.4, -11),
                ]), with: .color(ink.ridge))
        }
    }
#endif
