#if os(iOS)
    import SwiftUI

    enum NativeJamaicaScene {
        static let mountains = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.haze,
                [
                    (70, 131), (88, 106), (104, 80), (120, 58), (136, 44), (146, 41), (156, 50), (168, 57), (180, 51),
                    (196, 60),
                    (220, 66),
                ])
            let front = Path.caribbeanLand([
                (62, 131), (82, 114), (98, 96), (112, 82), (126, 76), (140, 80), (158, 88), (180, 78), (220, 82),
            ])
            pen.fill(ink.slope, front)
            pen.within(front).shape(ink.mid, [(126, 72), (118, 90), (130, 102), (122, 132), (220, 132), (220, 70)])
            pen.land(ink.leaf, [(66, 131), (86, 121), (108, 114), (140, 112), (220, 112)])
            pen.royalPalm(116, base: 122, height: 66)
            pen.royalPalm(214, base: 122, height: 74)
            pen.grove([(204, 116, 24), (126, 118, 18)])
        }

        static let house = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.pale, 122, 94, 16, 26)
            pen.box(ink.ridge, 124, 98, 12, 22)
            for post in [122.0, 128.0, 133.6] { pen.box(ink.pale, post, 97, 1.7, 23) }
            pen.shape(ink.mid, [(119.6, 95), (126, 88), (138, 88), (138, 95)])
            pen.box(ink.pale, 136, 68, 68, 52)
            pen.box(ink.stone, 199, 68, 5, 52)
            for left in [145.0, 189.4] {
                pen.casement(CGRect(x: left + (left < 170 ? 3 : -3), y: 76, width: 6, height: 11.4), shutter: ink.leaf)
                pen.casement(CGRect(x: left, y: 100, width: 6, height: 13), shutter: ink.leaf)
            }
            pen.casement(CGRect(x: 167, y: 76, width: 6, height: 11.4), shutter: nil)
            pen.box(ink.pale, 134, 92.4, 72, 1.6)
            pen.box(ink.haze, 134, 94, 72, 0.9)
            pen.quoins(ink.haze, 136, 72, 48, side: 1)
            pen.quoins(ink.slope, 204, 72, 48, side: -1)
            pen.box(ink.pale, 133, 68, 74, 2.2)
            pen.box(ink.slope, 134, 70.2, 72, 0.9)
            pen.balusters(ink.pale, 136, 62.4, 22, 6)
            pen.balusters(ink.pale, 182, 62.4, 22, 6)
            pen.box(ink.pale, 157, 59, 26, 9.4)
            pen.shape(ink.pale, [(155, 59.6), (170, 50.6), (185, 59.6)])
            pen.shape(ink.stone, [(160, 58), (170, 52.4), (180, 58)])
            pen.oval(ink.ridge, 170, 63.6, 4, 4)
            portico(pen, ink)
        }

        static let garden = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanLeaf, [(72, 132), (100, 124), (130, 120.6), (220, 120)])
            ackee(pen, ink)
            pen.land(ink.caribbeanSand, [(124, 132), (146, 125.6), (164, 122), (178, 122), (194, 125.6), (214, 132)])
            for (across, width) in [(142.0, 16.0), (198.0, 16.0)] {
                pen.foliage(across, 125, width, 9)
                pen.blossoms(
                    ink.caribbeanCoral, [(across - 4, 119.6), (across + 1, 118), (across + 4, 121)], size: 1.8)
            }
            fountain(pen.moved(170, 129.4), ink)
            pen.context.ground(ink)
        }

        private static func portico(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.ridge, 158, 97, 24, 22)
            pen.box(ink.pale, 166.4, 99, 7.2, 20)
            pen.box(ink.deep, 167.6, 100.4, 4.8, 18.6)
            pen.box(ink.pale, 169.6, 100.4, 0.8, 18.6)
            for post in [156.0, 163.0, 174.6, 181.4] {
                pen.box(ink.pale, post, 97, 2.4, 22)
                pen.box(ink.stone, post + 1.6, 97, 0.8, 22)
                pen.box(ink.pale, post - 0.7, 96.4, 3.8, 1.4)
                pen.box(ink.pale, post - 0.7, 117.6, 3.8, 1.4)
            }
            pen.box(ink.pale, 154, 93.6, 32, 3)
            pen.box(ink.slope, 155, 96.4, 30, 0.8)
            pen.balusters(ink.pale, 155, 88.4, 30, 5.4)
            for step in 0..<3 {
                let level = 119 + Double(step) * 1.7, spread = Double(step) * 1.8
                pen.box(ink.pale, 157 - spread, level, 26 + spread * 2, 1)
                pen.box(ink.slope, 157 - spread, level + 1, 26 + spread * 2, 0.8)
            }
        }

        private static func fountain(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.stone, [(-13, -4), (13, -4), (11, 0), (-11, 0)])
            pen.box(ink.pale, -14, -5.2, 28, 1.8)
            pen.shape(ink.pale, [(-1.4, -5), (-0.9, -12), (0.9, -12), (1.4, -5)])
            pen.shape(ink.pale, [(-6, -13), (6, -13), (3, -10.4), (-3, -10.4)])
            for side in [-1.0, 1.0] {
                pen.line(ink.haze, 1, [(0, -17), (side * 3.4, -19), (side * 6.4, -14), (side * 8, -5.6)])
            }
        }

        private static func ackee(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.ridge, [(89, 129), (91, 112), (86, 104), (92, 108), (97, 103), (94, 113), (97, 129)])
            pen.canopy(
                CGRect(x: 72, y: 84, width: 42, height: 27), dark: ink.caribbeanShade, body: ink.leaf,
                light: ink.caribbeanLeaf)
            for (across, level) in [
                (80.0, 98.0), (87.0, 91.0), (94.0, 99.0), (101.0, 93.0), (106.0, 101.0), (90.0, 105.0), (98.0, 86.6),
            ] {
                pen.blob(
                    ink.roof,
                    [
                        (across - 2, level - 1.4), (across, level - 2.4), (across + 2, level - 1.4),
                        (across, level + 2.4),
                    ])
                pen.oval(ink.caribbeanSand, across, level + 1.4, 1.6, 1.4)
            }
        }

        static func doctorBird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(68 + 46 * travel, 48 - 14 * travel + 1.6 * sin(travel * 5 * .pi), scale: 1.06)
            let beat = sin((1 - travel) * 26 * .pi + 1), sway = 1.8 * sin(travel * 7 * .pi)
            for (width, shift, color) in [(1.7, 0.0, ink.deep), (1.5, 3.0, ink.ridge)] {
                pen.line(
                    color, width,
                    [(-6, 8), (-13, 14 + shift), (-20 + sway, 23 + shift), (-23, 33 + shift), (-29 - sway, 39 + shift)])
            }
            pen.shape(ink.caribbeanShade, [(-4, 5), (-10, 12), (-7.4, 13), (-1, 8)])
            pen.wing(
                ink.slope, tips: ink.mid, reach: 0.5,
                NativeCaribbeanWing(
                    front: (4, -2), back: (0, 1), wrist: (4, -12 - 4 * beat), tip: (-4 + 2 * beat, -19 - 5 * beat)))
            let body = Path.caribbeanCurve(
                [(-7, 9), (-4, 3), (2, -3), (7, -5), (10, -1), (8, 5), (1, 9.6)], closed: true)
            pen.fill(ink.leaf, body)
            pen.within(body).shape(ink.caribbeanLeaf, [(8, -5), (4, 2), (-3, 8), (2, 11), (12, 6), (12, -4)])
            pen.blob(ink.deep, [(3, -4), (4.6, -9), (10, -10.4), (14, -7.4), (13, -4.4), (8, -2.4)])
            pen.shape(ink.deep, [(6, -9), (-2, -11), (3, -5)])
            pen.shape(ink.deep, [(5, -6), (-2.4, -6), (4, -2.8)])
            pen.shape(ink.roof, [(13.4, -8.2), (22, -8.8), (25, -7.6), (22, -7), (13.6, -5.6)])
            pen.shape(ink.deep, [(22.6, -8.6), (25, -7.6), (22.6, -7)])
            pen.oval(ink.pale, 10.6, -7.4, 1.6, 1.6)
            let near = NativeCaribbeanWing(
                front: (3, -1), back: (-3, 3.4), wrist: (-4, -10 - 5 * beat), tip: (-16 - 2 * beat, -10 - 7 * beat))
            pen.wing(ink.stone, tips: ink.slope, reach: 0.44, near)
            for part in [0.3, 0.62] {
                pen.within(near.path).wire(
                    ink.mid, 0.8, [(1 - part * 3, part * 3), (-16 + part * 3, -10 - 7 * beat + part * 5)])
            }
        }
    }
#endif
