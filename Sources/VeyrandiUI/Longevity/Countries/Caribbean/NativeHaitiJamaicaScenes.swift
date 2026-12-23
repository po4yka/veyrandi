#if os(iOS)
    import SwiftUI

    enum NativeHaitiScene {
        static let citadel = NativeCaribbeanPen.layer { pen, ink in
            let mountain = Path.caribbeanLand([
                (34, 132), (66, 118), (92, 98), (108, 76), (120, 60), (138, 53), (206, 52), (220, 60),
            ])
            pen.shape(ink.roof, [(150, 26), (156, 17), (190, 20), (194, 30)])
            pen.shape(ink.pale, [(108, 74), (119, 30), (146, 21), (150, 66)])
            pen.shape(ink.stone, [(146, 21), (200, 29), (200, 66), (150, 66)])
            pen.shape(ink.mid, [(118.4, 33), (119, 30), (146, 21), (146.2, 24)])
            pen.shape(ink.mid, [(146.2, 24), (146, 21), (200, 29), (200, 32)])
            pen.box(ink.pale, 192, 24, 20, 42)
            pen.box(ink.slope, 204, 24, 8, 42)
            pen.box(ink.mid, 191, 22.4, 22, 2.8)
            for (row, top) in [30.0, 41.0].enumerated() {
                for column in 0..<5 {
                    let across = 153.4 + Double(column) * 8
                    pen.box(ink.deep, across, top + Double(column) * 0.9 + (row == 0 ? 0.8 : 0), 3, 4)
                }
                for column in 0..<3 {
                    pen.box(ink.deep, 123.6 + Double(column) * 8, top + 4 - Double(column) * 2.4, 2.6, 4)
                }
                pen.box(ink.deep, 197, top + 1, 2.8, 4)
            }
            pen.fill(ink.mid, mountain)
            pen.within(mountain).shape(
                ink.ridge,
                [(150, 50), (142, 72), (156, 86), (146, 104), (160, 132), (220, 132), (220, 48)])
            pen.within(mountain).shape(ink.slope, [(120, 58), (108, 84), (90, 104), (84, 100), (112, 60)])
        }

        static let forest = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanShade, [(52, 132), (82, 118), (118, 108), (160, 100), (220, 96)])
            for (across, level, size) in [
                (92.0, 116.0, 18.0), (108.0, 111.0, 22.0), (126.0, 107.0, 20.0), (143.0, 104.0, 24.0),
                (212.0, 96.0, 26.0),
            ] { pen.oval(ink.leaf, across, level, size, size * 0.8) }
            pen.royalPalm(150, base: 128, height: 50)
            gingerbread(pen)
        }

        private static func gingerbread(_ pen: NativeCaribbeanPen) {
            let ink = pen.ink
            pen.context.wall(CGRect(x: 166, y: 96, width: 38, height: 33), ink)
            pen.shape(ink.roof, [(162, 97), (185, 72), (208, 97)])
            pen.shape(ink.pale, [(172, 97), (185, 81), (198, 97)])
            pen.box(ink.deep, 182.6, 88, 4.8, 7)
            pen.box(ink.pale, 200, 78, 12, 51)
            pen.box(ink.stone, 207, 78, 5, 51)
            pen.shape(ink.roof, [(197.6, 79), (206, 56), (214.4, 79)])
            pen.box(ink.deep, 203.6, 84, 4.4, 8)
            pen.box(ink.caribbeanMint, 163, 110, 40, 2)
            for post in 0..<6 {
                let across = 164 + Double(post) * 7.2
                pen.box(ink.caribbeanMint, across, 111, 1.4, 18)
                pen.shape(ink.caribbeanMint, [(across - 2, 112), (across + 3.4, 112), (across + 0.7, 115.6)])
            }
            for (left, top) in [(170.0, 99.0), (180.0, 99.0), (190.0, 99.0), (170.0, 116.0), (190.0, 116.0)] {
                pen.box(ink.deep, left, top, 5, top > 110 ? 13 : 8)
            }
        }

        static let road = NativeCaribbeanPen.layer { pen, ink in
            pen.bush(84, 130, 26)
            for (side, rise) in [(-9.0, 12.0), (-5.0, 19.0), (1.0, 22.0), (7.0, 17.0), (10.0, 10.0)] {
                pen.line(
                    ink.caribbeanLeaf, 3, [(112, 129), (112 + side * 0.4, 129 - rise * 0.7), (112 + side, 129 - rise)])
            }
            pen.context.ground(ink)
        }

        static func tapTap(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(44 + 88 * travel, 129.4)
            for (left, width, height, color) in [
                (4.0, 8.0, 5.0, ink.roof), (13.0, 7.0, 3.6, ink.leaf), (21.0, 9.0, 5.6, ink.pale),
            ] { pen.box(color, left, -25 - height, width, height) }
            pen.box(ink.accent, 0, -25, 36, 3.4)
            pen.box(ink.accent, 0, -12, 36, 8)
            for post in 0..<5 { pen.box(ink.accent, Double(post) * 8.4, -22, 2.4, 10) }
            for gap in 0..<4 { pen.box(ink.deep, 2.4 + Double(gap) * 8.4, -21.6, 6, 9.6) }
            for panel in 0..<4 {
                let across = 5.4 + Double(panel) * 8.4
                pen.shape(
                    panel % 2 == 0 ? ink.pale : ink.roof,
                    [(across, -11), (across + 3.4, -8), (across, -5), (across - 3.4, -8)])
            }
            pen.box(ink.pale, 0, -22, 36, 1.2)
            pen.shape(ink.roof, [(36.6, -4), (36.6, -20), (44, -20), (48, -12.4), (54, -11), (55, -4)])
            pen.shape(ink.pale, [(39, -12.6), (39, -18), (43, -18), (46, -12.6)])
            pen.box(ink.pale, 0, -4.4, 56, 1.4)
            pen.oval(ink.pale, 53.6, -8, 2.4, 3)
            for wheel in [9.0, 46.0] {
                pen.oval(ink.deep, wheel, -3.6, 8.4, 8.4)
                pen.oval(ink.stone, wheel, -3.6, 3.6, 3.6)
            }
        }
    }

    enum NativeJamaicaScene {
        static let mountains = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.haze,
                [
                    (60, 132), (84, 96), (102, 70), (116, 62), (132, 42), (144, 32), (152, 34), (164, 47), (176, 42),
                    (188, 52), (204, 47), (220, 58),
                ])
            pen.land(
                ink.slope,
                [
                    (46, 132), (72, 108), (90, 88), (102, 84), (120, 64), (130, 60), (146, 72), (160, 64), (176, 70),
                    (196, 62), (220, 74),
                ])
            pen.bar(ink.pale, 104, 88, 60, 5)
            pen.land(
                ink.mid,
                [
                    (34, 132), (62, 118), (80, 102), (92, 98), (108, 84), (120, 82), (138, 96), (164, 88), (196, 84),
                    (220, 90),
                ])
            pen.land(ink.ridge, [(30, 132), (72, 121), (104, 108), (140, 104), (180, 98), (220, 96)])
        }

        static let house = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.roof, 160, 68, 18, 5)
            pen.shape(ink.roof, [(128, 87), (138, 73), (202, 73), (212, 87)])
            pen.context.wall(CGRect(x: 131, y: 86, width: 78, height: 43), ink)
            pen.box(ink.pale, 129, 85, 82, 2.4)
            for (top, height) in [(91.0, 11.0), (111.0, 14.0)] {
                for left in [135.0, 144.6, 189.0, 198.6] {
                    pen.box(ink.leaf, left - 1.8, top, 8.6, height)
                    pen.box(ink.deep, left, top, 5, height)
                    pen.box(ink.pale, left, top + height / 2 - 0.4, 5, 0.8)
                }
            }
            pen.shape(ink.pale, [(152, 86), (170, 74), (188, 86)])
            pen.shape(ink.stone, [(158.6, 84), (170, 76.4), (181.4, 84)])
            pen.box(ink.pale, 152, 86, 36, 43)
            pen.box(ink.ridge, 155, 89, 30, 15)
            pen.box(ink.ridge, 155, 110, 30, 19)
            for column in [152.6, 162.6, 174.4, 184.4] { pen.box(ink.pale, column, 88, 3, 41) }
            pen.box(ink.pale, 155, 98, 30, 1.2)
            for baluster in 0..<10 { pen.box(ink.pale, 156 + Double(baluster) * 3, 98, 0.9, 6) }
            pen.box(ink.haze, 150, 104, 40, 4)
        }

        static let garden = NativeCaribbeanPen.layer { pen, ink in
            pen.context.tree(100, base: 130, height: 42, ink)
            for (across, level) in [(94.0, 102.0), (102.0, 98.0), (106.0, 106.0), (98.0, 111.0)] {
                pen.oval(ink.roof, across, level, 3.4, 4)
            }
            pen.royalPalm(120, base: 129, height: 54)
            pen.royalPalm(216, base: 129, height: 62)
            pen.bush(140, 131, 22)
            pen.bush(200, 131, 20)
            pen.context.ground(ink)
        }

        static func doctorBird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sway = 2 * NativeCaribbeanPen.flap(travel, phase: 0.4)
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(64 + 46 * travel, 66 - 20 * travel + sway * 0.4, scale: 1.1, turn: -6)
            let beat = 3 * cos((1 - travel) * 60 * .pi)
            for (drop, wave) in [(4.0, 0.0), (7.0, 1.4)] {
                pen.line(
                    ink.deep, 1.5,
                    [(-6, 3), (-15, 8 + drop * 0.4 + sway * 0.4), (-23, 7 + drop + wave), (-31, 12 + drop - sway)])
            }
            pen.blob(ink.slope, [(4, -3), (2, -12), (-5, -22 - beat), (-6, -12), (-3, -2)])
            pen.blob(ink.leaf, [(-9, 5), (-4, -1.4), (4, -6), (8, -4), (7, 1), (0, 5)])
            pen.blob(ink.caribbeanLeaf, [(-3, 4), (3, 0), (7, -1), (6, 1.6), (0, 5)])
            pen.blob(ink.stone, [(3, -2), (-3, -10), (-15, -17 + beat), (-11, -8), (-4, 0)])
            pen.oval(ink.deep, 7.4, -6, 8.4, 7.4)
            pen.shape(ink.deep, [(6, -9.6), (-1, -11.4), (4.4, -5)])
            pen.wire(ink.roof, 1.5, [(11, -6), (19.6, -7)])
        }
    }
#endif
