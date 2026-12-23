#if os(iOS)
    import SwiftUI

    enum NativeMalawiScene {
        static let sunrise: NativeCountryDrawing = { context, ink in
            context.disc(CGPoint(x: 78, y: 64), 12, ink.haze)
            context.fill(
                .polygon([
                    (34, 124), (48, 112), (62, 104), (74, 95), (84, 91), (94, 95), (106, 84), (122, 78), (140, 66),
                    (160, 62), (184, 68), (204, 60), (220, 62), (220, 124),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([
                    (84, 91), (94, 95), (106, 84), (122, 78), (126, 92), (114, 104), (104, 124), (78, 124), (88, 106),
                ]),
                with: .color(ink.mid))
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            context.fill(
                .easternAfricaCurve([
                    (70, 134), (86, 118), (104, 108), (130, 104), (180, 104), (232, 100), (236, 134), (150, 140),
                ]), with: .color(ink.easternAfricaBush))
            nave(context, ink)
            for left in [116.0, 166.0] { tower(context, ink, left) }
            baptistery(context, ink)
            context.fill(.box(112, 107.4, 82, 2.4), with: .color(ink.stone))
            context.fill(.box(108, 109.4, 112, 2.6), with: .color(ink.slope))
        }

        private static func nave(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(.box(188, 78, 32, 31), with: .color(ink.roof))
            context.fill(.polygon([(186, 79), (186, 58), (220, 58), (220, 79)]), with: .color(ink.ridge))
            context.fill(.box(186, 77.6, 34, 1.8), with: .color(ink.stone))
            for left in [196.0, 209.0] {
                context.fill(.easternAfricaLancet(left, 84, 5.4, 17), with: .color(ink.deep))
                context.fill(.box(left - 1, 101, 7.4, 1.2), with: .color(ink.easternAfricaClay))
            }
            for left in [191.0, 204.0, 217.0] {
                context.fill(.box(left, 82, 2.6, 27), with: .color(ink.easternAfricaClay))
            }
            context.fill(
                .polygon([(138, 84), (138, 62), (154, 40), (170, 62), (170, 84)]), with: .color(ink.easternAfricaClay))
            context.fill(
                .polygon([(136, 65), (154, 38), (172, 65), (168.6, 65), (154, 43.4), (139.4, 65)]),
                with: .color(ink.ridge))
            context.disc(CGPoint(x: 154, y: 52), 3.6, ink.deep)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double) {
            let light = ink.easternAfricaClay, dark = ink.roof, split = left + 17
            context.easternAfricaShade(.box(left, 36, 24, 72), light, from: split, dark)
            context.easternAfricaShade(.box(left - 1.4, 98, 26.8, 10), light, from: split, dark)
            for (corner, top) in [(left + 0.4, 26.0), (left + 9.4, 30.0), (left + 18.4, 26.0)] {
                context.easternAfricaShade(
                    .polygon([
                        (corner - 0.8, 36), (corner - 0.8, top + 5), (corner + 2.4, top), (corner + 5.6, top + 5),
                        (corner + 5.6, 36),
                    ]), light, from: corner + 2.4,
                    dark)
            }
            for corner in [left - 1, left + 20.4] {
                context.fill(.box(corner, 39, 4.4, 60), with: .color(corner < left ? ink.easternAfricaStraw : light))
            }
            for level in [35.0, 54.0, 77.0] {
                context.fill(.box(left - 1.6, level, 27.2, 1.9), with: .color(ink.stone))
            }
            for (top, height) in [(39.6, 12.0), (58.6, 16.0)] {
                for shift in [5.8, 12.6] {
                    context.fill(.easternAfricaLancet(left + shift, top, 5, height), with: .color(ink.deep))
                }
            }
            context.fill(.easternAfricaLancet(left + 4.8, 80.6, 14.4, 27.4), with: .color(ink.stone))
            context.fill(.easternAfricaLancet(left + 6.8, 83.6, 10.4, 24.4), with: .color(ink.deep))
            context.fill(.box(left + 11.6, 90, 0.9, 18), with: .color(ink.roof))
        }

        private static func baptistery(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (points, color) in [
                ([(140.0, 80.0), (147.0, 80.0), (147.0, 110.0), (140.0, 108.0)], ink.easternAfricaStraw),
                ([(147.0, 80.0), (161.0, 80.0), (161.0, 110.0), (147.0, 110.0)], ink.easternAfricaClay),
                ([(161.0, 80.0), (168.0, 80.0), (168.0, 108.0), (161.0, 110.0)], ink.roof),
            ] {
                context.fill(.polygon(points), with: .color(color))
            }
            for (left, width) in [(142.2, 2.6), (150.0, 3.2), (155.2, 3.2), (163.4, 2.6)] {
                context.fill(.easternAfricaLancet(left, 86, width, 13), with: .color(ink.deep))
            }
            context.fill(.polygon([(138, 81), (147, 82.4), (154, 61)]), with: .color(ink.stone))
            context.fill(.polygon([(147, 82.4), (161, 82.4), (154, 61)]), with: .color(ink.slope))
            context.fill(.polygon([(161, 82.4), (170, 81), (154, 61)]), with: .color(ink.mid))
            context.disc(CGPoint(x: 154, y: 60.4), 1.4, ink.ridge)
            context.fill(
                .polygon([
                    (140, 102), (147, 103.6), (161, 103.6), (168, 102), (168, 104), (161, 105.6), (147, 105.6),
                    (140, 104),
                ]), with: .color(ink.stone))
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.fill(.box(103, 92, 2.4, 20), with: .color(ink.deep))
            context.easternAfricaLine([(104, 102), (97, 94)], 1.6, ink.deep)
            context.easternAfricaCrown([(94, 92, 7), (112, 91, 6.6), (103, 84, 9.4)], ink)
            context.palm(207, base: 112, height: 34, lean: 3, ink)
            context.water(top: 113, from: 28, ink)
            for (left, top, width) in [
                (196.0, 108.0, 18.0), (182.0, 111.0, 14.0), (208.0, 112.0, 16.0),
            ] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, 118), (left + width * 0.12, top + 2), (left + width * 0.5, top),
                        (left + width * 0.9, top + 3), (left + width, 118), (left + width * 0.5, 120),
                    ]), ink.stone, from: left + width * 0.55, ink.slope)
            }
            context.ground(ink)
        }

        static func steamer(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let ship = context.easternAfricaPlaced(26 + 36 * travel, 128 + 0.5 * sin(travel * 18), scale: 0.9)
            for (left, top, radius) in [(10.0, -33.6, 2.2), (5.0, -35.6, 3.0), (-1.6, -37.0, 3.6)] {
                ship.disc(CGPoint(x: left, y: top + sin(travel * 14 + left)), radius * (0.6 + 0.4 * travel), ink.stone)
            }
            ship.easternAfricaLine([(8, -18), (8, -30)], 0.9, ink.deep)
            ship.easternAfricaLine([(41, -10), (41, -31)], 1, ink.deep)
            ship.easternAfricaLine([(41, -13), (48, -25)], 0.8, ink.deep)
            ship.easternAfricaLine([(41, -13), (35, -24)], 0.8, ink.deep)
            ship.fill(.polygon([(16, -20), (21.6, -20), (21, -31), (16.6, -31)]), with: .color(ink.deep))
            ship.fill(.polygon([(16.4, -25), (21.4, -25), (21.2, -28), (16.6, -28)]), with: .color(ink.accent))
            ship.fill(.box(5, -20.4, 26, 5.4), with: .color(ink.pale))
            ship.fill(.box(27, -25.4, 6.6, 5.4), with: .color(ink.pale))
            ship.fill(.box(26, -26.6, 9, 1.4), with: .color(ink.slope))
            ship.fill(.box(3, -21.4, 31, 1.3), with: .color(ink.slope))
            ship.fill(.box(2.4, -15.4, 34, 6), with: .color(ink.pale))
            ship.fill(.box(1.4, -16, 36, 1.2), with: .color(ink.slope))
            var ports = Path.box(29, -23.8, 3.6, 2.2)
            for index in 0..<8 { ports.addRect(CGRect(x: 4.4 + Double(index) * 3.9, y: -13.4, width: 2, height: 2.4)) }
            for index in 0..<6 { ports.addRect(CGRect(x: 6.8 + Double(index) * 3.9, y: -18.8, width: 2, height: 2.4)) }
            ship.fill(ports, with: .color(ink.deep))
            ship.fill(
                .polygon([(-1, -10), (42, -10), (52.6, -14), (50.8, -7), (1, -5.6)]), with: .color(ink.pale))
            ship.fill(.polygon([(-0.4, -6.6), (51, -8.6), (48, 0), (3, 0)]), with: .color(ink.roof))
            ship.fill(.polygon([(1.6, -2), (48.8, -2), (48, 0), (3, 0)]), with: .color(ink.deep))
            ship.fill(.polygon([(44, 0), (51, -2.4), (55, 0.2), (44, 1)]), with: .color(ink.haze))
            ship.fill(.box(-12, -0.2, 12, 1), with: .color(ink.haze))
        }
    }
#endif
