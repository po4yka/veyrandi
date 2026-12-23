#if os(iOS)
    import SwiftUI

    enum NativeMalawiScene {
        static let sunrise: NativeCountryDrawing = { context, ink in
            context.disc(CGPoint(x: 86, y: 78), 17, ink.haze)
            context.fill(
                .polygon([
                    (46, 116), (62, 100), (74, 94), (88, 84), (98, 88), (112, 74), (126, 80), (142, 66), (156, 62),
                    (172, 70), (192, 64), (206, 62), (220, 66), (220, 116),
                ]), with: .color(ink.slope))
            context.fill(
                .polygon([
                    (206, 62), (220, 66), (220, 116), (150, 116), (164, 92), (158, 74), (156, 62), (172, 70),
                ]), with: .color(ink.mid))
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            let stone = ink.easternAfricaClay, dark = ink.roof
            context.fill(
                .easternAfricaCurve([
                    (92, 116), (104, 106), (124, 102), (180, 101), (230, 98), (230, 122), (96, 122),
                ]), with: .color(ink.easternAfricaBush))
            tower(context, ink, left: 136, top: 42)
            context.fill(.box(130, 76, 90, 29), with: .color(stone))
            context.fill(.polygon([(128, 77), (136, 57), (220, 57), (220, 77)]), with: .color(ink.ridge))
            context.fill(.box(128, 75.6, 92, 1.8), with: .color(ink.pale))
            context.arches(CGRect(x: 134, y: 82, width: 46, height: 17), count: 5, ink.deep)
            for buttress in 0..<6 {
                context.fill(.box(133 + Double(buttress) * 9.2, 80, 2, 25), with: .color(dark))
            }
            context.fill(.box(184, 74, 26, 31), with: .color(stone))
            context.fill(.polygon([(182, 75), (197, 52), (212, 75)]), with: .color(stone))
            context.fill(
                .polygon([(181, 76), (197, 51), (213, 76), (209, 76), (197, 57), (185, 76)]), with: .color(ink.ridge))
            context.disc(CGPoint(x: 197, y: 72), 4, ink.deep)
            context.disc(CGPoint(x: 197, y: 72), 1.6, ink.pale)
            context.arches(CGRect(x: 186, y: 81, width: 22, height: 18), count: 3, ink.deep)
            tower(context, ink, left: 116, top: 40)
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, left: Double, top: Double) {
            context.easternAfricaShade(
                .box(left, top, 19, 105 - top), ink.easternAfricaClay, from: left + 12, ink.roof)
            context.fill(.box(left - 1.4, top, 21.8, 2), with: .color(ink.pale))
            context.fill(.box(left - 1, top + 22, 21, 1.6), with: .color(ink.pale))
            context.fill(
                .polygon([(left - 1.4, top), (left + 9.5, top - 9), (left + 20.4, top)]), with: .color(ink.ridge))
            context.arches(CGRect(x: left + 2, y: top + 5, width: 15, height: 14), count: 2, ink.deep)
            context.arches(CGRect(x: left + 5, y: top + 30, width: 9, height: 13), count: 1, ink.deep)
        }

        static let lake: NativeCountryDrawing = { context, ink in
            context.water(top: 110, from: 30, ink)
            for (left, top, width) in [
                (98.0, 104.0, 15.0), (110.0, 107.0, 12.0), (196.0, 105.0, 16.0), (207.0, 102.0, 20.0),
            ] {
                context.easternAfricaShade(
                    .easternAfricaCurve([
                        (left, 114), (left + width * 0.1, top + 3), (left + width * 0.45, top),
                        (left + width * 0.9, top + 3), (left + width, 114),
                    ]), ink.pale, from: left + width * 0.55, ink.stone)
            }
            context.ground(ink)
        }

        static func steamer(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let ship = context.easternAfricaPlaced(44 + 92 * travel, 127.6, scale: 0.8)
            ship.easternAfricaLine([(10, -8), (10, -27)], 1, ink.deep)
            ship.easternAfricaLine([(52, -8), (52, -29)], 1, ink.deep)
            ship.easternAfricaShade(
                .polygon([(26, -19), (27, -30), (34, -30), (35, -19)]), ink.roof, from: 31, ink.roof)
            ship.fill(.box(26.6, -30, 7.8, 3), with: .color(ink.deep))
            ship.fill(.box(14, -20, 32, 5.4), with: .color(ink.pale))
            ship.fill(.box(37, -24.6, 9, 5), with: .color(ink.pale))
            ship.fill(.box(38, -23.6, 8, 2), with: .color(ink.deep))
            ship.fill(.box(6, -14.4, 47, 6), with: .color(ink.pale))
            ship.windows(CGRect(x: 15, y: -19.4, width: 21, height: 4), columns: 5, rows: 1, ink.deep)
            ship.windows(CGRect(x: 8, y: -13.4, width: 43, height: 4.4), columns: 9, rows: 1, ink.deep)
            ship.fill(.box(12.6, -20.8, 35, 1.2), with: .color(ink.deep))
            ship.fill(.box(4.6, -15.2, 50, 1.2), with: .color(ink.deep))
            ship.fill(.polygon([(0, -9), (56, -9), (66, -12), (60, 0), (4, 0)]), with: .color(ink.accent))
            ship.fill(.polygon([(1.6, -4.4), (62, -4.4), (61, -2.6), (2.6, -2.6)]), with: .color(ink.pale))
        }
    }

    enum NativeMozambiqueScene {
        static let garden: NativeCountryDrawing = { context, ink in
            context.cloud(92, 40, width: 32, ink)
            for (center, height) in [(110.0, 58.0), (190.0, 62.0), (208.0, 54.0)] {
                context.tree(center, base: 128, height: height, ink)
            }
            context.palm(90, base: 128, height: 62, lean: -3, ink)
        }

        static let station: NativeCountryDrawing = { context, ink in
            let trim = ink.leaf.mix(with: ink.pale, by: 0.35)
            context.fill(.box(86, 84, 134, 45), with: .color(ink.pale))
            context.fill(.box(84, 82, 136, 2.6), with: .color(trim))
            context.fill(.box(84, 104, 136, 2), with: .color(trim))
            context.windows(CGRect(x: 88, y: 87, width: 44, height: 17), columns: 5, rows: 1, ink.ridge)
            context.windows(CGRect(x: 176, y: 87, width: 44, height: 17), columns: 5, rows: 1, ink.ridge)
            context.arches(CGRect(x: 88, y: 109, width: 44, height: 20), count: 5, ink.ridge)
            context.arches(CGRect(x: 176, y: 109, width: 44, height: 20), count: 5, ink.ridge)
            for index in 0..<11 { context.fill(.box(88 + Double(index) * 4, 78.6, 1.4, 3.6), with: .color(ink.stone)) }
            for index in 0..<11 { context.fill(.box(178 + Double(index) * 4, 78.6, 1.4, 3.6), with: .color(ink.stone)) }
            for left in [86.0, 176.0] { context.fill(.box(left, 77.4, 46, 1.4), with: .color(ink.stone)) }
            hall(context, ink, trim)
        }

        private static func hall(_ context: GraphicsContext, _ ink: NativeCountryInk, _ trim: Color) {
            context.easternAfricaShade(
                .easternAfricaDome(154, base: 64, width: 40, height: 32), trim, from: 160, ink.leaf)
            for rib in [-0.62, -0.2, 0.2, 0.62] {
                context.easternAfricaLine([(154 + rib * 30, 63), (154 + rib * 20, 40)], 0.9, ink.pale)
            }
            context.wall(CGRect(x: 149, y: 25, width: 10, height: 9), ink)
            context.arches(CGRect(x: 150, y: 26.6, width: 8, height: 7), count: 2, ink.ridge)
            context.dome(154, base: 25, width: 11, height: 7, ink.leaf)
            context.fill(.box(153.5, 13, 1, 6), with: .color(ink.accent))
            context.easternAfricaShade(.box(130, 64, 48, 65), ink.pale, from: 162, ink.stone)
            for left in [130.0, 171.0] { context.fill(.box(left, 58, 7, 71), with: .color(ink.pale)) }
            for left in [129.0, 170.0] { context.fill(.box(left, 56, 9, 2.6), with: .color(trim)) }
            context.fill(.box(129, 63, 50, 2.4), with: .color(trim))
            context.arches(CGRect(x: 136, y: 69, width: 36, height: 28), count: 1, ink.ridge)
            for left in [148.0, 154.0, 160.0] { context.fill(.box(left - 0.5, 69, 1, 28), with: .color(ink.pale)) }
            context.fill(.box(143, 82, 22, 1), with: .color(ink.pale))
            context.fill(.box(128, 99, 52, 2.4), with: .color(trim))
            context.arches(CGRect(x: 138, y: 105, width: 32, height: 24), count: 3, ink.deep)
        }

        static let square: NativeCountryDrawing = { context, ink in
            for center in [98.0, 122.0, 188.0, 212.0] { context.disc(CGPoint(x: center, y: 126), 5, ink.leaf) }
            context.palm(68, base: 130, height: 36, lean: 3, ink)
            context.ground(ink)
        }

        static func txopela(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let cab = context.easternAfricaPlaced(46 + 112 * travel, 129, scale: 1.1)
            cab.fill(
                .easternAfricaCurve([
                    (0, -4), (0, -13), (1.6, -18.4), (8, -19.6), (16, -19.4), (20, -17), (23.6, -11), (27, -8),
                    (27.6, -4.4), (20, -3), (8, -3),
                ]), with: .color(ink.accent))
            cab.fill(.polygon([(3, -16), (9.4, -16), (9.4, -9), (3, -9)]), with: .color(ink.deep))
            cab.fill(
                .polygon([(11, -16), (17, -16), (21, -10), (18, -9), (17, -4.6), (11, -4.6)]), with: .color(ink.pale))
            cab.fill(.box(0.4, -8, 10, 1.6), with: .color(ink.roof))
            cab.fill(.box(0.6, -19.6, 17, 1.8), with: .color(ink.roof))
            for wheel in [5.6, 24.4] {
                cab.disc(CGPoint(x: wheel, y: -2.6), 2.8, ink.deep)
                cab.disc(CGPoint(x: wheel, y: -2.6), 1.1, ink.pale)
            }
        }
    }
#endif
