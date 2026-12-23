#if os(iOS)
    import SwiftUI

    enum NativePuertoRicoScene {
        static let walls = NativeCaribbeanPen.layer { pen, ink in
            pen.context.sun(CGPoint(x: 136, y: 58), radius: 17, ink)
            pen.shape(ink.slope, [(88, 132), (98, 88), (178, 76), (178, 132)])
            pen.shape(ink.mid, [(97.4, 91), (98, 88), (178, 76), (178, 79)])
            pen.shape(ink.stone, [(116, 85.4), (118, 74), (178, 66), (178, 76.2)])
            for left in [122.0, 131.0, 140.0, 149.0, 158.0] {
                pen.box(ink.ridge, left, 76.6 - (left - 122) * 0.14, 4, 5)
            }
            pen.sea(ink.mid, top: 113, from: 24)
            for (across, width) in [(94.0, 24.0), (118.0, 30.0)] { pen.oval(ink.pale, across, 113.4, width, 3.6) }
            pen.ripples([(54, 118, 14), (78, 122, 18)])
        }

        static let bastion = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.pale, [(134, 132), (150, 92), (186, 88), (190, 132)])
            pen.shape(ink.stone, [(186, 88), (220, 98), (220, 132), (190, 132)])
            pen.shape(ink.mid, [(148.8, 95), (150, 92), (186, 88), (186.2, 91)])
            pen.shape(ink.ridge, [(186.2, 91), (186, 88), (220, 98), (220, 101)])
            for (left, top, width) in [
                (152.0, 104.0, 12.0), (168.0, 110.0, 10.0), (147.0, 116.0, 14.0), (172.0, 122.0, 12.0),
            ] { pen.box(ink.haze, left, top, width, 1.4) }
            for (left, top, width) in [(196.0, 108.0, 12.0), (206.0, 118.0, 10.0)] {
                pen.box(ink.slope, left, top, width, 1.4)
            }
            pen.shape(ink.stone, [(169, 90), (203, 90), (196, 97), (189, 104), (183, 104), (176, 97)])
            pen.shape(ink.mid, [(189, 90), (203, 90), (196, 97), (189, 104)])
            pen.box(ink.pale, 172, 52, 28, 36)
            pen.box(ink.stone, 189, 52, 11, 36)
            pen.box(ink.haze, 168, 86.6, 36, 3.8)
            pen.box(ink.haze, 169, 49.6, 34, 3.6)
            pen.box(ink.mid, 169, 53.2, 34, 0.9)
            pen.context.dome(186, base: 49.8, width: 30, height: 17, ink.pale)
            pen.within(.box(191, 30, 20, 19.8)).context.dome(186, base: 49.8, width: 30, height: 17, ink.stone)
            pen.oval(ink.haze, 186, 31, 5.4, 5.4)
            pen.shape(ink.haze, [(185, 29), (186, 23), (187, 29)])
            for (left, width) in [(179.0, 4.0), (194.0, 3.0)] { pen.bar(ink.deep, left, 62, width, 14) }
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.leaf, [(64, 132), (88, 125), (118, 122), (150, 121), (184, 118), (220, 116)])
            pen.land(ink.caribbeanLeaf, [(96, 132), (132, 127), (176, 126), (220, 123)])
            pen.context.ground(ink)
        }

        static func kite(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let across = 74 + 40 * travel, level = 66 - 34 * travel
            let sway = 3 * sin((1 - travel) * 14)
            let sky = NativeCaribbeanPen(context: context, ink: ink)
            sky.line(ink.ridge, 0.7, [(across, level), (across + 4, (level + 122) / 2 + 12), (122, 123)])
            let pen = sky.moved(across, level, scale: 1.1, turn: 24 + sway * 2)
            pen.line(
                ink.roof, 1.2, [(0, 13), (3 + sway, 20), (-2, 27), (3 - sway, 34), (-1, 40)])
            for (side, drop) in [(3.0, 20.0), (-2.0, 27.0), (3.0, 34.0)] {
                pen.shape(
                    ink.accent,
                    [(side - 3, drop - 2), (side + 3, drop + 2), (side + 3, drop - 2), (side - 3, drop + 2)])
            }
            pen.shape(ink.accent, [(0, -13), (0, 0), (-9, -2)])
            pen.shape(ink.pale, [(0, -13), (9, -2), (0, 0)])
            pen.shape(ink.leaf, [(-9, -2), (0, 0), (0, 13)])
            pen.shape(ink.roof, [(9, -2), (0, 13), (0, 0)])
        }
    }

    enum NativeCaymanScene {
        static let trees = NativeCaribbeanPen.layer { canvas, ink in
            let pen = canvas.moved(0, -7)
            for (across, level, width) in [(122.0, 92.0, 34.0), (208.0, 86.0, 44.0), (196.0, 92.0, 30.0)] {
                pen.oval(ink.leaf, across, level, width, width * 0.72)
            }
            pen.context.palm(106, base: 100, height: 46, lean: -7, ink)
            pen.context.palm(214, base: 100, height: 60, lean: 3, ink)
        }

        static let house = NativeCaribbeanPen.layer { canvas, ink in
            let pen = canvas.moved(0, -7)
            pen.shape(ink.roof, [(126, 56), (144, 36), (182, 36), (200, 56)])
            pen.shape(ink.caribbeanCoral, [(168, 36), (182, 36), (200, 56), (180, 56)])
            pen.context.wall(CGRect(x: 134, y: 55, width: 58, height: 47), ink)
            for left in [139.0, 151.0, 169.0, 181.0] {
                for top in [58.4, 74.0, 90.0] { pen.box(ink.deep, left, top, 5, top > 80 ? 11 : 9) }
            }
            for top in [70.0, 86.0] {
                pen.box(ink.ridge, 127, top, 72, 2.4)
                pen.box(ink.ridge, 127, top - 6, 72, 1.1)
                for post in 0..<19 { pen.box(ink.ridge, 127 + Double(post) * 3.94, top - 6, 0.9, 6) }
            }
            for post in 0..<6 { pen.box(ink.ridge, 127 + Double(post) * 14.1, 56, 1.6, 47) }
            pen.land(
                ink.ridge,
                [(86, 132), (94, 112), (104, 106), (112, 103), (124, 101), (160, 101), (190, 102), (220, 99)])
            pen.box(ink.ridge, 86, 128, 134, 12)
        }

        static let reef = NativeCaribbeanPen.layer { pen, ink in
            iguana(pen.moved(100, 98.6, scale: 1.1))
            pen.sea(ink.caribbeanLagoon, top: 101, from: 16)
            for (across, width) in [(58.0, 26.0), (104.0, 34.0), (148.0, 28.0), (192.0, 34.0)] {
                pen.oval(ink.pale, across, 101.4, width, 1.8)
            }
            pen.land(ink.caribbeanSand, [(22, 132), (60, 126), (104, 125), (150, 126.6), (184, 124), (220, 124)])
            for (across, rise) in [(196.0, 9.0), (201.0, 12.0), (206.0, 8.0)] {
                pen.line(
                    ink.caribbeanCoral, 2.2,
                    [(201, 127), (across, 127 - rise * 0.5), (across + (across - 201) * 0.4, 127 - rise)])
            }
            pen.context.ground(ink)
        }

        private static func iguana(_ pen: NativeCaribbeanPen) {
            let skin = pen.ink.slope
            pen.line(skin, 2, [(-3, -2.6), (-10, -1.4), (-17, 2)])
            pen.blob(skin, [(-5, -1), (-2, -5), (4, -6.4), (7, -4), (3, -0.6)])
            pen.blob(skin, [(4, -6), (7, -10), (12, -9.4), (13.4, -7.4), (8, -4.6)])
            for step in 0..<4 {
                let across = -3 + Double(step) * 2.6
                pen.shape(
                    pen.ink.mid,
                    [
                        (across, -4 - Double(step) * 0.8), (across + 0.6, -7.6 - Double(step)),
                        (across + 2.4, -4.6 - Double(step) * 0.9),
                    ])
            }
            pen.wire(skin, 1.7, [(4, -3), (7, 0.6)])
            pen.wire(skin, 1.7, [(-2, -2), (-4, 1.4)])
            pen.box(pen.ink.deep, 9.4, -9, 1.3, 1.3)
        }

        static func stingray(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let wave = 2.4 * NativeCaribbeanPen.flap(travel)
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(72 + 92 * travel, 113 + sin((1 - travel) * 9), scale: 1.15)
            pen.oval(ink.stone, 0, 12, 28, 1.8)
            pen.line(ink.deep, 1.3, [(-12, 0), (-24, 1.6), (-36, -0.6)])
            pen.shape(ink.deep, [(-19, 0), (-23, -2.6), (-22, 1.4)])
            pen.blob(
                ink.deep, [(17, 0), (8, -4.4), (-4, -9 - wave), (-6, -4), (-14, 0), (-6, 3.4), (-4, 8 + wave), (8, 4)])
            pen.blob(ink.ridge, [(15, -0.4), (7, -3.4), (-3.4, -7.4 - wave), (-4.6, -3), (-12, 0), (0, 1)])
            for level in [-2.0, 1.8] { pen.oval(ink.pale, 10, level, 2.2, 1.8) }
        }
    }
#endif
