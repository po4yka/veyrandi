#if os(iOS)
    import SwiftUI

    enum NativeGuadeloupeScene {
        static let volcano = NativeCaribbeanPen.layer { pen, ink in
            for (across, level, width) in [(118.0, 55.0, 14.0), (111.0, 48.0, 18.0), (102.0, 42.0, 14.0)] {
                pen.oval(ink.haze, across, level, width, width * 0.7)
            }
            let dome = Path.polygon([
                (38, 132), (62, 116), (84, 100), (98, 80), (106, 66), (114, 62), (119, 65), (126, 60), (134, 65),
                (142, 78), (158, 94), (184, 106), (220, 110), (220, 132),
            ])
            pen.fill(ink.slope, dome)
            pen.within(dome).shape(
                ink.mid, [(126, 58), (124, 76), (134, 90), (128, 108), (136, 132), (220, 132), (220, 58)])
            pen.within(dome).land(
                ink.leaf, [(38, 128), (66, 116), (88, 108), (104, 98), (118, 106), (136, 100), (160, 106), (220, 112)])
        }

        static let mill = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanLeaf, [(78, 132), (112, 121), (150, 116), (190, 114), (220, 114)])
            pen.tower(ink.pale, ink.stone, CGRect(x: 164, y: 66, width: 40, height: 58), taper: 6)
            for (left, top, width) in [
                (172.0, 78.0, 7.0), (171.0, 98.0, 8.0), (178.0, 88.0, 6.0), (169.0, 112.0, 7.0),
            ] {
                pen.box(ink.stone, left, top, width, 1.6)
            }
            pen.context.arches(CGRect(x: 176, y: 102, width: 14, height: 22), count: 1, ink.deep)
            pen.box(ink.deep, 181, 80, 5, 7)
            pen.shape(ink.roof, [(167, 67), (177, 48), (191, 48), (201, 67)])
            pen.shape(ink.caribbeanCoral, [(186, 48), (191, 48), (201, 67), (188, 67)])
            for sail in 0..<4 {
                let arm = pen.moved(180, 56, turn: Double(sail) * 90 + 24)
                arm.wire(ink.deep, 1.7, [(0, 0), (0, -40)])
                arm.shape(ink.pale, [(1.2, -10), (10, -10), (10, -39), (1.2, -39)])
                for rung in 0..<5 { arm.box(ink.ridge, 0, -39.6 + Double(rung) * 7.3, 10.6, 0.9) }
                arm.box(ink.ridge, 9.8, -39.6, 0.9, 30)
            }
            pen.oval(ink.accent, 180, 56, 6, 6)
        }

        static let field = NativeCaribbeanPen.layer { pen, ink in
            for index in 0..<20 where !(9...16).contains(index) {
                let across = 72 + Double(index) * 7.8, rise = 17 + Double((index * 5) % 7)
                pen.shape(
                    ink.caribbeanLeaf,
                    [(across - 1.4, 130), (across - 1, 130 - rise), (across + 1, 130 - rise), (across + 1.4, 130)])
                for (side, lift) in [(-7.0, 2.0), (6.6, 4.0), (-4.0, 8.0), (4.4, 9.0)] {
                    pen.shape(
                        ink.leaf,
                        [(across - 1.2, 132 - rise), (across + side, 130 - rise - lift), (across + 1.2, 134 - rise)])
                }
            }
            pen.context.ground(ink)
        }

        static func cart(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(42 + 66 * travel, 129)
            let step = 2 * sin((1 - travel) * 9 * .pi + 0.9)
            for stalk in 0..<7 {
                let level = -14 - Double(stalk) * 1.7
                pen.wire(
                    stalk % 2 == 0 ? ink.caribbeanLeaf : ink.leaf, 1.8,
                    [(-5 + Double(stalk % 3), level), (25 - Double(stalk % 2) * 2, level - 1)])
            }
            pen.box(ink.accent, 0, -13, 24, 4)
            for post in [1.0, 11.0, 21.6] { pen.box(ink.accent, post, -24, 1.5, 12) }
            pen.wire(ink.deep, 1.5, [(22, -10.4), (52, -15)])
            let wheel = Path(ellipseIn: CGRect(x: 4.4, y: -14.6, width: 14.6, height: 14.6))
            pen.context.stroke(wheel, with: .color(ink.deep), lineWidth: 1.8)
            for spoke in 0..<4 {
                let angle = Double(spoke) * .pi / 4 + travel * 9, across = cos(angle) * 7, level = sin(angle) * 7
                pen.wire(ink.deep, 0.9, [(11.7 - across, -7.3 - level), (11.7 + across, -7.3 + level)])
            }
            ox(pen.moved(46, 0), step, ink.stone)
            ox(pen.moved(42, 0.4), -step, ink.pale)
        }

        private static func ox(_ pen: NativeCaribbeanPen, _ step: Double, _ coat: Color) {
            for (hip, side) in [(-8.0, 1.0), (-5.6, -1.0), (5.0, -1.0), (7.4, 1.0)] {
                pen.wire(coat, 2.1, [(hip, -8), (hip + side * step, -0.8)])
            }
            pen.blob(coat, [(-11, -12), (-8, -17), (2, -17), (5, -20), (9, -17), (10, -10), (4, -6.4), (-8, -7.4)])
            pen.blob(coat, [(8, -16), (13, -18), (17, -15), (19.4, -10.4), (16.6, -9.2), (13, -11), (9, -10)])
            pen.line(pen.ink.deep, 1.3, [(13, -17.4), (12.4, -21), (15.6, -23)])
            pen.box(pen.ink.deep, 14.6, -14.8, 1.4, 1.4)
            pen.box(pen.ink.deep, 17.6, -11.4, 1.6, 1.6)
            pen.line(coat, 1.2, [(-10.6, -13), (-13, -10), (-12.6, -5)])
            pen.wire(pen.ink.ridge, 1.8, [(6, -20), (10, -15)])
        }
    }

    enum NativeBarbadosScene {
        static let coast = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.slope, [(62, 132), (92, 104), (118, 88), (146, 76), (176, 58), (196, 52), (220, 58)])
            pen.land(ink.leaf, [(92, 132), (120, 110), (148, 96), (180, 84), (220, 78)])
            pen.context.palm(216, base: 112, height: 66, lean: -5, ink)
        }

        static let cottage = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.caribbeanRose, 190, 88, 30, 28)
            pen.shape(ink.ridge, [(183, 89), (196, 74), (220, 74), (220, 89)])
            pen.box(ink.caribbeanRose, 168, 86, 32, 30)
            pen.shape(ink.ridge, [(164, 88), (184, 62), (204, 88)])
            pen.shape(ink.caribbeanRose, [(169, 87), (184, 67.6), (199, 87)])
            pen.box(ink.pale, 181.4, 74, 5.2, 6)
            pen.box(ink.pale, 166, 86, 36, 2)
            for board in 0..<4 { pen.box(ink.haze, 168, 92 + Double(board) * 6, 52, 0.7) }
            for left in [170.4, 190.6, 206.0] {
                pen.box(ink.pale, left - 1, 92, 8.6, 13)
                for slat in 0..<4 { pen.box(ink.ridge, left, 93 + Double(slat) * 3, 6.6, 2) }
            }
            pen.shape(ink.pale, [(178.6, 93), (184, 88.6), (189.4, 93)])
            pen.box(ink.pale, 180, 92.6, 8, 23)
            pen.box(ink.accent, 181, 94, 6, 21)
            for left in [168.0, 178.0, 191.0, 202.0, 213.0] { pen.box(ink.stone, left, 115, 7, 4) }
            pen.shape(ink.caribbeanSand, [(134, 132), (148, 121), (166, 118.4), (220, 118), (220, 132)])
        }

        static let surf = NativeCaribbeanPen.layer { pen, ink in
            let rock = Path.caribbeanCurve(
                [
                    (90, 92), (92, 78), (102, 68), (116, 65), (130, 69), (140, 79), (142, 90), (134, 96), (129, 104),
                    (132, 118), (106, 118), (108, 104), (100, 97),
                ], closed: true)
            pen.fill(ink.stone, rock)
            pen.within(rock).shape(
                ink.mid, [(118, 60), (122, 76), (116, 88), (124, 100), (118, 122), (146, 122), (146, 60)])
            pen.within(rock).shape(
                ink.ridge, [(98, 95), (118, 98), (140, 92), (128, 106), (130, 122), (104, 122), (108, 106)])
            pen.within(rock).shape(ink.pale, [(92, 88), (96, 76), (108, 70), (106, 80), (100, 90)])
            for (across, level, width) in [(108.0, 67.0, 16.0), (120.0, 65.0, 18.0), (131.0, 70.0, 12.0)] {
                pen.oval(ink.leaf, across, level, width, 6)
            }
            pen.sea(ink.mid, top: 116, from: 18)
            pen.shape(ink.caribbeanSand, [(166, 132), (182, 121), (220, 114), (220, 132)])
            for (left, top, width) in [
                (56.0, 115.0, 40.0), (92.0, 113.0, 52.0), (138.0, 118.0, 34.0), (74.0, 122.0, 46.0),
            ] {
                pen.bar(ink.pale, left, top, width, 2.6)
            }
            pen.ripples([(40, 125, 14), (128, 125, 18)])
            pen.context.ground(ink)
        }

        static func flyingFish(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let phase = Double.pi * (0.14 + 0.5 * travel)
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(50 + 84 * travel, 108 - 62 * sin(phase), scale: 1.1, turn: -40 * cos(phase))
            pen.shape(ink.slope, [(4, -2), (-2, -16), (-10, -19), (-5, -2)])
            pen.blob(ink.ridge, [(-14, 0), (-4, -3.6), (8, -3.6), (14, 0), (8, 3), (-4, 2.6)])
            pen.blob(ink.pale, [(-10, 1), (2, 0.6), (13, 0.8), (7, 3), (-4, 2.6)])
            pen.shape(ink.ridge, [(-12, 0), (-21, -6), (-17.6, 0), (-23, 8), (-12, 1.4)])
            pen.shape(ink.accent, [(5, 0), (0, -12), (-11, -17), (-9, -9), (-4, 0.4)])
            pen.shape(ink.pale, [(2.4, -1.4), (-1, -10), (-8.6, -14.6), (-3, -4)])
            pen.shape(ink.accent, [(-4, 1.6), (-10, 6.4), (-9, 1.4)])
            pen.oval(ink.pale, 9.4, -1.2, 3, 3)
            pen.oval(ink.deep, 9.8, -1.2, 1.5, 1.5)
        }
    }
#endif
