#if os(iOS)
    import SwiftUI

    enum NativeMauritiusScene {
        static let morne: NativeCountryDrawing = { context, ink in
            context.cloud(74, 40, width: 32, ink)
            context.fill(
                .polygon([
                    (76, 122), (94, 106), (106, 98), (111, 80), (116, 66), (121, 48), (131, 35), (143, 30), (156, 32),
                    (168, 26), (177, 31), (184, 46), (189, 64), (198, 80), (210, 92), (220, 96), (220, 122),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([
                    (168, 26), (177, 31), (184, 46), (189, 64), (198, 80), (210, 92), (220, 96), (220, 122), (160, 122),
                    (166, 90), (160, 62), (165, 44),
                ]), with: .color(ink.ridge))
            for points in [
                [(131.0, 35.0), (143.0, 30.0), (140.0, 56.0), (146.0, 84.0), (136.0, 96.0), (130.0, 62.0)],
                [
                    (156.0, 32.0), (168.0, 26.0), (165.0, 44.0), (160.0, 62.0), (166.0, 90.0), (156.0, 94.0),
                    (152.0, 58.0),
                ],
            ] {
                context.fill(.polygon(points), with: .color(ink.mid))
            }
            context.fill(
                .easternAfricaCurve([
                    (66, 124), (92, 108), (108, 97), (128, 100), (146, 91), (166, 96), (186, 86), (206, 96), (230, 100),
                    (230, 126), (70, 128),
                ]), with: .color(ink.easternAfricaBush))
        }

        static let estate: NativeCountryDrawing = { context, ink in
            context.easternAfricaShade(
                .polygon([(150, 118), (153, 58), (164, 58), (167, 118)]), ink.pale, from: 159.6, ink.stone)
            context.fill(.box(151, 55, 15, 3.4), with: .color(ink.roof))
            for level in 0..<7 {
                context.fill(.box(154.6, 65 + Double(level) * 7, 3.4, 1.4), with: .color(ink.stone))
                context.fill(.box(160.6, 68 + Double(level) * 7, 3.4, 1.4), with: .color(ink.slope))
            }
            context.palm(136, base: 118, height: 42, lean: -4, ink)
            context.palm(176, base: 118, height: 34, lean: 3, ink)
            for cane in 0..<13 {
                let root = 90 + Double(cane) * 3.6
                context.fill(
                    .polygon([(root - 1.2, 118), (root + 1.2, 118), (root + Double(cane % 3) * 2 - 2, 102)]),
                    with: .color(ink.leaf))
            }
            context.fill(
                .polygon([(70, 122), (96, 116), (220, 114), (220, 124), (70, 124)]),
                with: .color(ink.easternAfricaStraw))
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.water(top: 118, from: 32, ink)
            context.fill(
                .easternAfricaCurve([(168, 134), (180, 122), (200, 118), (230, 117), (230, 134)]),
                with: .color(ink.easternAfricaStraw))
            dodo(context.easternAfricaPlaced(206, 128, scale: -1.18), ink)
            context.ground(ink)
        }

        private static func dodo(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for left in [-1.0, 4.0] {
                context.fill(.box(left, -7, 1.8, 7), with: .color(ink.accent))
                context.fill(.box(left, -1.2, 4, 1.2), with: .color(ink.accent))
            }
            for (left, top) in [(-9.6, -16.0), (-11.0, -13.6), (-8.0, -17.6)] {
                context.disc(CGPoint(x: left, y: top), 2, ink.pale)
            }
            context.fill(
                .easternAfricaCurve([
                    (-9, -10), (-8, -14.6), (-2, -17), (3, -17), (5.6, -20), (6, -24.4), (8.8, -27), (12.6, -26.4),
                    (13.8, -23), (12.2, -19.4), (11.6, -13), (8.6, -7.4), (2.6, -5), (-4.6, -5.6),
                ]), with: .color(ink.ridge))
            context.fill(
                .easternAfricaCurve([(-6, -12), (-1, -14.6), (4, -12.4), (1, -9), (-4, -8.8)]), with: .color(ink.stone))
            context.fill(
                .easternAfricaCurve([(12.6, -26), (17.6, -25), (20.8, -21.6), (20, -18.2), (18, -20.2), (12.8, -21)]),
                with: .color(ink.accent))
            context.disc(CGPoint(x: 11, y: -24), 0.9, ink.pale)
        }

        static func pirogue(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.easternAfricaPlaced(44 + 74 * travel, 127)
            boat.easternAfricaLine([(13, -5), (13, -36)], 1.3, ink.deep)
            boat.easternAfricaLine([(13, -8), (35, -9.4)], 1, ink.deep)
            for (points, color) in [
                ([(14.0, -36.0), (35.0, -11.0), (14.0, -9.6)], ink.accent),
                ([(14.0, -22.4), (24.8, -23.2), (30.0, -17.0), (14.0, -15.8)], ink.pale),
                ([(12.0, -33.0), (12.0, -9.6), (1.0, -8.6)], ink.roof),
            ] {
                boat.fill(.polygon(points), with: .color(color))
            }
            boat.fill(.polygon([(-3, -7.4), (38, -6.4), (33, 0), (3, 0)]), with: .color(ink.deep))
            boat.fill(.polygon([(-2.4, -6.4), (37.2, -5.4), (35.6, -3.4), (-0.6, -4)]), with: .color(ink.pale))
        }
    }

    enum NativeReunionScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            for (left, top, radius) in [
                (158.0, 32.0, 6.0), (167.0, 24.0, 8.0), (180.0, 18.0, 10.0), (194.0, 16.0, 8.0),
            ] {
                context.disc(CGPoint(x: left, y: top), radius, ink.haze)
            }
            context.fill(
                .polygon([
                    (52, 132), (76, 112), (98, 98), (116, 78), (132, 60), (142, 46), (149, 43), (155, 48), (164, 48),
                    (170, 41), (180, 50), (194, 66), (208, 76), (220, 82), (220, 132),
                ]), with: .color(ink.mid))
            context.fill(
                .polygon([
                    (155, 48), (164, 48), (170, 41), (180, 50), (194, 66), (208, 76), (220, 82), (220, 132), (158, 132),
                    (168, 100), (162, 74),
                ]), with: .color(ink.ridge))
            context.fill(
                .polygon([
                    (151, 47), (153, 36), (156, 42), (158, 29), (161, 40), (164, 34), (165, 42), (168, 47), (160, 52),
                ]), with: .color(ink.accent))
            context.fill(
                .polygon([
                    (154, 47), (163, 47), (160, 58), (163, 70), (154, 82), (156, 94), (142, 106), (140, 118),
                    (126, 122),
                    (131, 106), (144, 94), (143, 82), (154, 68), (151, 58),
                ]), with: .color(ink.accent))
            context.fill(
                .polygon([(143, 82), (147, 77), (138, 88), (128, 92), (118, 104), (108, 108), (118, 94), (130, 86)]),
                with: .color(ink.roof))
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (132, 134), (146, 114), (166, 106), (196, 102), (232, 98), (232, 134),
                ]), with: .color(ink.easternAfricaBush))
            context.palm(214, base: 112, height: 58, lean: 2, ink)
            context.wall(CGRect(x: 164, y: 98, width: 44, height: 26), ink)
            context.hip(CGRect(x: 170, y: 86, width: 32, height: 10), height: 9, ink.roof)
            context.fill(
                .polygon([(158, 100), (168, 86), (204, 86), (214, 100)]), with: .color(ink.roof))
            context.fill(.polygon([(177, 92), (186, 80), (195, 92)]), with: .color(ink.pale))
            context.fill(
                .polygon([(175, 93), (186, 78), (197, 93), (194, 93), (186, 82.4), (178, 93)]), with: .color(ink.accent)
            )
            context.disc(CGPoint(x: 186, y: 88.6), 1.8, ink.deep)
            for tooth in 0..<14 {
                let left = 158 + Double(tooth) * 4
                context.fill(
                    .polygon([(left, 99.6), (left + 4, 99.6), (left + 4, 101.4), (left + 2, 104), (left, 101.4)]),
                    with: .color(ink.leaf))
            }
            for left in [167.0, 195.0] {
                context.fill(.box(left, 107, 9, 11), with: .color(ink.leaf))
                context.fill(.box(left + 2.6, 108, 3.8, 9), with: .color(ink.deep))
            }
            context.fill(.box(181, 107, 10, 17), with: .color(ink.leaf))
            context.fill(.box(183, 108.6, 6, 15.4), with: .color(ink.deep))
            for left in [160.0, 178.0, 192.4, 210.0] { context.fill(.box(left, 102, 1.4, 22), with: .color(ink.pale)) }
            context.fill(.box(157, 122, 58, 3), with: .color(ink.stone))
        }

        static let coast: NativeCountryDrawing = { context, ink in
            context.water(top: 119, from: 28, ink)
            context.fill(
                .polygon([
                    (112, 132), (118, 122), (126, 118), (134, 121), (144, 119), (158, 124), (220, 124), (220, 132),
                ]), with: .color(ink.deep))
            for (left, top, radius) in [(114.0, 118.0, 4.0), (107.0, 114.0, 5.0), (101.0, 107.0, 3.6)] {
                context.disc(CGPoint(x: left, y: top), radius, ink.haze)
            }
            for (left, radius) in [(150.0, 5.0), (158.0, 4.0), (216.0, 6.0)] {
                context.disc(CGPoint(x: left, y: 124), radius, ink.leaf)
                context.disc(CGPoint(x: left - 1, y: 121), 1.4, ink.accent)
            }
            context.ground(ink)
        }

        static func tropicbird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.easternAfricaPlaced(58 + 52 * travel, 92 - 62 * travel, scale: 1.1)
            let lift = 9 + 5 * sin(travel * 26 + 1)
            bird.easternAfricaLine([(-7, 0.4), (-20, 3), (-33, 9)], 1, ink.mid)
            bird.easternAfricaLine([(-7, 0), (-20, 1), (-34, 5)], 1, ink.mid)
            bird.fill(.polygon([(4, -1), (-4, -1), (-13, -lift), (-3, -lift * 0.72)]), with: .color(ink.stone))
            bird.fill(
                .easternAfricaCurve([
                    (-9, 0), (-3, -3), (5, -3), (10, -3.4), (12.6, -1.4), (10, 0.8), (3, 2.6), (-4, 2),
                ]),
                with: .color(ink.pale))
            bird.fill(.polygon([(5, -1), (-3, -1), (-7, -lift - 5), (1, -lift * 0.7)]), with: .color(ink.pale))
            bird.fill(
                .polygon([(-7, -lift - 5), (-2.6, -lift * 0.86), (-1, -4), (-4.6, -lift * 0.7)]), with: .color(ink.deep)
            )
            bird.fill(.polygon([(12, -2.6), (18, -0.4), (12, 0)]), with: .color(ink.accent))
            bird.fill(.box(8.6, -2.6, 2.6, 1.1), with: .color(ink.deep))
        }
    }
#endif
