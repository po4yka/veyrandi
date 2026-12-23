#if os(iOS)
    import SwiftUI

    enum NativeMontserratScene {
        static let volcano = NativeCaribbeanPen.layer { pen, ink in
            let cone = Path.polygon([
                (46, 132), (72, 118), (98, 102), (118, 84), (132, 66), (140, 62), (146, 50), (153, 52), (157, 42),
                (164, 38), (169, 44), (175, 41), (180, 52), (188, 56), (198, 74), (208, 84), (220, 92), (220, 132),
            ])
            pen.fill(ink.mid, cone)
            let inner = pen.within(cone)
            inner.shape(
                ink.ridge, [(164, 36), (166, 56), (176, 70), (172, 90), (186, 106), (184, 132), (220, 132), (220, 36)])
            inner.shape(
                ink.stone,
                [
                    (150, 58), (160, 54), (162, 72), (152, 90), (146, 106), (126, 122), (84, 132), (60, 132), (92, 112),
                    (120, 100), (136, 84),
                ])
            inner.shape(
                ink.pale, [(152, 58), (157, 57), (154, 74), (142, 92), (120, 108), (88, 124), (112, 104), (136, 86)])
            inner.shape(ink.stone, [(172, 60), (178, 62), (188, 82), (204, 100), (214, 116), (194, 102), (180, 84)])
            inner.shape(ink.roof, [(155, 50), (159, 44), (165, 41), (168, 47), (163, 52), (160, 60), (156, 56)])
        }

        static let valley = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanShade, [(92, 132), (118, 118), (146, 110), (176, 106), (204, 100), (220, 102)])
            for (across, level, size) in [
                (112.0, 122.0, 18.0), (128.0, 115.0, 20.0), (148.0, 111.0, 22.0), (182.0, 106.0, 20.0),
                (212.0, 100.0, 24.0),
            ] { pen.oval(ink.leaf, across, level, size, size * 0.74) }
        }

        static let cottages = NativeCaribbeanPen.layer { pen, ink in
            for (left, top, width, wall) in [(118.0, 112.0, 28.0, ink.caribbeanSand), (152.0, 106.0, 32.0, ink.pale)] {
                pen.box(ink.stone, left, 124, width, 6)
                pen.box(wall, left, top, width, 125 - top)
                pen.context.hip(CGRect(x: left, y: top, width: width, height: 10), height: 10, ink.roof)
                for part in [0.12, 0.7] {
                    pen.box(ink.leaf, left + width * part - 1.2, top + 3.4, 7.4, 7)
                    pen.box(ink.deep, left + width * part, top + 3.4, 5, 7)
                }
                pen.box(ink.deep, left + width / 2 - 2.4, top + 3.6, 4.8, 126 - top - 3.6)
            }
            heliconia(pen.moved(204, 130), 46)
            heliconia(pen.moved(96, 130, scale: 0.74).mirrored(), 40)
            pen.context.ground(ink)
        }

        private static func heliconia(_ pen: NativeCaribbeanPen, _ height: Double) {
            let ink = pen.ink
            for (side, rise) in [(-14.0, 0.74), (13.0, 0.66), (-8.0, 1.0)] {
                pen.blob(
                    ink.leaf,
                    [
                        (0, 0), (side * 0.9, -height * rise * 0.5), (side, -height * rise),
                        (side * 0.3, -height * rise * 0.6),
                    ])
            }
            pen.line(ink.caribbeanLeaf, 1.6, [(1, 0), (2, -height * 0.5), (3, -height)])
            for step in 0..<5 {
                let level = -height * (0.48 + 0.12 * Double(step)), side = step % 2 == 0 ? 1.0 : -1.0
                let reach = 11 - Double(step) * 1.5
                pen.shape(ink.roof, [(2.6, level + 3), (2.6 + side * reach, level - 6), (2.8, level - 3.6)])
                pen.shape(
                    ink.accent,
                    [(2.6 + side * reach * 0.6, level - 3.4), (2.6 + side * reach, level - 6), (2.8, level - 3.6)])
            }
        }

        static func steam(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
            for (order, lift, size) in [
                (0.0, 0.0, 12.0), (1.0, 4.0, 17.0), (2.0, 5.0, 22.0), (3.0, 10.0, 25.0), (4.0, 11.0, 22.0),
                (5.0, 15.0, 16.0),
            ] {
                let spread = 0.45 + 0.55 * travel, grown = size * (0.7 + 0.3 * travel)
                let across = 158 - order * 13 * spread,
                    level = 35 - lift * spread + 1.4 * sin((1 - travel) * 10 + order)
                pen.oval(ink.haze, across, level, grown * 1.25, grown)
                pen.oval(ink.stone, across + grown * 0.14, level + grown * 0.26, grown * 0.94, grown * 0.4)
            }
        }
    }

    enum NativeGrenadaScene {
        static let hill = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.slope, [(70, 132), (92, 104), (116, 80), (142, 62), (170, 56), (220, 40)])
            pen.land(
                ink.leaf, [(44, 132), (70, 114), (96, 100), (120, 84), (148, 70), (178, 60), (204, 58), (220, 62)])
            for (across, level, size) in [
                (92.0, 104.0, 18.0), (134.0, 78.0, 18.0), (152.0, 71.0, 16.0), (210.0, 62.0, 22.0), (118.0, 90.0, 16.0),
            ] { pen.oval(ink.caribbeanShade, across, level, size, size * 0.78) }
        }

        static let town = NativeCaribbeanPen.layer { pen, ink in
            church(pen)
            let walls = [ink.pale, ink.caribbeanSand, ink.caribbeanRose, ink.caribbeanMint]
            for (index, place) in [
                (146.0, 80.0, 18.0), (196.0, 78.0, 20.0), (166.0, 84.0, 20.0), (122.0, 92.0, 18.0),
                (142.0, 93.0, 20.0), (186.0, 92.0, 20.0), (207.0, 90.0, 18.0), (98.0, 100.0, 18.0),
            ].enumerated() {
                let (left, top, width) = place
                pen.box(walls[index % 4], left, top, width, 18)
                pen.context.hip(CGRect(x: left, y: top, width: width, height: 10), height: 6.4, ink.roof)
                pen.context.windows(
                    CGRect(x: left + 1, y: top + 1.4, width: width - 2, height: 7), columns: 3, rows: 1, ink.deep)
            }
            for (left, width, wall) in [
                (84.0, 24.0, 2), (109.0, 26.0, 0), (136.0, 28.0, 1), (165.0, 26.0, 3), (192.0, 28.0, 0),
            ] {
                pen.box(walls[wall], left, 101, width, 18)
                pen.shape(
                    ink.roof, [(left - 1, 101.6), (left + 4, 94), (left + width - 4, 94), (left + width + 1, 101.6)])
                pen.context.windows(
                    CGRect(x: left + 1, y: 102, width: width - 2, height: 7), columns: 4, rows: 1, ink.deep)
                for door in 0..<3 { pen.box(ink.ridge, left + 3 + Double(door) * width * 0.31, 111, width * 0.18, 8) }
            }
        }

        private static func church(_ pen: NativeCaribbeanPen) {
            let ink = pen.ink
            pen.shape(ink.roof, [(182, 66), (188, 52), (214, 52), (218, 66)])
            pen.box(ink.pale, 184, 65, 32, 16)
            for left in [190.0, 198.0, 206.0] {
                pen.context.arches(CGRect(x: left - 1, y: 67, width: 6, height: 9), count: 1, ink.ridge)
            }
            pen.context.wall(CGRect(x: 168, y: 34, width: 17, height: 46), ink)
            for corner in [167.0, 182.0] {
                pen.box(ink.pale, corner, 28, 4, 10)
                pen.shape(ink.stone, [(corner - 0.6, 28), (corner + 2, 22), (corner + 4.6, 28)])
            }
            pen.box(ink.mid, 167.4, 36, 18.2, 1.3)
            pen.box(ink.mid, 167.4, 52, 18.2, 1.3)
            pen.oval(ink.deep, 176.5, 44.4, 8, 8)
            pen.oval(ink.pale, 176.5, 44.4, 5.4, 5.4)
            pen.context.arches(CGRect(x: 170.6, y: 55, width: 12, height: 10), count: 2, ink.deep)
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.stone, [(70, 122), (74, 117.6), (220, 117.6), (220, 122)])
            pen.sea(ink.mid, top: 120, from: 20)
            pen.ripples([(40, 124, 14), (102, 123, 20), (150, 126, 16), (196, 123, 16)])
            pen.context.ground(ink)
        }

        static func schooner(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(48 + 44 * travel, 127.4, turn: 1.6 * sin((1 - travel) * 8))
            pen.wire(ink.deep, 1.4, [(16, -6), (15.4, -46)])
            pen.wire(ink.deep, 1.4, [(33, -6), (32.4, -43)])
            pen.shape(ink.pale, [(14.4, -40), (2, -45), (-5, -10), (14.4, -10)])
            pen.shape(ink.haze, [(31.4, -38), (20, -42), (17.6, -10), (31.4, -10)])
            pen.shape(ink.stone, [(34, -38), (50, -10), (36, -11)])
            pen.wire(ink.deep, 1, [(-6, -9), (14.4, -9)])
            pen.wire(ink.deep, 1, [(40, -7), (52, -10.4)])
            pen.shape(ink.accent, [(-4, -8), (44, -8.6), (38, 0), (2, 0)])
            pen.shape(ink.pale, [(-3.4, -6.6), (43, -7), (42, -5.4), (-2.6, -5)])
        }
    }
#endif
