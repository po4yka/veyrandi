#if os(iOS)
    import SwiftUI

    enum NativeGrenadaScene {
        static let hill = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(116, 116), (134, 90), (152, 70), (172, 58), (194, 46), (220, 38)])
            let slope = Path.caribbeanLand([
                (72, 122), (90, 106), (108, 92), (128, 80), (150, 72), (176, 66), (220, 60),
            ])
            pen.fill(ink.leaf, slope)
            pen.within(slope).shape(ink.caribbeanShade, [(96, 132), (120, 104), (160, 92), (220, 86), (220, 132)])
            pen.grove([(88, 114, 22), (104, 104, 24), (120, 94, 22), (138, 84, 22), (214, 72, 26), (98, 118, 24)])
            church(pen, ink)
        }

        static let town = NativeCaribbeanPen.layer { pen, ink in
            cottage(pen, ink, CGRect(x: 126, y: 86, width: 17, height: 14), ink.pale, gabled: true)
            cottage(pen, ink, CGRect(x: 192, y: 82, width: 20, height: 16), ink.caribbeanSand, gabled: false)
            pen.grove([(152, 98, 20), (184, 96, 18), (118, 102, 18)])
            cottage(pen, ink, CGRect(x: 145, y: 88, width: 22, height: 14), ink.caribbeanMint, gabled: false)
            cottage(pen, ink, CGRect(x: 172, y: 90, width: 16, height: 14), ink.caribbeanRose, gabled: true)
            cottage(pen, ink, CGRect(x: 208, y: 90, width: 16, height: 14), ink.pale, gabled: true)
            let brick = ink.roof.mix(with: ink.pale, by: 0.2), gold = ink.accent.mix(with: ink.pale, by: 0.4)
            warehouse(pen, ink, CGRect(x: 90, y: 102, width: 19, height: 17), gold, bays: 3)
            warehouse(pen, ink, CGRect(x: 110, y: 97, width: 25, height: 22), ink.pale, bays: 4)
            warehouse(pen, ink, CGRect(x: 136, y: 100, width: 21, height: 19), brick, bays: 3)
            warehouse(pen, ink, CGRect(x: 158, y: 95, width: 24, height: 24), ink.caribbeanSand, bays: 4)
            warehouse(pen, ink, CGRect(x: 183, y: 101, width: 18, height: 18), ink.caribbeanLagoon, bays: 3)
            warehouse(pen, ink, CGRect(x: 202, y: 97, width: 24, height: 22), brick, bays: 4)
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.slope, top: 121.6, from: 20)
            pen.shape(ink.pale, [(80, 118.4), (220, 118.4), (220, 120), (78, 120)])
            pen.shape(ink.stone, [(78, 120), (220, 120), (220, 123.6), (82, 123.6)])
            for joint in stride(from: 90.0, to: 220, by: 10) { pen.box(ink.mid, joint, 120, 0.8, 3.6) }
            for left in [150.0, 188.0] { rowboat(pen.moved(left, 126), ink) }
            pen.swell(ink.stone, [(44, 125, 30), (100, 127.6, 34)])
            pen.ripples([(36, 127, 12), (112, 125.4, 14), (172, 128, 12)])
            pen.context.ground(ink)
        }

        private static func church(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.caribbeanSand, 184, 58, 34, 28)
            pen.shape(ink.roof, [(182, 59), (190, 46), (214, 46), (221, 59)])
            for rib in stride(from: 191.0, to: 214, by: 3) {
                pen.wire(ink.caribbeanCoral, 0.8, [(rib, 47), (rib - 2, 58)])
            }
            for left in [188.0, 197.0, 206.0] {
                pen.arch(ink.pale, left - 0.9, 63.2, 5.8, 13)
                pen.arch(ink.deep, left, 64.2, 4, 11.4)
            }
            pen.box(ink.pale, 167, 34, 18, 52)
            pen.box(ink.stone, 179, 34, 6, 52)
            for (top, height) in [(36.0, 14.0), (53.0, 13.0), (69.0, 15.0)] {
                pen.box(ink.caribbeanRose, 167, top, 2.4, height)
                pen.box(ink.caribbeanCoral, 182.6, top, 2.4, height)
            }
            for level in [51.0, 67.0] { pen.box(ink.pale, 165.8, level, 20.4, 1.8) }
            pen.oval(ink.ridge, 176, 43.4, 9, 9)
            pen.oval(ink.pale, 176, 43.4, 7, 7)
            pen.wire(ink.deep, 0.9, [(176, 40.6), (176, 43.4), (178.2, 44.8)])
            for left in [171.6, 177.0] {
                pen.arch(ink.deep, left, 55.4, 3.6, 9.4)
                for slat in [59.0, 61.6] { pen.box(ink.pale, left, slat, 3.6, 0.8) }
            }
            pen.arch(ink.deep, 173.6, 72, 4.8, 8)
            pen.box(ink.pale, 165.4, 32.4, 21.2, 2)
            for left in [165.8, 170.6, 175.4, 180.2, 183.6] {
                pen.box(left > 178 ? ink.stone : ink.pale, left, 28.8, 2.6, 4)
            }
            for left in [165.4, 183.2] {
                pen.shape(
                    ink.pale, [(left, 32.4), (left, 26), (left + 1.7, 22.4), (left + 3.4, 26), (left + 3.4, 32.4)])
            }
        }

        private static func cottage(
            _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ frame: CGRect, _ color: Color, gabled: Bool
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width
            pen.box(color, left, top, width, frame.height)
            if gabled {
                pen.shape(color, [(left, top), (left + width / 2, top - 8), (left + width, top)])
                pen.wire(
                    ink.roof, 2, [(left - 1.6, top + 1), (left + width / 2, top - 8.4), (left + width + 1.6, top + 1)])
                pen.oval(ink.deep, left + width / 2, top - 2, 2.8, 2.8)
            } else {
                pen.shape(
                    ink.roof,
                    [(left - 2, top), (left + 4, top - 7), (left + width - 4, top - 7), (left + width + 2, top)])
                pen.box(ink.caribbeanCoral, left - 2, top - 0.6, width + 4, 1.2)
            }
            let count = Int(width / 6)
            for bay in 0..<count {
                let across = left + width * (Double(bay) + 0.5) / Double(count)
                pen.box(ink.pale, across - 2, top + 3, 4, 6)
                pen.box(ink.deep, across - 1.2, top + 3.8, 2.4, 4.4)
            }
        }

        private static func warehouse(
            _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ frame: CGRect, _ color: Color, bays: Int
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width, step = (width - 2) / Double(bays)
            pen.box(color, left, top, width, frame.height)
            pen.shape(
                ink.roof,
                [
                    (left - 1.4, top + 0.6), (left + 3, top - 7), (left + width - 3, top - 7),
                    (left + width + 1.4, top + 0.6),
                ])
            for row in [-4.6, -2.2] {
                for tile in stride(from: left + 3, to: left + width - 3, by: 2.8) {
                    pen.oval(ink.caribbeanCoral, tile, top + row, 2, 1.4)
                }
            }
            pen.box(ink.pale, left - 1.4, top, width + 2.8, 1.2)
            pen.box(ink.stone, left, frame.maxY - 9.4, width, 0.9)
            for bay in 0..<bays {
                let across = left + 1 + (Double(bay) + 0.5) * step
                pen.box(ink.pale, across - 2, top + 2.6, 4, frame.height - 13)
                pen.box(ink.deep, across - 1.2, top + 3.4, 2.4, frame.height - 14.6)
                pen.arch(ink.pale, across - 2.2, frame.maxY - 7.8, 4.4, 7.8)
                pen.arch(ink.ridge, across - 1.4, frame.maxY - 7, 2.8, 7)
            }
        }

        private static func rowboat(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.pale, [(-10, -4), (11, -4.6), (8, 1), (-7.6, 1)])
            pen.shape(ink.roof, [(-9.4, -2.6), (10.2, -3), (9.4, -1.6), (-8.8, -1.2)])
            pen.surf(-9, 10, 1.4, height: 0.9)
        }

        static func schooner(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink).moved(48 + 42 * travel, 126)
            sea.surf(-36 - 8 * travel, -20, 1.6, height: 1.4)
            let pen = sea.moved(0, 0, scale: 0.94, turn: -1 + 1.5 * sin(travel * 3 * .pi))
            let main = Path.polygon([(-3.6, -44), (-17, -52), (-26, -11), (-3.6, -10)])
            let fore = Path.polygon([(14, -41), (1.4, -48), (-1, -11), (14, -10)])
            for (sail, color, band) in [(main, ink.pale, ink.haze), (fore, ink.haze, ink.stone)] {
                pen.fill(color, sail)
                for level in [-20.0, -29.0, -38.0] {
                    pen.within(sail).wire(band, 0.8, [(-28, level + 1.6), (16, level - 1.6)])
                }
            }
            pen.shape(ink.pale, [(-4, -46), (-3.6, -57), (-15.6, -52.6)])
            pen.shape(ink.stone, [(17.6, -41), (27, -12), (17, -11)])
            pen.shape(ink.pale, [(18.6, -46), (36, -11.4), (28, -12.6)])
            for (across, top) in [(-2.6, -60.0), (15.2, -55.0)] {
                pen.box(ink.ridge, across - 0.8, top, 1.6, 52 + top + 60 - 8)
            }
            pen.wire(ink.ridge, 1.1, [(-2.8, -43.6), (-17.6, -52.6)])
            pen.wire(ink.ridge, 1.1, [(15, -40.6), (0.8, -48.6)])
            pen.wire(ink.ridge, 1.3, [(-2.6, -9.6), (-28, -10.6)])
            pen.wire(ink.ridge, 1.3, [(15, -9.4), (24, -7.4), (38, -11.6)])
            pen.wire(ink.ridge, 0.7, [(15.4, -54), (37, -11.4)])
            pen.box(ink.caribbeanSand, -16, -9, 9, 3)
            pen.box(ink.deep, -14.4, -8.2, 5.6, 1.3)
            pen.shape(ink.accent, [(-29, -7.4), (0, -5), (30, -8.4), (21, 2), (-21, 2)])
            pen.shape(ink.pale, [(-28.6, -6.6), (0, -4.2), (28.6, -7.4), (27.4, -5.4), (0, -2.4), (-27, -4.8)])
            pen.shape(ink.caribbeanCoral, [(-24, -1), (23.4, -1), (21, 2), (-21, 2)])
            sea.surf(-22, 23, 2.8, height: 1.5)
        }
    }
#endif
