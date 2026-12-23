#if os(iOS)
    import SwiftUI

    enum NativeBermudaScene {
        static let lighthouse = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.slope, [(46, 132), (74, 114), (108, 98), (140, 90), (170, 78), (196, 74), (220, 80)])
            pen.tower(ink.pale, ink.stone, CGRect(x: 181, y: 34, width: 20, height: 46), taper: 4.2)
            for (top, width) in [(44.0, 13.6), (54.0, 15.4), (64.0, 17.2)] {
                pen.box(ink.slope, 191 - width / 2, top, width, 0.9)
            }
            for top in [38.0, 48.0, 58.0] { pen.box(ink.deep, 188.6, top, 2.6, 4) }
            pen.lantern(191, base: 34.4, width: 10, dome: ink.pale)
            pen.box(ink.ridge, 185, 22.8, 12, 1.4)
            pen.land(ink.leaf, [(58, 132), (86, 118), (120, 104), (156, 92), (184, 80), (204, 79), (220, 86)])
            for (across, level, size) in [(206.0, 82.0, 18.0), (170.0, 90.0, 20.0), (152.0, 96.0, 18.0)] {
                pen.oval(ink.caribbeanShade, across, level, size, size * 0.8)
            }
        }

        static let cottages = NativeCaribbeanPen.layer { pen, ink in
            cottage(pen, CGRect(x: 104, y: 104, width: 36, height: 25), ink.caribbeanMint)
            cottage(pen, CGRect(x: 184, y: 102, width: 44, height: 27), ink.caribbeanSand)
            cottage(pen, CGRect(x: 142, y: 98, width: 40, height: 31), ink.caribbeanRose)
        }

        private static func cottage(_ pen: NativeCaribbeanPen, _ frame: CGRect, _ wall: Color) {
            let ink = pen.ink, top = frame.minY
            pen.box(ink.pale, frame.minX + 4, top - 19, 6, 15)
            pen.box(ink.stone, frame.minX + 7.6, top - 19, 2.4, 15)
            pen.box(ink.pale, frame.minX + 3, top - 20.4, 8, 2.2)
            pen.box(wall, frame.minX, top, frame.width, frame.height)
            for step in 0..<4 {
                let inset = Double(step) * 4.4 - 2.4, level = top - Double(step) * 4
                pen.box(ink.pale, frame.minX + inset, level - 4, frame.width - inset * 2, 4.1)
                pen.box(ink.slope, frame.minX + inset, level - 1, frame.width - inset * 2, 1)
            }
            for part in [0.2, 0.8] {
                let across = frame.minX + frame.width * part - 2.6
                pen.box(ink.pale, across - 3.2, top + 6, 11.6, 10)
                pen.box(ink.leaf, across - 2.4, top + 6.8, 10, 8.4)
                pen.box(ink.deep, across, top + 6.8, 5.2, 8.4)
            }
            pen.box(ink.pale, frame.midX - 4, top + 7, 8, frame.height - 7)
            pen.box(ink.ridge, frame.midX - 2.8, top + 8.4, 5.6, frame.height - 8.4)
        }

        static let garden = NativeCaribbeanPen.layer { pen, ink in
            let gate = pen.outside(Path(ellipseIn: CGRect(x: 66, y: 98, width: 24, height: 28)))
            gate.shape(ink.stone, [(44, 130), (50, 117), (106, 117), (106, 130)])
            gate.shape(ink.pale, [(49, 119), (51, 115.4), (106, 115.4), (106, 119)])
            gate.oval(ink.slope, 78, 112, 36, 40)
            gate.oval(ink.stone, 78, 112, 31, 35)
            for (across, level) in [(54.0, 123.0), (59.0, 126.4), (97.0, 122.0), (101.0, 126.0)] {
                pen.box(ink.pale, across, level, 4.4, 1.6)
            }
            for (across, width) in [(102.0, 16.0), (184.0, 18.0)] {
                pen.bush(across, 131, width)
                for (side, lift) in [(-4.0, 5.0), (1.0, 9.0), (4.6, 4.6)] {
                    pen.oval(ink.caribbeanCoral, across + side, 130 - lift, 2.6, 2.6)
                }
            }
            pen.context.ground(ink)
        }

        static func longtail(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(70 + 70 * travel, 62 - 26 * travel, scale: 1.05, turn: -10)
            let lift = 5 + 7 * NativeCaribbeanPen.flap(travel)
            pen.line(ink.stone, 1.3, [(-8, 0), (-20, 1.6), (-34, 0.4)])
            pen.line(ink.slope, 1.1, [(-8, 1), (-18, 3.6), (-29, 5)])
            pen.shape(ink.stone, [(5, -1.4), (0, -5 - lift), (-7, -6.4 - lift), (-3, -1)])
            pen.blob(ink.pale, [(-11, 0.4), (-2, -3), (7, -3.6), (11, -1.4), (6, 2), (-3, 2.6)])
            pen.shape(ink.accent, [(10, -2.8), (15.4, -0.8), (10, 0)])
            pen.shape(ink.deep, [(5.4, -2.6), (10, -2.6), (9, -1.4), (6, -1.4)])
            pen.shape(ink.pale, [(4, -2), (-3, -4 - lift), (-13, -6 - lift), (-8, -2 - lift * 0.4), (-4, -0.6)])
            pen.shape(ink.deep, [(-5, -4.4 - lift), (-13, -6 - lift), (-10.6, -4 - lift * 0.7)])
            pen.shape(ink.deep, [(2, -2), (-4, -3 - lift * 0.5), (-6.4, -2 - lift * 0.4), (-1, -1.2)])
        }
    }

    enum NativeBahamasScene {
        static let lighthouse = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.leaf, [(92, 132), (116, 110), (146, 100), (180, 96), (220, 98)])
            let tower = Path.polygon([(164, 104), (169, 36), (183, 36), (188, 104)])
            pen.fill(ink.pale, tower)
            for band in 0..<4 { pen.within(tower).box(ink.roof, 160, 40 + Double(band) * 17, 32, 8.6) }
            let shade = pen.within(tower).within(.box(179, 30, 20, 80))
            shade.box(ink.stone, 160, 30, 40, 80)
            for band in 0..<4 {
                shade.box(ink.caribbeanCoral.mix(with: ink.roof, by: 0.5), 160, 40 + Double(band) * 17, 32, 8.6)
            }
            for top in [51.0, 68.0, 85.0] { pen.box(ink.deep, 173.4, top, 2.8, 4.6) }
            pen.lantern(176, base: 36.4, width: 11, dome: ink.roof)
        }

        static let cottages = NativeCaribbeanPen.layer { pen, ink in
            pen.context.palm(136, base: 112, height: 50, lean: -6, ink)
            pen.context.palm(214, base: 112, height: 48, lean: 4, ink)
            for (left, top, width, wall) in [
                (112.0, 92.0, 24.0, ink.caribbeanRose), (142.0, 88.0, 24.0, ink.caribbeanSand),
                (190.0, 90.0, 26.0, ink.caribbeanMint),
            ] {
                pen.box(wall, left, top, width, 114 - top)
                for board in 0..<4 { pen.box(ink.pale, left, top + 3 + Double(board) * 5, width, 0.7) }
                pen.context.gable(CGRect(x: left, y: top, width: width, height: 10), height: 12, ink.ridge)
                pen.shape(wall, [(left + 5, top), (left + width / 2, top - 7), (left + width - 5, top)])
                for part in [0.14, 0.62] {
                    pen.box(ink.pale, left + width * part - 0.8, top + 4, 6.8, 9)
                    pen.box(ink.deep, left + width * part, top + 4.8, 5.2, 7.4)
                }
            }
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            for post in 0..<20 {
                pen.shape(
                    ink.pale,
                    [
                        (104 + Double(post) * 6, 114), (104 + Double(post) * 6, 106.4),
                        (105.4 + Double(post) * 6, 104.6),
                        (106.8 + Double(post) * 6, 106.4), (106.8 + Double(post) * 6, 114),
                    ])
            }
            pen.box(ink.pale, 104, 108.6, 116, 1.4)
            pen.shape(ink.caribbeanSand, [(84, 120), (98, 113), (220, 112), (220, 120)])
            pen.sea(ink.caribbeanLagoon, top: 117, from: 20)
            pen.box(ink.ridge, 190, 114, 30, 2.4)
            for across in [192.0, 203.0, 214.0] { pen.box(ink.ridge, across, 115, 2.2, 11) }
            pen.ripples([(56, 121.6, 14), (98, 125, 20), (150, 121, 18), (176, 126, 14)])
            pen.context.ground(ink)
        }

        static func pig(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bob = 0.7 * NativeCaribbeanPen.flap(travel)
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(58 + 90 * travel, 124 + bob, scale: 1.15)
            pen.shape(ink.pale, [(-26, 2), (-14, 0), (20, 0), (12, 2.4)])
            let skin = pen.within(.box(-30, -30, 60, 31))
            skin.line(ink.roof, 1.2, [(-14, -5), (-17, -7), (-15.6, -9.4)])
            skin.blob(ink.caribbeanRose, [(-15, 3), (-13, -5), (-4, -8), (6, -7), (12, 4)])
            skin.oval(ink.roof, -7, -4.6, 6, 4)
            skin.blob(ink.caribbeanRose, [(3, -5), (6, -12), (12, -13), (17, -9.4), (15, -3), (8, 0)])
            skin.shape(ink.roof, [(4.6, -11), (6, -17), (10, -12.4)])
            skin.shape(ink.roof, [(10, -12.6), (13, -17), (14.4, -11.6)])
            skin.shape(ink.roof, [(15, -10), (20, -11), (20.6, -5.4), (15.6, -4.4)])
            skin.box(ink.deep, 12, -9.8, 1.6, 1.6)
            skin.box(ink.deep, 18.2, -9.2, 1, 1.4)
        }
    }
#endif
