#if os(iOS)
    import SwiftUI

    enum NativeSintMaartenScene {
        static let hills = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.haze,
                [
                    (56, 124), (76, 108), (92, 98), (106, 86), (118, 80), (134, 84), (160, 76), (184, 64), (202, 68),
                    (220, 78),
                ])
            let near = Path.caribbeanLand([
                (44, 132), (62, 121), (80, 113), (98, 107), (120, 104), (150, 100), (180, 90), (200, 82), (220, 80),
            ])
            pen.fill(ink.leaf, near)
            pen.within(near).shape(
                ink.caribbeanShade, [(96, 104), (108, 116), (104, 132), (220, 132), (220, 78), (176, 90), (140, 100)])
            for (across, level) in [(78.0, 116.0), (90.0, 112.0), (105.0, 109.0), (206.0, 88.0)] {
                pen.box(ink.pale, across - 2.6, level, 5.2, 4)
                pen.shape(ink.roof, [(across - 3.6, level), (across, level - 2.8), (across + 3.6, level)])
            }
            pen.grove([(66, 125, 14), (84, 121, 16), (98, 117, 16)])
        }

        static let courthouse = NativeCaribbeanPen.layer { pen, ink in
            shop(pen, ink)
            pen.shape(ink.pale, [(119, 124), (119, 70), (156, 49), (193, 70), (193, 124)])
            for row in 0..<17 {
                let level = 58.6 + Double(row) * 3.9, inset = max(0, (70 - level) * 1.76)
                pen.box(ink.haze, 119 + inset, level, 74 - inset * 2, 0.8)
            }
            pen.box(ink.stone, 188.4, 70, 4.6, 54)
            for left in [119.0, 189.6] { pen.quoins(ink.caribbeanShade, left, 72, 50, side: left < 150 ? 1 : -1) }
            pen.shape(
                ink.caribbeanShade, [(113, 71.4), (156, 46), (199, 71.4), (196.6, 73.2), (156, 49.6), (115.4, 73.2)])
            pen.shape(ink.roof, [(113, 71.6), (156, 46.4), (199, 71.6), (199, 68.6), (156, 43), (113, 68.6)])
            pen.box(ink.caribbeanShade, 119, 72, 74, 1.4)
            for left in [126.0, 138.4, 167.6, 180.0] {
                pen.casement(CGRect(x: left, y: 78, width: 6, height: 12), shutter: ink.leaf)
                pen.casement(CGRect(x: left, y: 104, width: 6, height: 12.6), shutter: ink.leaf)
            }
            pen.oval(ink.caribbeanShade, 156, 62, 8.6, 8.6)
            pen.oval(ink.deep, 156, 62, 6, 6)
            pen.box(ink.pale, 155.5, 58.6, 1, 6.8)
            pen.box(ink.pale, 152.6, 61.5, 6.8, 1)
            balcony(pen, ink)
            belfry(pen.moved(0, 4.4), ink)
        }

        private static func shop(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.caribbeanRose, 200, 88, 20, 36)
            pen.shape(ink.mid, [(196, 88.6), (206, 77), (220, 77), (220, 88.6)])
            pen.box(ink.pale, 198, 87.6, 22, 1.6)
            pen.boxes(ink.pale, [203, 213], CGRect(x: 0, y: 92, width: 6, height: 9))
            pen.boxes(ink.deep, [204, 214], CGRect(x: 0, y: 93, width: 4, height: 7))
            for strip in 0..<5 {
                let left = 200 + Double(strip) * 4.2
                pen.shape(
                    strip % 2 == 0 ? ink.accent : ink.pale,
                    [(left, 104), (left + 4.2, 104), (left + 2.8, 109), (left - 1.4, 109)])
            }
            pen.box(ink.deep, 202, 110, 7, 14)
            pen.box(ink.ridge, 211, 110, 9, 9)
        }

        private static func balcony(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.pale, 149, 100, 14, 24)
            pen.arch(ink.leaf, 151, 103, 10, 21)
            pen.arch(ink.deep, 152.6, 105, 6.8, 6)
            pen.box(ink.deep, 155.6, 110, 0.9, 14)
            pen.arch(ink.leaf, 151, 75.6, 10, 20)
            pen.arch(ink.deep, 152.6, 77.4, 6.8, 18)
            pen.box(ink.pale, 155.5, 78, 1, 17)
            pen.balusters(ink.caribbeanShade, 145.4, 87.6, 21.2, 8)
            pen.box(ink.pale, 143.6, 95.6, 24.8, 2.2)
            pen.box(ink.slope, 143.6, 97.8, 24.8, 0.9)
            for left in [145.0, 164.6] { pen.box(ink.caribbeanShade, left, 98.6, 2.4, 25.4) }
            pen.box(ink.stone, 141, 121.6, 30, 2.6)
        }

        private static func belfry(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.caribbeanShade, 143, 44, 26, 3)
            pen.box(ink.pale, 145.4, 32, 21.2, 12.4)
            pen.box(ink.stone, 162, 32, 4.6, 12.4)
            pen.boxes(ink.caribbeanShade, [145.4, 164.8], CGRect(x: 0, y: 32, width: 1.8, height: 12))
            pen.oval(ink.caribbeanShade, 156, 38.4, 10.4, 10.4)
            pen.oval(ink.pale, 156, 38.4, 8, 8)
            pen.wire(ink.deep, 0.9, [(156, 35.4), (156, 38.6), (158.4, 39.8)])
            pen.box(ink.caribbeanShade, 143.6, 30.4, 24.8, 1.9)
            pen.box(ink.pale, 147, 19.4, 18, 11)
            pen.box(ink.stone, 161.4, 19.4, 3.6, 11)
            pen.box(ink.leaf, 149.6, 20.8, 12.4, 8.6)
            for slat in 0..<4 { pen.box(ink.deep, 150.4, 21.8 + Double(slat) * 2, 10.8, 0.9) }
            pen.box(ink.pale, 155.2, 20.8, 1.6, 8.6)
            pen.shape(ink.ridge, [(144, 19.8), (156, 10.4), (168, 19.8)])
            pen.shape(ink.deep, [(156, 10.4), (168, 19.8), (159, 19.8)])
            pen.shape(
                ink.leaf, [(154, 6.6), (153.6, 3.6), (155.4, 5), (156, 2.4), (156.6, 5), (158.4, 3.6), (158, 6.6)])
            pen.oval(ink.accent, 156, 8.6, 4, 5.4)
        }

        static let street = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanSand, [(38, 132), (62, 126), (100, 123.4), (150, 123), (220, 123)])
            pen.box(ink.stone, 120, 124.4, 100, 2)
            for plank in stride(from: 122.0, to: 220, by: 6) { pen.box(ink.slope, plank, 126.4, 4.6, 1.4) }
            pen.coconut(103, base: 127, height: 44, lean: -5)
            pen.box(ink.pale, 100.8, 112, 4.2, 15)
            pen.box(ink.stone, 103.6, 112, 1.4, 15)
            for post in [64.0, 78.0, 92.0] {
                pen.box(ink.ridge, post - 1.2, 114.6, 2.4, 12.6)
                pen.box(ink.pale, post - 1.8, 113, 3.6, 2)
            }
            for post in [64.0, 78.0] { pen.line(ink.ridge, 0.9, [(post, 117), (post + 7, 120.6), (post + 14, 117)]) }
            pen.grove([(127, 126.6, 11), (184, 126.6, 12)])
            pen.blossoms(ink.roof, [(125, 123), (129, 121.4), (182, 122.6), (186.6, 121.6)], size: 2.2)
            pen.context.ground(ink)
        }

        static func pelican(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let beat = NativeCaribbeanPen.flap(travel), lift = -5 - 11 * beat
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(62 + 33 * travel, 64 - 20 * travel - beat, turn: -4)
            pen.wing(
                ink.caribbeanWood, tips: ink.caribbeanWood, reach: 0.6,
                NativeCaribbeanWing(front: (9, -2), back: (-1, -2), wrist: (13, lift * 0.86), tip: (0, lift * 1.5 - 2)))
            pen.shape(ink.caribbeanWood, [(-9, -1), (-18, -1.4), (-19, 1.4), (-16, 3), (-8, 3)])
            pen.shape(ink.deep, [(-9, 2.6), (-16, 4.4), (-15, 5.6), (-6, 4.6)])
            pen.blob(ink.caribbeanWood, [(-12, 0), (-4, -4), (6, -4), (11, -1), (7, 4.6), (-3, 5.4)])
            pen.blob(ink.ridge, [(-6, 2), (2, 1), (8, 1.4), (4, 4.6), (-2, 5)])
            pen.line(ink.pale, 3.6, [(8, 0), (13.4, -0.6), (13, -5.4), (15.4, -8)])
            pen.oval(ink.pale, 16, -8.4, 6.4, 5.4)
            pen.shape(ink.accent, [(17.6, -10), (20, -9.6), (37.4, -3.4), (36.4, -1.6), (18.4, -5.8)])
            pen.blob(ink.roof, [(18, -6), (26, -4.4), (34, -2.4), (26, 0.2), (19.4, -1.6)])
            pen.shape(ink.caribbeanSand, [(18.6, -8.2), (33, -3.6), (18.6, -6.6)])
            pen.shape(ink.accent, [(12.6, -10), (16, -11.6), (18, -10.6), (15, -9)])
            pen.oval(ink.deep, 16.8, -8.6, 1.4, 1.4)
            pen.wing(
                ink.caribbeanHide, tips: ink.deep, reach: 0.6,
                NativeCaribbeanWing(front: (7, -2), back: (-7, -1), wrist: (8, lift * 1.2), tip: (-10, lift * 2 - 2)))
        }
    }
#endif
