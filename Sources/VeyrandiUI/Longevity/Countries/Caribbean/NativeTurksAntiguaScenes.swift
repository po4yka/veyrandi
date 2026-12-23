#if os(iOS)
    import SwiftUI

    enum NativeTurksCaicosScene {
        static let lighthouse = NativeCaribbeanPen.layer { pen, ink in
            pen.tower(ink.pale, ink.stone, CGRect(x: 184, y: 40, width: 24, height: 46), taper: 4)
            for (top, width) in [(52.0, 18.2), (66.0, 20.8)] { pen.box(ink.slope, 196 - width / 2, top, width, 0.9) }
            for top in [45.0, 58.0] { pen.box(ink.deep, 193, top, 3, 5) }
            pen.box(ink.ridge, 192, 73, 5.4, 12)
            pen.lantern(196, base: 40.4, width: 12, dome: ink.ridge)
            pen.context.wall(CGRect(x: 144, y: 73, width: 32, height: 14), ink)
            pen.context.hip(CGRect(x: 144, y: 73, width: 32, height: 14), height: 9, ink.roof)
            for left in [148.0, 157.0, 167.0] { pen.box(ink.deep, left, 76.4, 4.4, 6) }
            let cliff = Path.polygon([
                (112, 132), (118, 116), (128, 110), (130, 98), (138, 94), (140, 86), (220, 84), (220, 132),
            ])
            pen.fill(ink.caribbeanSand, cliff)
            pen.within(cliff).shape(ink.stone, [(130, 132), (140, 112), (166, 108), (172, 98), (220, 96), (220, 132)])
            for (left, top, width) in [(142.0, 91.0, 26.0), (180.0, 90.0, 40.0), (134.0, 101.0, 24.0)] {
                pen.box(ink.pale, left, top, width, 1.3)
            }
            pen.shape(ink.leaf, [(139, 87.4), (146, 84.4), (220, 82.6), (220, 86.4)])
        }

        static let salt = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.stone, [(46, 132), (68, 117), (92, 112), (124, 112), (140, 118)])
            for (across, width, height) in [(66.0, 18.0, 8.0), (116.0, 22.0, 11.0)] {
                pen.shape(ink.pale, [(across - width / 2, 116), (across, 116 - height), (across + width / 2, 116)])
                pen.shape(ink.slope, [(across, 116 - height), (across + width / 2, 116), (across + 2, 116)])
            }
            for side in [-7.0, 7.0] { pen.wire(ink.ridge, 1.4, [(92, 88), (92 + side, 116)]) }
            pen.wire(ink.ridge, 1.4, [(87.4, 106), (96.6, 106)])
            pen.box(ink.ridge, 90, 85, 11, 3)
            pen.shape(ink.ridge, [(100, 86.5), (108, 82), (108, 91)])
            for sail in 0..<6 {
                let blade = pen.moved(90, 86.5, turn: Double(sail) * 60 + 12)
                blade.shape(ink.pale, [(0, -3), (6, -16), (0, -17)])
                blade.wire(ink.ridge, 0.9, [(0, 0), (0, -17)])
            }
            pen.oval(ink.accent, 90, 86.5, 4, 4)
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 115, from: 18)
            pen.ripples([(44, 119, 14), (96, 118.4, 18), (150, 122, 16)])
            pen.land(ink.ridge, [(160, 132), (170, 122), (184, 118), (204, 119), (220, 116)])
            fez(pen.moved(202, 120))
            fez(pen.moved(181, 121, scale: 0.66))
            pen.context.ground(ink)
        }

        private static func fez(_ pen: NativeCaribbeanPen) {
            let ink = pen.ink
            pen.blob(ink.leaf, [(-13, -9), (-8, -19), (8, -19), (13, -9), (8, 1), (-8, 1)])
            for (side, width) in [(-7.4, 1.3), (-2.8, 1.8), (2.8, 1.8), (7.4, 1.3)] {
                pen.line(ink.caribbeanLeaf, width, [(side * 0.7, -18), (side * 1.2, -9), (side * 0.8, 0)])
            }
            pen.shape(ink.roof, [(-6.4, -18), (-5.4, -31), (5.4, -31), (6.4, -18)])
            pen.shape(ink.caribbeanCoral, [(-6.4, -18), (-5.4, -31), (-1.4, -31), (-1.8, -18)])
            pen.oval(ink.caribbeanRose, 0, -31, 10.8, 3.6)
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(
                70 + 38 * travel, 125 + sin((1 - travel) * 9))
            let spout = 3 * sin((1 - travel) * 16)
            pen.line(ink.haze, 2, [(13, -13), (12.6, -22), (7, -27 - spout), (3, -23 - spout)])
            pen.line(ink.haze, 2, [(14, -13), (14.4, -22), (20, -27 - spout), (24, -23 - spout)])
            let body = pen.within(.box(-60, -40, 100, 41))
            body.blob(ink.ridge, [(-27, 4), (-20, -5), (-6, -11), (10, -13), (23, -8), (27, 0), (20, 6)])
            body.blob(ink.pale, [(8, 4), (12, -3), (24, -5), (28, 0), (20, 6)])
            for part in 0..<3 {
                body.line(
                    ink.stone, 0.9, [(10 + Double(part) * 2, 1 - Double(part) * 1.4), (24, -2.6 + Double(part) * 1.4)])
            }
            body.shape(ink.ridge, [(-14, -7), (-13, -13), (-5, -10)])
            body.blob(ink.deep, [(3, -2), (9, -2), (6, 5), (-2, 9)])
            body.oval(ink.pale, 14.6, -6, 1.8, 1.8)
            body.shape(ink.ridge, [(-37, 2), (-38, -8), (-34, -8), (-32, 2)])
            body.blob(
                ink.ridge, [(-36, -7), (-42, -14), (-49, -15), (-43, -8), (-36, -5), (-29, -8), (-23, -15), (-30, -14)])
            for (left, width) in [(-44.0, 18.0), (-24.0, 56.0)] { pen.bar(ink.pale, left, 0, width, 1.6) }
        }
    }

    enum NativeAntiguaScene {
        static let hills = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.slope,
                [(36, 132), (62, 114), (92, 100), (118, 84), (142, 58), (160, 46), (176, 50), (200, 44), (220, 52)])
            pen.land(ink.leaf, [(28, 132), (60, 118), (96, 108), (130, 92), (160, 76), (190, 72), (220, 78)])
            for (across, level, size) in [(120.0, 98.0, 18.0), (136.0, 90.0, 20.0), (150.0, 84.0, 16.0)] {
                pen.oval(ink.caribbeanShade, across, level, size, size * 0.7)
            }
        }

        static let dockyard = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.pale, 206, 48, 8, 18)
            pen.box(ink.stone, 210.6, 48, 3.4, 18)
            pen.shape(ink.ridge, [(151, 74), (164, 57), (220, 57), (220, 74)])
            pen.box(ink.caribbeanRose, 155, 74, 65, 42)
            pen.box(ink.pale, 152, 73, 68, 2.6)
            pen.box(ink.pale, 155, 92, 65, 1.8)
            for corner in [155.0, 217.0] { pen.box(ink.pale, corner, 74, 3, 42) }
            for left in [162.0, 175.6, 189.2, 202.8] {
                pen.box(ink.pale, left - 1, 78, 9, 12)
                pen.box(ink.deep, left, 79, 7, 10)
                pen.box(ink.pale, left, 83.6, 7, 0.8)
                pen.box(ink.pale, left + 3.1, 79, 0.8, 10)
                pen.context.arches(CGRect(x: left - 3, y: 96, width: 13, height: 20), count: 1, ink.deep)
            }
            for column in 0..<5 {
                pillar(pen, CGRect(x: 72 + Double(column) * 16, y: 80, width: 7, height: 36), ink.slope, ink.mid)
            }
            for column in 0..<5 {
                pillar(pen, CGRect(x: 66 + Double(column) * 18.6, y: 74, width: 10, height: 42), ink.pale, ink.stone)
            }
        }

        private static func pillar(
            _ pen: NativeCaribbeanPen, _ frame: CGRect, _ light: Color, _ shade: Color
        ) {
            let left = frame.minX, top = frame.minY, width = frame.width
            pen.box(light, left, top, width, frame.height)
            pen.box(shade, left + width * 0.6, top, width * 0.4, frame.height)
            pen.box(light, left - 1.6, top - 3, width + 3.2, 3.4)
            pen.box(shade, left - 1.6, top + 0.2, width + 3.2, 0.9)
            pen.box(shade, left - 1, 113, width + 2, 3)
        }

        static let quay = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.stone, [(44, 122), (50, 115), (220, 115), (220, 122)])
            pen.shape(ink.pale, [(48.4, 117), (50, 115), (220, 115), (220, 117)])
            pen.sea(ink.mid, top: 120, from: 22)
            for across in [60.0, 152.0] {
                pen.box(ink.deep, across, 110, 4, 6)
                pen.bar(ink.deep, across - 1.4, 108.4, 6.8, 2.8)
            }
            pen.ripples([(58, 124, 16), (112, 123, 20), (150, 126, 14), (190, 123.6, 18)])
            pen.context.ground(ink)
        }

        static func frigatebird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(66 + 48 * travel, 62 - 30 * travel, scale: 0.9, turn: -16 + 4 * sin((1 - travel) * 8))
            pen.shape(ink.ridge, [(5, -1), (12, -11), (8, -21), (1, -30), (2, -20), (0, -12), (-4, -1)])
            pen.shape(ink.deep, [(-5, -1.6), (-22, -5), (-13, -0.4), (-23, 3), (-5, 2)])
            pen.blob(ink.deep, [(-8, 0), (0, -2.8), (9, -2.6), (13, -0.6), (8, 2.4), (-2, 2.8)])
            pen.oval(ink.roof, 9, 3.4, 8, 6.6)
            pen.shape(ink.stone, [(12, -2), (22, 0), (21.4, 2.4), (12, 1)])
            pen.shape(ink.deep, [(4, 0.6), (4, 9), (-3, 17), (-15, 25), (-10, 16), (-7, 8), (-6, 1)])
        }
    }
#endif
