#if os(iOS)
    import SwiftUI

    enum NativeSpainScene {
        static let sierra: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.slope,
                [
                    (26, 132), (48, 116), (66, 104), (84, 98), (98, 86), (112, 90), (126, 78), (142, 84), (160, 74),
                    (178, 82), (198, 72), (220, 80), (220, 132),
                ])
            context.westernEuropeShape(
                ink.pale,
                [
                    (98, 86), (112, 90), (126, 78), (142, 84), (160, 74), (178, 82), (198, 72), (220, 80), (220, 88),
                    (200, 81), (180, 91), (162, 83), (144, 92), (128, 87), (112, 98), (90, 93),
                ])
            for (left, top, width) in [
                (84.0, 112.0, 18.0), (102.0, 106.0, 20.0), (124.0, 110.0, 22.0), (146.0, 102.0, 24.0),
                (172.0, 108.0, 24.0), (196.0, 100.0, 24.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 131 - top)
                context.westernEuropeTower(frame, light: ink.pale, shade: ink.stone)
                context.hip(frame, height: 5, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 2, width: width - 2, height: 9), columns: 3, rows: 1, ink.ridge)
            }
        }

        static let aqueduct: NativeCountryDrawing = { context, ink in
            let stone = ink.westernEuropeSand
            var depth = context
            depth.translateBy(x: 48, y: 0)
            depth.scaleBy(x: 1.028, y: 1)
            depth.translateBy(x: -48, y: 0)
            depth.fill(wall, with: .color(stone.mix(with: ink.ridge, by: 0.5)), style: FillStyle(eoFill: true))
            context.fill(wall, with: .color(stone), style: FillStyle(eoFill: true))
            for (level, width) in [(0.012, 2.2), (0.36, 2.0), (0.405, 1.0)] {
                let start = place(0, level), end = place(1, level)
                context.westernEuropeLine(
                    ink.accent.mix(with: ink.mid, by: 0.5), width, [(start.x, start.y), (end.x, end.y)])
            }
        }

        private static func place(_ part: Double, _ level: Double) -> CGPoint {
            let near = part / (part + 3.4 * (1 - part))
            let top = 98 - 74 * near, base = 121 + 11 * near
            return CGPoint(x: 50 + 176 * near, y: top + (base - top) * level)
        }

        private static var wall: Path {
            var path = Path()
            path.addLines([place(0, 0), place(1, 0), place(1, 1), place(0, 1)])
            path.closeSubpath()
            for bay in 0..<9 {
                for (top, foot, inset) in [(0.09, 0.33, 0.24), (0.45, 1.0, 0.2)] {
                    let from = (Double(bay) + inset) / 9, until = (Double(bay) + 1 - inset) / 9
                    let left = place(from, top), right = place(until, top), radius = (right.x - left.x) / 2
                    path.move(to: place(from, foot))
                    path.addLine(to: CGPoint(x: left.x, y: left.y + radius))
                    path.addCurve(
                        to: CGPoint(x: right.x, y: right.y + radius),
                        control1: CGPoint(x: left.x, y: left.y - radius * 0.33),
                        control2: CGPoint(x: right.x, y: right.y - radius * 0.33))
                    path.addLine(to: place(until, foot))
                    path.closeSubpath()
                }
            }
            return path
        }

        static let plaza: NativeCountryDrawing = { context, ink in
            for (center, height) in [(58.0, 22.0), (66.0, 28.0), (75.0, 20.0)] {
                context.cypress(center, base: 128, height: height, ink)
            }
            context.westernEuropeShape(ink.stone, [(18, 132), (36, 126), (220, 126), (220, 132)])
            context.ground(ink)
        }

        static func storks(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (start, size, lag) in [(CGPoint(x: 42, y: 98), 1.0, 0.0), (CGPoint(x: 8, y: 90), 0.72, 0.9)] {
                var local = context
                local.translateBy(x: start.x + 56 * travel, y: start.y - 56 * travel)
                local.scaleBy(x: size, y: size)
                local.rotate(by: .degrees(-12))
                let beat = 0.55 + 0.45 * cos(travel * 10 * .pi - lag)
                local.westernEuropeLine(ink.roof, 1.1, [(-7, 1), (-19, 3)])
                local.westernEuropeShape(
                    ink.stone, [(-2, -1), (5, -1), (9, -9 * beat), (6, -17 * beat), (0, -15 * beat)])
                local.westernEuropeLine(ink.pale, 2.4, [(7, -0.6), (12, -2.6), (17, -2.4)])
                local.westernEuropeLine(ink.accent, 1.5, [(18, -2.4), (25, -0.8)])
                local.westernEuropeCurve(ink.pale, [(-10, 0.4), (-2, -3), (7, -2.4), (9, 0.4), (2, 3.2), (-6, 2.6)])
                local.westernEuropeShape(ink.deep, [(-13, 0), (-7, -1.6), (-6, 2)])
                local.westernEuropeShape(
                    ink.pale, [(-4, -0.4), (5, -0.8), (3, -9 * beat), (-3, -15 * beat), (-6, -8 * beat)])
                local.westernEuropeShape(
                    ink.deep, [(-6, -1), (-5.6, -8 * beat), (-3, -15 * beat), (-9, -21 * beat), (-13, -12 * beat)])
            }
        }
    }

    enum NativePortugalScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.fill(.hill(38...230, peak: CGPoint(x: 134, y: 44)), with: .color(ink.stone))
            context.fill(.hill(130...330, peak: CGPoint(x: 226, y: 70)), with: .color(ink.slope))
            for (left, top, width) in [
                (64.0, 104.0, 14.0), (78.0, 97.0, 13.0), (91.0, 92.0, 14.0), (105.0, 86.0, 13.0), (188.0, 74.0, 13.0),
                (201.0, 66.0, 14.0), (196.0, 90.0, 13.0), (209.0, 84.0, 13.0),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 116 - top)
                context.westernEuropeTower(
                    frame, light: ink.roof.mix(with: ink.pale, by: 0.7), shade: ink.roof.mix(with: ink.stone, by: 0.6))
                context.hip(frame, height: 4, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 2, width: width - 2, height: 8), columns: 2, rows: 1, ink.ridge)
            }
        }

        static let tower: NativeCountryDrawing = { context, ink in
            context.water(top: 108, from: 22, ink)
            context.westernEuropeTower(CGRect(x: 152, y: 28, width: 22, height: 20), light: ink.pale, shade: ink.stone)
            context.westernEuropeBattlement(CGRect(x: 151, y: 24.6, width: 24, height: 3.6), count: 5, ink.pale)
            context.arches(CGRect(x: 158, y: 33, width: 10, height: 10), count: 2, ink.ridge)
            context.westernEuropeTower(CGRect(x: 145, y: 48, width: 36, height: 62), light: ink.pale, shade: ink.stone)
            context.fill(.box(142, 47, 42, 3), with: .color(ink.stone))
            context.westernEuropeBattlement(CGRect(x: 143, y: 43.4, width: 40, height: 3.8), count: 7, ink.pale)
            context.arches(CGRect(x: 154, y: 53, width: 18, height: 9), count: 3, ink.ridge)
            context.fill(.box(142, 66, 42, 10), with: .color(ink.pale))
            context.arches(CGRect(x: 143, y: 67.4, width: 40, height: 8.6), count: 8, ink.ridge)
            context.fill(.box(141, 75.6, 44, 2.4), with: .color(ink.mid))
            context.westernEuropeShape(ink.stone, [(141, 66), (145, 62.6), (181, 62.6), (185, 66)])
            context.arches(CGRect(x: 155, y: 80, width: 16, height: 9), count: 2, ink.ridge)
            for (left, top) in [(140.0, 40.0), (180.4, 40.0), (149.6, 22.0), (172.0, 22.0)] {
                bartizan(&context, ink, CGPoint(x: left, y: top))
            }
            context.westernEuropeShape(ink.pale, [(96, 114), (99, 92), (186, 92), (188, 114)])
            context.westernEuropeShape(ink.stone, [(150, 92), (186, 92), (188, 114), (152, 114)])
            context.westernEuropeBattlement(CGRect(x: 99, y: 88.4, width: 87, height: 4), count: 14, ink.pale)
            context.fill(.box(98, 95, 88.6, 1.4), with: .color(ink.mid))
            context.arches(CGRect(x: 104, y: 100, width: 78, height: 7), count: 7, ink.ridge)
            for left in [97.0, 126.0, 183.0] { bartizan(&context, ink, CGPoint(x: left, y: 84)) }
        }

        private static func bartizan(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ place: CGPoint) {
            context.westernEuropeTower(
                CGRect(x: place.x, y: place.y, width: 5.6, height: 9), light: ink.pale, shade: ink.slope)
            context.fill(.box(place.x + 2, place.y + 2.4, 1.6, 3.4), with: .color(ink.deep))
            context.dome(place.x + 2.8, base: place.y, width: 6.4, height: 5, ink.slope)
            context.fill(.box(place.x - 0.6, place.y + 8.4, 6.8, 1.4), with: .color(ink.mid))
        }

        static let street: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.slope, [(12, 132), (32, 118), (220, 118), (220, 132)])
            context.fill(.box(30, 117, 190, 2), with: .color(ink.pale))
            for index in 0..<13 {
                context.westernEuropeCurve(
                    index % 2 == 0 ? ink.stone : ink.ridge,
                    [
                        (30 + Double(index) * 15, 125), (37 + Double(index) * 15, 122.6),
                        (45 + Double(index) * 15, 125), (37 + Double(index) * 15, 127),
                    ])
            }
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 38 + 104 * travel, y: 129)
            local.westernEuropeLine(ink.deep, 1, [(16, -24), (4, -33)])
            local.westernEuropeShape(ink.pale, [(1, -21), (4, -24.6), (30, -24.6), (33, -21)])
            local.fill(.box(0, -21.4, 34, 1.8), with: .color(ink.deep))
            local.fill(.box(1, -20, 32, 9), with: .color(ink.pale))
            local.windows(CGRect(x: 1, y: -20.4, width: 32, height: 9.4), columns: 5, rows: 1, ink.deep)
            local.westernEuropeShape(ink.accent, [(0, -11.6), (34, -11.6), (32.4, -3.4), (1.6, -3.4)])
            local.fill(.box(0, -11.6, 34, 1.3), with: .color(ink.pale))
            local.disc(CGPoint(x: 31.6, y: -8), 1.5, ink.pale)
            local.fill(.box(7, -3.6, 20, 1.6), with: .color(ink.deep))
            for wheel in [11.0, 23.0] { local.disc(CGPoint(x: wheel, y: -2.2), 2.2, ink.deep) }
        }
    }

    enum NativeAndorraScene {
        static let pyrenees: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(
                ink.stone,
                [
                    (48, 122), (66, 100), (78, 84), (88, 66), (96, 58), (104, 68), (114, 60), (124, 76), (146, 122),
                ])
            context.westernEuropeShape(
                ink.pale,
                [
                    (78, 84), (88, 66), (96, 58), (104, 68), (114, 60), (120, 70), (112, 72), (104, 80), (96, 70),
                    (88, 82),
                ])
            context.westernEuropeShape(
                ink.slope,
                [
                    (96, 122), (112, 96), (126, 72), (138, 56), (152, 42), (164, 30), (172, 36), (182, 22), (192, 32),
                    (204, 44), (220, 54), (220, 122),
                ])
            context.westernEuropeShape(
                ink.mid,
                [
                    (182, 22), (192, 32), (204, 44), (220, 54), (220, 122), (170, 122), (178, 92), (172, 66), (180, 46),
                ])
            context.westernEuropeShape(
                ink.pale,
                [
                    (138, 56), (152, 42), (164, 30), (172, 36), (182, 22), (192, 32), (204, 44), (212, 49), (202, 54),
                    (194, 46), (186, 56), (178, 44), (168, 54), (160, 46), (150, 60), (142, 58),
                ])
            context.westernEuropeShape(
                ink.leaf.mix(with: ink.deep, by: 0.25),
                [
                    (40, 132), (58, 112), (80, 104), (102, 106), (124, 96), (148, 102), (176, 92), (200, 96), (220, 88),
                    (220, 132),
                ])
        }

        static let church: NativeCountryDrawing = { context, ink in
            context.westernEuropeTower(CGRect(x: 160, y: 92, width: 44, height: 30), light: ink.pale, shade: ink.stone)
            context.westernEuropeShape(ink.ridge, [(155, 93), (164, 77), (202, 77), (209, 93)])
            context.fill(.box(204, 100, 12, 22), with: .color(ink.slope))
            context.westernEuropeShape(ink.ridge, [(202, 101), (206, 93), (214, 95), (219, 101)])
            context.arches(CGRect(x: 170, y: 104, width: 11, height: 18), count: 1, ink.deep)
            for left in [186.0, 194.0] { context.fill(.box(left, 99, 2.4, 6), with: .color(ink.deep)) }
            let bands = [(142.0, 10.0, ink.pale), (152.0, 7.0, ink.stone), (159.0, 5.0, ink.slope)]
            for (left, width, color) in bands { context.fill(.box(left, 42, width, 80), with: .color(color)) }
            for (left, top, width) in [
                (144.0, 58.0, 5.0), (150.0, 74.0, 6.0), (143.0, 90.0, 6.0), (154.0, 106.0, 5.0), (145.0, 112.0, 6.0),
                (163.0, 98.0, 5.0), (188.0, 112.0, 7.0), (163.0, 114.0, 5.0),
            ] {
                context.fill(.box(left, top, width, 1.2), with: .color(ink.mid))
            }
            for top in [45.0, 61.0, 77.0, 93.0] {
                context.arches(CGRect(x: 145.6, y: top, width: 13, height: 10), count: 2, ink.deep)
            }
            for top in [57.0, 73.0, 89.0] { context.fill(.box(141.4, top, 23.2, 1.2), with: .color(ink.mid)) }
            context.westernEuropeShape(ink.ridge, [(138.6, 43), (153, 28), (167.4, 43)])
            context.westernEuropeShape(ink.mid, [(138.6, 43), (153, 28), (151, 43)])
            context.westernEuropeLine(ink.mid, 1.1, [(153, 28), (153, 21)])
            context.westernEuropeLine(ink.mid, 1.1, [(150.8, 23.4), (155.2, 23.4)])
        }

        static let meadow: NativeCountryDrawing = { context, ink in
            var field = Path()
            field.move(to: CGPoint(x: 18, y: 132))
            field.addQuadCurve(to: CGPoint(x: 126, y: 120), control: CGPoint(x: 66, y: 119))
            field.addLine(to: CGPoint(x: 220, y: 119))
            field.addLine(to: CGPoint(x: 220, y: 132))
            context.fill(field, with: .color(ink.westernEuropeMeadow))
            for (center, height) in [(112.0, 25.0), (122.0, 33.0), (132.0, 24.0), (216.0, 34.0)] {
                context.conifer(center, base: 123, height: height, ink)
            }
            for index in 0..<13 {
                context.westernEuropePlate(
                    CGRect(x: 136 + Double(index) * 7, y: 122, width: 6.4, height: 5), cut: 1.0,
                    index % 3 == 1 ? ink.slope : ink.stone)
            }
            for (left, base) in [(54.0, 127.0), (66.0, 124.6), (79.0, 126.6), (91.0, 124.0), (104.0, 127.0)] {
                context.fill(.box(left - 0.4, base, 0.9, 4), with: .color(ink.leaf))
                for angle in stride(from: 0.0, to: 6.2, by: 1.257) {
                    context.disc(CGPoint(x: left + cos(angle) * 1.7, y: base + sin(angle) * 1.7), 1.2, ink.pale)
                }
                context.disc(CGPoint(x: left, y: base), 1, ink.accent)
            }
            context.ground(ink)
        }

        static func vulture(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 40 + 66 * travel, y: 96 - 58 * travel - sin(travel * .pi) * 6)
            local.rotate(by: .degrees(-10))
            let lift = 2 * sin(travel * 12)
            local.westernEuropeShape(ink.ridge, [(-6, 0), (-15, -2.4), (-20, 1), (-15, 4), (-6, 3)])
            local.westernEuropeCurve(
                ink.ridge, [(-1, 0), (6, -8), (15, -15 - lift), (30, -20 - lift), (23, -10 - lift), (14, -3), (7, 1.4)])
            local.westernEuropeCurve(ink.accent, [(-8, 1), (0, -2.4), (8, -2), (11, 0), (7, 3), (-2, 4)])
            local.westernEuropeCurve(
                ink.deep,
                [
                    (-1, -1), (-5, -10), (-13, -17 - lift), (-28, -23 - lift), (-20, -10 - lift), (-11, -1), (0, 3),
                    (7, 1),
                ])
            local.westernEuropeCurve(ink.pale, [(8, -2.4), (12, -3.4), (15, -1.6), (14, 0.8), (10, 1.4)])
            local.westernEuropeShape(ink.deep, [(14, -2), (18, -0.4), (16.6, 2), (14, 0.6)])
        }
    }
#endif
