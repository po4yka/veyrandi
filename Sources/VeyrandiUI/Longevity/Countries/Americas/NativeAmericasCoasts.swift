#if os(iOS)
    import SwiftUI

    enum NativeSaintPierreScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.americasLand(
                ink.slope, [(30, 122), (56, 104), (92, 90), (128, 72), (160, 66), (192, 54), (220, 56)], floor: 122)
            for (left, top, width) in [(112.0, 58.0, 62.0), (172.0, 46.0, 52.0)] {
                context.americasPill(ink.haze, left, top, width, 7)
            }
            context.americasLand(ink.mid, [(60, 122), (100, 104), (140, 94), (180, 82), (220, 80)], floor: 122)
        }

        static let town: NativeCountryDrawing = { context, ink in
            let gold = ink.accent.mix(with: ink.pale, by: 0.3), mint = ink.leaf.mix(with: ink.pale, by: 0.45)
            for (spot, color) in [
                (CGPoint(x: 150, y: 74), mint), (CGPoint(x: 176, y: 68), ink.pale), (CGPoint(x: 202, y: 66), gold),
                (CGPoint(x: 112, y: 92), ink.roof), (CGPoint(x: 137, y: 90), ink.pale), (CGPoint(x: 162, y: 88), gold),
                (CGPoint(x: 187, y: 90), ink.stone), (CGPoint(x: 210, y: 88), ink.roof),
            ] { house(&context, ink, spot, color) }
        }

        private static func house(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ spot: CGPoint, _ color: Color
        ) {
            let left = spot.x, top = spot.y, shade = color.mix(with: ink.deep, by: 0.25)
            context.americasBox(color, left, top, 21, 28)
            context.americasBox(shade, left + 15, top, 6, 28)
            context.americasShape(
                ink.deep, [(left - 2, top + 0.6), (left + 10.5, top - 11), (left + 23, top + 0.6)])
            context.americasShape(color, [(left + 3.4, top + 0.6), (left + 10.5, top - 6), (left + 17.6, top + 0.6)])
            for column in [2.6, 13.6] {
                context.americasBox(ink.haze, left + column - 0.8, top + 3.4, 5.6, 7.4)
                context.americasBox(ink.deep, left + column, top + 4.2, 4, 5.8)
            }
            context.americasBox(ink.haze, left + 5.6, top + 14, 9.8, 14)
            context.americasShape(
                ink.deep, [(left + 4.4, top + 14.4), (left + 10.5, top + 9.6), (left + 16.6, top + 14.4)])
            context.americasBox(shade, left + 8.2, top + 17, 4.6, 11)
        }

        static let port: NativeCountryDrawing = { context, ink in
            context.water(top: 118, from: 20, ink)
            context.americasShape(ink.ridge, [(64, 124), (70, 113), (220, 113), (220, 124)])
            context.americasBox(ink.stone, 69, 112, 151, 2.4)
            for step in 0..<9 { context.americasBox(ink.deep, 82 + Double(step) * 16, 117, 7, 1) }
            context.americasShape(ink.pale, [(82, 112), (85, 48), (97, 48), (100, 112)])
            context.americasShape(ink.stone, [(93, 48), (97, 48), (100, 112), (94, 112)])
            context.americasShape(ink.roof, [(83.7, 76), (85, 48), (97, 48), (98.3, 76)])
            context.americasShape(
                ink.roof.mix(with: ink.deep, by: 0.25), [(93, 48), (97, 48), (98.3, 76), (93.5, 76)])
            context.americasBox(ink.deep, 82, 46, 18, 2.4)
            context.americasBox(ink.deep, 82, 42, 18, 0.9)
            for post in [82.0, 87.6, 93.4, 99] { context.americasBox(ink.deep, post, 42, 0.9, 5) }
            context.americasBox(ink.accent, 87, 36, 8, 10)
            context.americasBox(ink.deep, 90.6, 36, 0.9, 10)
            context.dome(91, base: 36, width: 11, height: 7, ink.roof)
            context.americasBox(ink.ridge, 90.4, 25, 1.2, 5)
            for top in [84.0, 98] { context.americasBox(ink.deep, 88, top, 2.4, 5) }
            context.ground(ink)
        }

        static func dory(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let boat = context.americasPlaced(CGPoint(x: 38 + 78 * travel, y: 127.4))
            boat.americasBox(ink.deep, 15.4, -35, 1.1, 28)
            boat.americasShape(ink.roof, [(17, -33), (33, -36), (34, -13), (17, -11)])
            boat.americasShape(ink.roof.mix(with: ink.deep, by: 0.2), [(27, -34.8), (33, -36), (34, -13), (28, -12.4)])
            boat.americasShape(ink.stone, [(14.8, -29), (14.8, -11), (6, -12)])
            boat.americasShape(ink.accent, [(-3, -11), (10, -8), (30, -8), (45, -12.4), (37, 0), (5, 0)])
            boat.americasShape(
                ink.leaf,
                [(-3, -11), (10, -8), (30, -8), (45, -12.4), (43.6, -9.6), (30, -5.6), (10, -5.6), (-1.4, -8.4)])
        }
    }

    enum NativeSurinameScene {
        static let cathedral: NativeCountryDrawing = { context, ink in
            let wood = ink.accent.mix(with: ink.pale, by: 0.62), shade = ink.accent.mix(with: ink.mid, by: 0.6)
            context.americasBox(wood, 144, 66, 28, 58)
            context.americasShape(ink.ridge, [(142, 67), (158, 48), (174, 67)])
            context.americasShape(wood, [(146, 67), (158, 53), (170, 67)])
            context.disc(CGPoint(x: 158, y: 64), 4.4, ink.pale)
            context.disc(CGPoint(x: 158, y: 64), 3, ink.ridge)
            context.arches(CGRect(x: 146, y: 74, width: 24, height: 16), count: 3, ink.ridge)
            context.arches(CGRect(x: 151, y: 96, width: 14, height: 28), count: 1, ink.deep)
            for left in [130.0, 170] {
                context.americasBox(wood, left, 44, 16, 80)
                context.americasBox(shade, left + 11, 44, 5, 80)
                for top in [44.0, 62, 80, 98] { context.americasBox(ink.pale, left - 1, top, 18, 1.8) }
                context.arches(CGRect(x: left + 1, y: 48, width: 10, height: 12), count: 2, ink.deep)
                context.arches(CGRect(x: left + 3, y: 66, width: 6, height: 11), count: 1, ink.ridge)
                context.arches(CGRect(x: left + 3, y: 84, width: 6, height: 11), count: 1, ink.ridge)
                context.americasShape(ink.mid, [(left - 1, 44), (left + 8, 9), (left + 17, 44)])
                context.americasShape(ink.ridge, [(left + 10, 44), (left + 8, 9), (left + 17, 44)])
                for corner in [left - 1, left + 13.6] {
                    context.americasShape(ink.ridge, [(corner, 44), (corner + 1.7, 35), (corner + 3.4, 44)])
                }
            }
        }

        static let houses: NativeCountryDrawing = { context, ink in
            for (center, height) in [(80.0, 56.0), (125.0, 48.0), (216.0, 66.0)] {
                context.palm(center, base: 124, height: height, lean: 1.5, ink)
            }
            for left in [87.0, 186.0] {
                context.americasBox(ink.pale, left, 88, 36, 40)
                context.americasBox(ink.stone, left + 27, 88, 9, 40)
                context.americasShape(
                    ink.ridge, [(left - 2.4, 89), (left + 7, 70), (left + 29, 70), (left + 38.4, 89)])
                for start in [left + 9, left + 20] {
                    context.americasBox(ink.pale, start, 77, 7, 8)
                    context.americasShape(ink.roof, [(start - 1.4, 77.4), (start + 3.5, 71.6), (start + 8.4, 77.4)])
                    context.americasBox(ink.deep, start + 2, 79, 3, 5)
                }
                for step in 0..<4 {
                    let start = left + 2.6 + Double(step) * 8.4
                    context.americasBox(ink.leaf, start - 0.6, 92, 6.6, 8.4)
                    context.americasBox(ink.deep, start + 1.2, 92, 3, 8.4)
                    context.americasBox(ink.deep, start + 0.6, 108, 4.2, 14)
                }
                context.americasBox(ink.roof, left - 3, 103, 42, 2.4)
                for step in 0..<6 { context.americasBox(ink.haze, left - 2 + Double(step) * 7.7, 105, 1.6, 18) }
            }
        }

        static let green: NativeCountryDrawing = { context, ink in
            context.americasLand(ink.leaf, [(28, 132), (52, 124), (84, 121), (220, 121)])
            for left in [96.0, 195] {
                for step in 0..<3 {
                    context.americasBox(
                        ink.roof, left - Double(step) * 2, 120 + Double(step) * 3, 18 + Double(step) * 4, 3)
                    context.americasBox(
                        ink.pale, left - Double(step) * 2, 120 + Double(step) * 3, 18 + Double(step) * 4, 0.9)
                }
            }
            for (center, top, width) in [
                (66.0, 114.0, 16.0), (138.0, 113.0, 15.0), (152.0, 115.0, 13.0), (178.0, 113.0, 15.0),
            ] {
                context.americasOval(ink.leaf.mix(with: ink.deep, by: 0.35), center - width / 2, top, width, 13)
            }
            context.ground(ink)
        }

        static func ibises(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, seat) in [CGPoint.zero, CGPoint(x: -20, y: 13), CGPoint(x: 6, y: 20)].enumerated() {
                let bird = context.americasPlaced(
                    CGPoint(x: 62 + 44 * travel + seat.x, y: 62 - 36 * travel + seat.y), scale: 0.8, turn: -8)
                let lift = 9 + 6 * sin(travel * 22 + Double(index) * 1.4)
                bird.americasShape(ink.ridge, [(-4, -1), (-10, -lift + 1), (-6, -lift - 2), (1, -1)])
                bird.americasLine(ink.ridge, 0.9, [(-7, 1), (-17, 3)])
                bird.americasBlob(ink.roof, [(-9, 0), (-3, -4), (5, -3), (7, 0), (0, 3.4)])
                bird.americasBend(ink.roof, 2.2, [(4, -1), (9, -4), (13, -4)])
                bird.americasBend(ink.ridge, 1.2, [(13.4, -4), (18, -3.6), (20, 0.6)])
                bird.americasShape(ink.roof, [(-4, 0), (-7, -lift * 0.8), (-1, -lift - 1), (5, -1)])
                bird.americasShape(ink.deep, [(-7, -lift * 0.8), (-7.4, -lift - 3), (-1, -lift - 1)])
            }
        }
    }

    enum NativeSalvadorScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.slope,
                [(120, 92), (150, 74), (168, 56), (178, 42), (186, 41), (196, 54), (212, 70), (220, 74), (220, 92)])
            context.americasShape(
                ink.stone,
                [(178, 42), (186, 41), (196, 54), (212, 70), (220, 74), (220, 92), (190, 92), (194, 70), (184, 54)])
            context.americasLand(ink.leaf, [(140, 92), (164, 82), (190, 76), (220, 72)], floor: 92)
            context.fill(
                Path { path in
                    path.move(to: CGPoint(x: 14, y: 132))
                    path.addCurve(
                        to: CGPoint(x: 78, y: 86), control1: CGPoint(x: 30, y: 104), control2: CGPoint(x: 48, y: 86))
                    path.addLine(to: CGPoint(x: 220, y: 86))
                    path.addLine(to: CGPoint(x: 220, y: 132))
                }, with: .color(ink.mid))
            context.americasRipples(ink.pale, [(74, 92, 16), (102, 97, 12), (192, 95, 14)])
        }

        static let stack: NativeCountryDrawing = { context, ink in
            context.americasShape(
                ink.ridge,
                [
                    (112, 110), (117, 94), (115, 76), (122, 62), (119, 48), (128, 36), (140, 30), (152, 32), (161, 42),
                    (160, 56), (168, 68), (166, 84), (174, 98), (176, 110),
                ])
            context.americasShape(
                ink.mid,
                [
                    (112, 110), (117, 94), (115, 76), (122, 62), (119, 48), (128, 36), (140, 30), (146, 44), (140, 58),
                    (146, 74), (138, 90), (142, 110),
                ])
            for band: NativeAmericasPoints in [
                [(119, 48), (124, 41), (134, 46), (130, 54), (121, 56)],
                [(115, 76), (120, 66), (132, 70), (128, 80), (116, 84)],
                [(117, 94), (130, 92), (128, 102), (114, 103)],
            ] { context.americasShape(ink.slope, band) }
            for band: NativeAmericasPoints in [
                [(148, 48), (160, 52), (160, 56), (149, 52)], [(150, 70), (167, 74), (166.6, 78), (150, 74)],
                [(146, 90), (170, 92), (172, 96), (146, 94)],
            ] { context.americasShape(ink.deep, band) }
            context.americasShape(
                ink.ridge, [(178, 110), (181, 94), (186, 82), (193, 76), (199, 84), (201, 96), (207, 110)])
            context.americasShape(ink.mid, [(178, 110), (181, 94), (186, 82), (193, 76), (190, 92), (193, 110)])
            context.americasCanopy(
                ink.leaf, [(130, 31, 14), (140, 25, 16), (151, 28, 14)], floor: 36)
            for (left, top, width) in [(102.0, 105.0, 40.0), (130.0, 107.0, 56.0), (172.0, 105.0, 42.0)] {
                context.americasPill(ink.pale, left, top, width, 6)
            }
        }

        static let surf: NativeCountryDrawing = { context, ink in
            let crest = ink.mid.mix(with: ink.leaf, by: 0.4)
            context.americasLand(crest, [(40, 132), (54, 116), (74, 102), (92, 104), (112, 118), (150, 124)])
            context.americasBlob(
                ink.pale,
                [
                    (44, 128), (52, 112), (68, 98), (86, 97), (98, 104), (101, 114), (94, 117), (91, 110), (82, 106),
                    (70, 109), (60, 118), (54, 129),
                ])
            context.americasBend(ink.slope, 1.6, [(68, 126), (74, 116), (84, 112)])
            context.americasBend(ink.slope, 1.6, [(80, 127), (85, 121), (92, 120)])
            context.americasLand(ink.pale, [(86, 132), (112, 124), (150, 120), (190, 114), (220, 112)])
            context.americasLand(ink.deep, [(104, 132), (130, 126), (164, 122), (196, 117), (220, 116)])
            context.palm(212, base: 124, height: 62, lean: -8, ink)
            for (center, top, color) in [(181.0, 90.0, ink.roof), (189.0, 86.0, ink.pale), (197.0, 91.0, ink.accent)] {
                context.americasBlob(
                    color,
                    [
                        (center - 1, top), (center + 1, top), (center + 4, top + 12), (center + 3, top + 34),
                        (center - 3, top + 34), (center - 4, top + 12),
                    ])
                context.americasBox(ink.ridge, center - 0.4, top + 4, 0.9, 28)
            }
            context.ground(ink)
        }

        static func pelicans(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, seat) in [CGPoint.zero, CGPoint(x: -16, y: 9), CGPoint(x: -31, y: 19)].enumerated() {
                let sweep = travel - Double(index) * 0.06
                let bird = context.americasPlaced(
                    CGPoint(x: 76 + 22 * travel + seat.x, y: 66 - 30 * travel + seat.y + 3 * sin(sweep * 9)),
                    scale: 0.8, turn: -6)
                let lift = 6 + 4 * sin(sweep * 16)
                bird.americasShape(ink.stone, [(0, -1), (-3, -lift - 2), (3, -lift - 4), (6, -1)])
                bird.americasBlob(ink.ridge, [(-12, 0), (-4, -3.6), (6, -3), (8, 1), (-3, 3.6)])
                bird.americasBend(ink.pale, 2.6, [(6, -1), (10, -1), (10, -6), (13, -6.4)])
                bird.americasShape(ink.accent, [(13, -7.4), (25, -3), (16, -2.4), (13, -4.6)])
                bird.americasShape(ink.ridge, [(-6, -1), (-15, -lift - 3), (-7, -lift - 5), (5, -1)])
                bird.americasShape(ink.mid, [(-4, -1), (-9, -lift * 0.7), (-4, -lift * 0.8), (4, -1)])
            }
        }
    }
#endif
