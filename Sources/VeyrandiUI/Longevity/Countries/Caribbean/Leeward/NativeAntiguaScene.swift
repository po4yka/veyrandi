#if os(iOS)
    import SwiftUI

    enum NativeAntiguaScene {
        static let hills = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(110, 116), (132, 92), (152, 68), (172, 56), (190, 60), (206, 52), (220, 54)])
            let ridge = Path.caribbeanLand([
                (62, 124), (82, 108), (104, 98), (124, 88), (146, 76), (166, 70), (190, 74), (220, 68),
            ])
            pen.fill(ink.leaf, ridge)
            pen.within(ridge).shape(
                ink.caribbeanShade, [(96, 132), (112, 112), (140, 104), (150, 90), (176, 84), (220, 82), (220, 132)])
            pen.grove([
                (78, 120, 22), (96, 112, 22), (116, 104, 24), (106, 122, 26), (136, 94, 22), (134, 114, 28),
                (156, 86, 20),
                (154, 106, 28),
            ])
        }

        static let dockyard = NativeCaribbeanPen.layer { pen, ink in
            let brick = ink.roof.mix(with: ink.pale, by: 0.24), dark = ink.roof.mix(with: ink.deep, by: 0.16)
            pen.box(ink.stone, 192, 50, 7, 16)
            pen.box(ink.pale, 191, 48.6, 9, 2)
            pen.box(brick, 160, 80, 60, 40)
            pen.stones(dark, CGRect(x: 165, y: 81, width: 55, height: 38), course: 3.2, block: 5)
            pen.shape(ink.mid, [(154, 80), (170, 60), (220, 60), (220, 80)])
            pen.shape(ink.ridge, [(154, 80), (170, 60), (172, 60), (166, 80)])
            for row in [64.0, 68.0, 72.0, 76.0] { pen.box(ink.slope, 170 - (row - 60) * 0.2, row, 52, 0.7) }
            for left in [177.0, 203.0] {
                pen.box(ink.pale, left, 65, 9, 9.6)
                pen.box(ink.deep, left + 1.6, 67, 5.8, 6.6)
                pen.box(ink.pale, left + 4.1, 67, 0.8, 6.6)
                pen.shape(ink.ridge, [(left - 1.6, 66), (left + 4.5, 60), (left + 10.6, 66)])
            }
            pen.box(ink.pale, 153, 79.4, 67, 2)
            pen.box(ink.pale, 160, 98.6, 60, 1.6)
            for left in [170.0, 188.0, 206.0] {
                pen.casement(CGRect(x: left, y: 85, width: 6.4, height: 9), shutter: ink.leaf)
                if left != 188 {
                    pen.casement(CGRect(x: left, y: 104, width: 6.4, height: 10), shutter: ink.leaf)
                }
            }
            pen.quoins(ink.pale, 160, 82, 38, side: 1)
        }

        static let quay = NativeCaribbeanPen.layer { pen, ink in
            for across in [88.0, 107.0, 126.0, 145.0] { pillar(pen.moved(across, 118, scale: 0.64), ink, back: true) }
            for across in [78.0, 98.0, 118.0, 138.0, 158.0] { pillar(pen.moved(across, 120), ink, back: false) }
            door(pen, ink)
            pen.sea(ink.caribbeanLagoon, top: 122, from: 22)
            pen.shape(ink.pale, [(58, 120), (62, 118.6), (220, 118.6), (220, 121.4), (58, 121.4)])
            pen.shape(ink.stone, [(58, 121.4), (220, 121.4), (220, 125.4), (61, 125.4)])
            for joint in stride(from: 70.0, to: 220, by: 11) { pen.box(ink.slope, joint, 121.4, 0.8, 4) }
            pen.surf(56, 220, 126, height: 1.2)
            pen.ripples([(40, 126, 10), (92, 127.6, 14), (150, 127.4, 16)])
            pen.context.ground(ink)
        }

        private static func pillar(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, back: Bool) {
            let lit = back ? ink.slope : ink.pale, body = back ? ink.mid : ink.stone
            let dark = back ? ink.ridge : ink.slope
            pen.box(body, -5, -40, 10, 36)
            pen.box(lit, -5, -40, 3.6, 36)
            pen.box(dark, 2.4, -40, 2.6, 36)
            if !back { pen.stones(ink.haze, CGRect(x: -4.6, y: -34, width: 9, height: 28), course: 4.4, block: 4.4) }
            pen.box(lit, -7, -4.4, 14, 4.4)
            pen.box(dark, 2.4, -4.4, 4.6, 4.4)
            pen.box(body, -6, -41.6, 12, 2)
            pen.box(lit, -7.4, -46, 14.8, 4.6)
            pen.box(dark, 3, -46, 4.4, 4.6)
        }

        private static func door(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.pale, 185.6, 99, 11.4, 19.6)
            pen.shape(ink.pale, [(183.8, 100.4), (191.3, 97.2), (198.8, 100.4)])
            pen.box(ink.leaf, 187.4, 103.4, 7.8, 15.2)
            pen.box(ink.deep, 187.4, 100.8, 7.8, 2)
            pen.box(ink.caribbeanShade, 190.8, 103.4, 1, 15.2)
            pen.box(ink.stone, 183.8, 117, 15, 1.8)
        }

        static func frigatebird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let tilt = 5 * sin(travel * 3 * .pi)
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(70 + 58 * travel, 43 - 10 * travel, scale: 0.86, turn: -16 + tilt)
            let fork = 2.4 + 1.8 * sin(travel * 5 * .pi), dip = 1.6 * sin(travel * 4 * .pi)
            pen.shape(ink.ridge, [(-8, -2), (-19, -3 - fork), (-30, -5 - fork * 1.8), (-17, 0.4), (-8, 1)])
            pen.shape(ink.deep, [(-8, -1), (-17, -0.4), (-30, 4 + fork * 1.8), (-19, 3.6 + fork), (-8, 2)])
            pen.shape(
                ink.ridge,
                [
                    (6, -2), (12, -10), (10.6, -17 - dip), (3, -25 - dip), (-14, -36 - dip), (-7, -25 - dip), (-1, -16),
                    (-3.6, -8), (-6, -2),
                ])
            pen.shape(ink.mid, [(4, -5), (8, -11), (6.6, -16 - dip), (1, -22 - dip), (3.6, -15), (0, -8)])
            pen.shape(
                ink.deep,
                [
                    (6, 2), (11, 11), (8.6, 19 + dip), (0, 27 + dip), (-18, 35 + dip), (-10, 25 + dip), (-3, 16),
                    (-5, 8),
                    (-7, 2),
                ])
            pen.shape(ink.ridge, [(3.6, 5), (6.8, 12), (4.4, 18 + dip), (-2, 23 + dip), (1.6, 15), (-1, 8)])
            pen.blob(ink.deep, [(-10, 0), (-2, -3.4), (8, -3), (14, -3.6), (18, -1.6), (15, 1.6), (6, 3.6), (-3, 3)])
            pen.blob(ink.roof, [(8, 1.4), (15, 0.4), (19.4, 3), (18.4, 8.4), (13, 10.4), (8.6, 7)])
            pen.blob(ink.accent, [(13.4, 2), (17, 2.6), (17, 6), (14.4, 7)])
            pen.shape(
                ink.slope, [(17, -3.6), (26, -2.2), (30.6, -0.8), (30.2, 3), (27.4, 0.8), (17, 0.2)])
            pen.oval(ink.pale, 14.6, -1.8, 1.4, 1.4)
        }
    }
#endif
