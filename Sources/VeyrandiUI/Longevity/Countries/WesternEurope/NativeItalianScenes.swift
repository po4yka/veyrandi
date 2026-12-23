#if os(iOS)
    import SwiftUI

    enum NativeItalyScene {
        static let lagoon: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 100, y: 44), radius: 13, ink)
            context.fill(.box(72, 98, 30, 24), with: .color(ink.slope))
            context.dome(87, base: 88, width: 24, height: 20, ink.slope)
            context.fill(.box(78, 87, 18, 12), with: .color(ink.slope))
            context.fill(.box(84.8, 63, 4.4, 7), with: .color(ink.slope))
            context.dome(87, base: 63.4, width: 5, height: 4, ink.slope)
            context.arches(CGRect(x: 78, y: 89, width: 18, height: 8), count: 4, ink.mid)
            context.fill(.box(103, 92, 6, 30), with: .color(ink.slope))
            context.dome(106, base: 92, width: 7, height: 6, ink.slope)
            context.arches(CGRect(x: 80, y: 101, width: 14, height: 18), count: 1, ink.mid)
            context.westernEuropeShape(ink.slope, [(46, 122), (60, 109), (72, 106), (72, 122)])
        }

        static let square: NativeCountryDrawing = { context, ink in
            let brick = ink.roof, shade = ink.roof.mix(with: ink.deep, by: 0.22)
            context.westernEuropeTower(CGRect(x: 120, y: 45, width: 20, height: 71), light: brick, shade: shade)
            for left in [124.0, 128.0, 132.0, 136.0] { context.fill(.box(left, 49, 1.1, 62), with: .color(shade)) }
            context.westernEuropeTower(
                CGRect(x: 118.6, y: 32, width: 22.8, height: 14), light: ink.pale, shade: ink.stone)
            context.arches(CGRect(x: 120, y: 34, width: 20, height: 11), count: 4, ink.ridge)
            context.westernEuropeTower(CGRect(x: 120.6, y: 23.6, width: 18.8, height: 8), light: brick, shade: shade)
            context.fill(.box(118, 30.8, 24, 1.8), with: .color(ink.pale))
            context.westernEuropeShape(ink.leaf, [(119.6, 24), (130, 8), (140.4, 24)])
            context.westernEuropeShape(ink.leaf.mix(with: ink.deep, by: 0.3), [(130, 8), (140.4, 24), (133, 24)])
            context.fill(.box(129.2, 6.2, 1.6, 4), with: .color(ink.accent))
            palace(&context, ink)
        }

        private static func palace(_ context: inout GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.roof.mix(with: ink.pale, by: 0.68)
            context.fill(.box(150, 58, 70, 32), with: .color(wall))
            for row in 0..<3 {
                for column in 0..<9 {
                    let left = 154 + Double(column) * 8 + Double(row % 2) * 4, top = 63 + Double(row) * 10.4
                    context.westernEuropeShape(
                        ink.pale, [(left, top - 2.2), (left + 2.2, top), (left, top + 2.2), (left - 2.2, top)])
                }
            }
            for index in 0..<12 {
                let left = 150 + Double(index) * 6
                context.westernEuropeShape(
                    ink.pale, [(left, 58), (left + 0.8, 53), (left + 2, 50.6), (left + 3.2, 53), (left + 4, 58)])
            }
            context.fill(.box(149, 57, 71, 1.8), with: .color(ink.stone))
            for left in [155.0, 169.0, 197.0, 211.0] {
                context.arches(CGRect(x: left - 2, y: 66, width: 12, height: 17), count: 1, ink.ridge)
            }
            context.fill(.box(181, 62, 13, 23), with: .color(ink.pale))
            context.westernEuropeShape(ink.pale, [(181, 62), (187.5, 54), (194, 62)])
            context.arches(CGRect(x: 182, y: 65, width: 11, height: 16), count: 1, ink.ridge)
            context.fill(.box(149, 88.6, 71, 28), with: .color(ink.pale))
            context.arches(CGRect(x: 150, y: 93.4, width: 70, height: 8), count: 14, ink.ridge)
            for index in 0..<14 { context.disc(CGPoint(x: 150 + Double(index) * 5, y: 91.4), 1.1, ink.ridge) }
            context.fill(.box(149, 101.4, 71, 1.4), with: .color(ink.stone))
            context.arches(CGRect(x: 150, y: 104, width: 70, height: 13), count: 7, ink.ridge)
        }

        static let quay: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.stone, [(96, 121), (104, 115), (220, 115), (220, 121)])
            context.water(top: 118, from: 22, ink)
            for (left, top) in [(56.0, 100.0), (63.0, 105.0), (205.0, 101.0), (212.0, 106.0)] {
                context.fill(.box(left, top, 2.8, 129 - top), with: .color(ink.pale))
                for index in 0..<4 {
                    let start = top + 2 + Double(index) * 5
                    context.westernEuropeShape(
                        ink.roof,
                        [(left, start + 1.4), (left + 2.8, start), (left + 2.8, start + 2.4), (left, start + 3.8)])
                }
                context.disc(CGPoint(x: left + 1.4, y: top), 1.9, ink.accent)
            }
            context.ground(ink)
        }

        static func gondola(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 40 + 98 * travel, y: 125.4 + sin(travel * 14) * 0.6)
            local.westernEuropeShape(ink.roof, [(15, -2), (16, -10), (21, -12.4), (27, -12.4), (31, -10), (32, -2)])
            local.fill(.box(19, -9, 9, 5), with: .color(ink.pale))
            local.westernEuropeShape(ink.accent, [(34, -2), (34.6, -6), (38.6, -6), (39.4, -2)])
            local.westernEuropeCurve(
                ink.deep,
                [
                    (-5, -13), (-1, -6), (7, -2.6), (24, -1.2), (40, -3), (48, -7), (51, -15), (53.4, -15), (52, -5),
                    (44, 0.6), (30, 2.8), (13, 2.6), (2, -1), (-6, -11),
                ])
            local.westernEuropeLine(ink.accent, 1, [(5, -1.6), (14, 0.4), (30, 0.6), (43, -1.8)])
            local.westernEuropeLine(ink.pale, 1.6, [(50.4, -8), (52, -18), (54.6, -19)])
            for index in 0..<4 { local.fill(.box(52, -15.4 + Double(index) * 2.4, 3, 1), with: .color(ink.pale)) }
        }
    }

    enum NativeSanMarinoScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 72, y: 50), radius: 12, ink)
            context.fill(.hill(20...170, peak: CGPoint(x: 90, y: 34)), with: .color(ink.stone))
        }

        static let titano: NativeCountryDrawing = { context, ink in
            let outline: [(Double, Double)] = [
                (32, 132), (56, 116), (74, 104), (84, 90), (92, 82), (104, 82), (110, 92), (118, 82), (125, 64),
                (134, 48), (152, 46), (159, 58), (168, 60), (176, 50), (206, 48), (212, 66), (220, 76), (220, 132),
            ]
            context.westernEuropeShape(ink.stone, outline)
            for shape: [(Double, Double)] in [
                [(98, 82), (104, 82), (110, 92), (112, 110), (100, 118), (102, 98)],
                [(142, 48), (152, 46), (159, 58), (162, 84), (154, 110), (146, 92), (148, 68)],
                [(190, 49), (206, 48), (212, 66), (220, 76), (220, 118), (196, 112), (200, 84)],
            ] {
                context.westernEuropeShape(ink.slope, shape)
            }
            for shape: [(Double, Double)] in [
                [(125, 64), (134, 48), (138, 60), (134, 84), (128, 100), (122, 88)],
                [(176, 50), (184, 50), (184, 74), (176, 96), (170, 78)],
                [(84, 90), (92, 82), (94, 96), (88, 110), (80, 104)],
            ] {
                context.westernEuropeShape(ink.pale, shape)
            }
            context.westernEuropeShape(
                ink.leaf,
                [
                    (32, 132), (56, 116), (72, 105), (84, 110), (96, 104), (110, 112), (124, 102), (140, 110),
                    (156, 100), (174, 106), (190, 98), (208, 104), (220, 98), (220, 132),
                ])
            tower(&context, ink, CGRect(x: 93, y: 60, width: 9, height: 24), roofed: false)
            context.westernEuropeTower(CGRect(x: 129, y: 40, width: 27, height: 9), light: ink.pale, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 129, y: 37, width: 27, height: 3.4), count: 5, ink.pale)
            tower(&context, ink, CGRect(x: 137, y: 22, width: 12, height: 24), roofed: false)
            context.westernEuropeTower(CGRect(x: 172, y: 38, width: 38, height: 13), light: ink.pale, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 172, y: 35, width: 38, height: 3.4), count: 7, ink.pale)
            tower(&context, ink, CGRect(x: 183, y: 19, width: 16, height: 30), roofed: true)
        }

        private static func tower(
            _ context: inout GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, roofed: Bool
        ) {
            context.westernEuropeTower(frame, light: ink.pale, shade: ink.slope)
            context.fill(.box(frame.minX - 1.4, frame.minY - 1, frame.width + 2.8, 3), with: .color(ink.stone))
            if roofed { context.hip(frame.insetBy(dx: 2, dy: -3), height: 6, ink.roof) }
            context.westernEuropeBattlement(
                CGRect(x: frame.minX - 1.4, y: frame.minY - 4, width: frame.width + 2.8, height: 3.4), count: 4,
                ink.pale)
            context.fill(.box(frame.midX - 2.4, frame.minY + 6, 2.2, 5), with: .color(ink.deep))
            context.fill(.box(frame.midX - 2.4, frame.minY + 15, 2.2, 4), with: .color(ink.deep))
        }

        static let village: NativeCountryDrawing = { context, ink in
            for (left, top, width) in [
                (138.0, 116.0, 15.0), (153.0, 110.0, 14.0), (174.0, 114.0, 17.0), (191.0, 107.0, 15.0),
                (206.0, 113.0, 14.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 131 - top)
                context.westernEuropeTower(frame, light: ink.westernEuropeSand, shade: ink.stone)
                context.hip(frame, height: 5, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 2, width: width - 2, height: 9), columns: 3, rows: 1, ink.ridge)
            }
            for (center, height) in [(170.0, 26.0), (134.0, 22.0), (127.0, 17.0)] {
                context.cypress(center, base: 129, height: height, ink)
            }
            context.westernEuropeTower(CGRect(x: 40, y: 112, width: 20, height: 18), light: ink.pale, shade: ink.stone)
            context.fill(.box(37, 109, 27, 3.4), with: .color(ink.ridge))
            context.fill(.box(44, 117, 8, 13), with: .color(ink.deep))
            context.ground(ink)
        }

        static func cable(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let start = CGPoint(x: 58, y: 106), end = CGPoint(x: 172, y: 52), sag = CGPoint(x: 116, y: 96)
            for drop in [0.0, 2.4] {
                var line = Path()
                line.move(to: CGPoint(x: start.x, y: start.y + drop))
                line.addQuadCurve(
                    to: CGPoint(x: end.x, y: end.y + drop), control: CGPoint(x: sag.x, y: sag.y + drop))
                context.stroke(line, with: .color(ink.ridge), lineWidth: 0.8)
            }
            let part = 0.06 + 0.6 * travel, rest = 1 - part
            var local = context
            local.translateBy(
                x: rest * rest * start.x + 2 * rest * part * sag.x + part * part * end.x,
                y: rest * rest * start.y + 2 * rest * part * sag.y + part * part * end.y)
            local.fill(.box(-4, -1, 8, 1.8), with: .color(ink.deep))
            local.westernEuropeLine(ink.deep, 1.1, [(0, 0), (0, 6)])
            local.westernEuropeShape(ink.accent, [(-9, 6), (9, 6), (10, 16), (7.6, 19), (-7.6, 19), (-10, 16)])
            local.fill(.box(-9.6, 5, 19.2, 1.8), with: .color(ink.deep))
            local.windows(CGRect(x: -9, y: 7.4, width: 18, height: 7), columns: 3, rows: 1, ink.pale)
            local.fill(.box(-9.6, 15, 19.2, 1.2), with: .color(ink.pale))
        }
    }

    enum NativeVaticanScene {
        static let dome: NativeCountryDrawing = { context, ink in
            context.translateBy(x: 0, y: 4.4)
            for center in [122.0, 198.0] {
                context.westernEuropeTower(
                    CGRect(x: center - 7, y: 68, width: 14, height: 12), light: ink.pale, shade: ink.stone)
                context.arches(CGRect(x: center - 6, y: 70, width: 12, height: 9), count: 3, ink.ridge)
                context.dome(center, base: 68, width: 16, height: 11, ink.slope)
                context.fill(.box(center - 1.4, 53.6, 2.8, 4.4), with: .color(ink.pale))
            }
            context.westernEuropeTower(CGRect(x: 134, y: 66, width: 52, height: 14), light: ink.stone, shade: ink.slope)
            context.westernEuropeTower(CGRect(x: 138, y: 49, width: 44, height: 18), light: ink.pale, shade: ink.stone)
            context.windows(CGRect(x: 138, y: 50, width: 44, height: 16), columns: 7, rows: 1, ink.ridge)
            context.fill(.box(136, 47.6, 48, 2.4), with: .color(ink.mid))
            context.dome(160, base: 48, width: 44, height: 29, ink.slope)
            for (foot, bend) in [(-20.0, -17.0), (-10.4, -9.0), (0.0, 0.0), (10.4, 9.0), (20.0, 17.0)] {
                var rib = Path()
                rib.move(to: CGPoint(x: 160 + foot, y: 47))
                rib.addQuadCurve(to: CGPoint(x: 160 + foot * 0.1, y: 20), control: CGPoint(x: 160 + bend * 1.1, y: 27))
                context.stroke(rib, with: .color(ink.pale), lineWidth: 1.3)
            }
            context.fill(.box(155.4, 12.6, 9.2, 7.6), with: .color(ink.pale))
            context.arches(CGRect(x: 156, y: 14, width: 8, height: 6), count: 3, ink.ridge)
            context.westernEuropeShape(ink.slope, [(154.6, 12.8), (160, 7.6), (165.4, 12.8)])
            context.disc(CGPoint(x: 160, y: 7), 1.3, ink.accent)
            context.fill(.box(159.5, 1.8, 1, 5), with: .color(ink.accent))
            context.fill(.box(158.2, 3.2, 3.6, 0.9), with: .color(ink.accent))
        }

        static let basilica: NativeCountryDrawing = { context, ink in
            context.fill(.box(106, 80, 108, 42), with: .color(ink.stone))
            context.fill(.box(104, 78.4, 112, 2), with: .color(ink.pale))
            context.windows(CGRect(x: 108, y: 81, width: 104, height: 6), columns: 11, rows: 1, ink.ridge)
            context.fill(.box(104, 87.4, 112, 2.6), with: .color(ink.pale))
            for index in 0..<9 {
                let left = 110 + Double(index) * 11.4
                context.fill(.box(left, 93, 6.4, 8), with: .color(ink.ridge))
                context.fill(.box(left, 105, 6.4, 17), with: .color(index % 4 == 0 ? ink.mid : ink.ridge))
            }
            for left in [106.0, 117.4, 128.6, 140.0, 151.4, 162.8, 174.2, 185.8, 197.0, 208.4] {
                context.fill(.box(left, 90, 4.6, 32), with: .color(ink.pale))
            }
            context.westernEuropeShape(ink.pale, [(138, 88), (160, 77.4), (182, 88)])
            context.westernEuropeShape(ink.slope, [(146, 86.4), (160, 80), (174, 86.4)])
            for center in [111.0, 209.0] {
                context.westernEuropeShape(
                    ink.pale, [(center - 6, 79), (center - 4, 71), (center + 4, 71), (center + 6, 79)])
                context.disc(CGPoint(x: center, y: 75), 2.8, ink.ridge)
                context.disc(CGPoint(x: center, y: 75), 1.7, ink.pale)
            }
            for step in 0..<3 {
                context.fill(
                    .box(104 - Double(step) * 3, 119.6 + Double(step) * 1.8, 112 + Double(step) * 6, 1.9),
                    with: .color(step == 1 ? ink.stone : ink.pale))
            }
        }

        static let piazza: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.slope, [(18, 132), (34, 124), (220, 124), (220, 132)])
            for index in 0..<13 {
                let part = Double(index) / 12, left = 46 + part * 56, top = 108 - part * 6
                context.fill(.box(left, top, 2.4, 127 - part * 2.4 - top), with: .color(ink.pale))
                context.fill(.box(left + 2.4, top, 1.9, 127 - part * 2.4 - top), with: .color(ink.ridge))
            }
            context.westernEuropeShape(ink.pale, [(43, 105.6), (107, 98.8), (107, 103.4), (43, 109.6)])
            context.westernEuropeShape(ink.mid, [(43, 108.6), (107, 102.4), (107, 103.8), (43, 110)])
            context.westernEuropeShape(ink.pale, [(213, 98.8), (220, 99.4), (220, 104), (213, 103.4)])
            for left in [214.0, 218.4] { context.fill(.box(left, 103, 2.4, 22), with: .color(ink.pale)) }
            context.westernEuropeShape(
                ink.accent.mix(with: ink.pale, by: 0.35), [(74, 120), (75.6, 78), (78, 73), (78, 120)])
            context.westernEuropeShape(ink.westernEuropeBrown, [(78, 120), (78, 73), (80.4, 78), (82, 120)])
            context.fill(.box(71.6, 119, 12.8, 5), with: .color(ink.pale))
            context.fill(.box(69.6, 123.6, 16.8, 4), with: .color(ink.stone))
            context.ground(ink)
        }

        static func doves(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (start, size, lag) in [
                (CGPoint(x: 44, y: 94), 1.1, 0.0), (CGPoint(x: 14, y: 90), 0.8, 0.9),
            ] {
                var local = context
                local.translateBy(x: start.x + 58 * travel, y: start.y - 54 * travel)
                local.scaleBy(x: size, y: size)
                local.rotate(by: .degrees(-16))
                let beat = 0.4 + 0.6 * cos(travel * 10 * .pi - lag)
                local.westernEuropeShape(
                    ink.slope, [(-1, -1), (5, -1.4), (7, -8 * beat), (4, -14 * beat), (0, -9 * beat)])
                local.westernEuropeShape(ink.stone, [(-7, 0), (-15, -2.6), (-16.4, 0.6), (-14, 3.4), (-6, 2)])
                local.westernEuropeCurve(
                    ink.pale, [(-9, 0.4), (-2, -2.8), (5, -3), (9, -4.6), (12, -2.6), (9.4, 0.8), (3, 3.4), (-4, 3)])
                local.westernEuropeShape(ink.accent, [(11.4, -3.6), (14.6, -2.2), (11.4, -1.6)])
                local.disc(CGPoint(x: 9.6, y: -2.8), 0.7, ink.deep)
                local.westernEuropeShape(
                    ink.stone,
                    [(-4, 0), (4, -0.6), (3, -8 * beat), (-3, -17 * beat), (-9, -15 * beat), (-8, -7 * beat)])
            }
        }
    }
#endif
