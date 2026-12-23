#if os(iOS)
    import SwiftUI

    enum NativeSaintMartinScene {
        static let fort = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(120, 118), (146, 98), (170, 86), (196, 82), (220, 88)])
            let hill = Path.caribbeanLand([
                (44, 132), (58, 112), (72, 92), (86, 74), (102, 64), (130, 61), (152, 66), (172, 82), (196, 98),
                (220, 106),
            ])
            pen.fill(ink.leaf, hill)
            pen.within(hill).shape(
                ink.caribbeanShade,
                [(126, 58), (120, 76), (136, 88), (128, 104), (140, 132), (220, 132), (220, 58)])
            walls(pen, ink)
            pen.grove([
                (66, 112, 20), (80, 100, 22), (76, 120, 24), (98, 90, 22), (100, 112, 26), (122, 82, 22),
                (124, 104, 26),
                (150, 84, 22), (152, 106, 26), (176, 100, 26),
            ])
            pen.line(ink.caribbeanSand, 2, [(104, 70), (110, 77), (98, 81), (90, 86)])
        }

        static let market = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.caribbeanSand, 92, 113, 128, 7)
            pen.coconut(206, base: 118, height: 72, lean: -7)
            pen.coconut(92, base: 118, height: 46, lean: -8)
            lamp(pen, ink, across: 158)
            stall(pen, ink, left: 102, stripe: ink.accent)
            stall(pen, ink, left: 130, stripe: ink.roof)
            stall(pen, ink, left: 164, stripe: ink.leaf)
            stall(pen, ink, left: 192, stripe: ink.accent)
        }

        static let quay = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 121, from: 22)
            pen.shape(ink.pale, [(86, 118), (220, 118), (220, 120), (83, 120)])
            pen.shape(ink.slope, [(83, 120), (220, 120), (220, 123), (79, 123)])
            for joint in stride(from: 92.0, to: 220, by: 9) { pen.box(ink.mid, joint, 120, 0.8, 3) }
            for bollard in [97.0, 126.0, 186.0, 214.0] {
                pen.box(ink.ridge, bollard - 1, 115.4, 2, 3)
                pen.bar(ink.ridge, bollard - 1.8, 114.4, 3.6, 1.6)
            }
            pen.swell(ink.slope, [(50, 126, 28), (112, 127, 34), (166, 126, 30)])
            pen.ripples([(56, 128, 12), (148, 125, 14), (196, 127.6, 12)])
            pen.context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink)
                .moved(58 + 70 * travel, 125.6 + 0.5 * sin(travel * 4 * .pi))
            sea.surf(-36 - 8 * travel, -16, 2.4, height: 1.6)
            let pen = sea.moved(0, 0, scale: 0.96, turn: -1.4 + 0.7 * sin(travel * 5 * .pi))
            pen.box(ink.stone, -21, -12.6, 32, 6.4)
            pen.shape(ink.pale, [(-22, -11.4), (14, -11.4), (19, -5.4), (-22, -5.4)])
            pen.shape(ink.deep, [(9.6, -10.4), (13.4, -10.4), (16.6, -6.8), (9.6, -6.8)])
            for left in stride(from: -19.0, to: 8, by: 4.6) { pen.box(ink.deep, left, -10, 3.4, 3) }
            pen.box(ink.pale, -20, -13.2, 32, 1.6)
            pen.shape(ink.pale, [(-3, -13.2), (-1, -18.4), (6, -18.4), (10, -13.2)])
            pen.shape(ink.deep, [(3, -17.2), (5.8, -17.2), (8.2, -14.2), (3, -14.2)])
            pen.box(ink.deep, -1, -17.2, 2.8, 3)
            pen.balusters(ink.stone, -19.4, -16.4, 15.4, 3.4)
            pen.box(ink.ridge, 0.6, -25, 0.9, 6.8)
            pen.bar(ink.ridge, -1.6, -23.4, 5.4, 1.1)
            pen.shape(ink.accent, [(-24, -5.8), (23.6, -5.8), (27, -7), (21, 1.8), (-22, 1.8)])
            pen.shape(ink.pale, [(-23.8, -4), (24, -4.2), (23.2, -2.8), (-23.4, -2.6)])
            pen.shape(ink.caribbeanCoral, [(-22.6, -0.6), (22, -0.8), (20.6, 1.8), (-22, 1.8)])
            sea.surf(-22, 24, 2.6, height: 1.5)
            sea.surf(17, 27 + 2 * sin(travel * 8 * .pi), 2, height: 2.2)
        }

        private static func walls(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let front = Path.polygon([
                (88, 72), (92, 48), (97, 47), (98, 51), (103, 50.4), (104, 46.4), (110, 45), (111, 49.4), (117, 48.6),
                (118, 43),
                (125, 42), (128, 70), (108, 74),
            ])
            pen.shape(ink.slope, [(112, 60), (113, 36), (120, 33), (126, 35), (132, 38), (134, 60)])
            pen.shape(ink.mid, [(124, 60), (124, 34.4), (132, 38), (134, 60)])
            pen.box(ink.deep, 116.6, 39, 3, 5)
            pen.fill(ink.stone, front)
            pen.within(front).stones(ink.pale, CGRect(x: 88, y: 46, width: 40, height: 28), course: 3.4, block: 5)
            let side = Path.polygon([
                (125, 42), (131, 43.4), (132, 48), (138, 49), (139, 45.6), (146, 47.4), (148, 53), (154, 55), (157, 53),
                (162, 74),
                (128, 72),
            ])
            pen.fill(ink.slope, side)
            pen.within(side).stones(ink.mid, CGRect(x: 126, y: 45, width: 36, height: 28), course: 3.4, block: 5)
            for (left, top) in [(99.0, 57.0), (114.0, 56.0)] { pen.box(ink.deep, left, top, 3.4, 3.4) }
            for (left, top) in [(133.0, 56.0), (146.0, 59.0)] { pen.box(ink.deep, left, top, 3, 3.4) }
        }

        private static func lamp(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, across: Double) {
            pen.box(ink.deep, across - 0.8, 84, 1.6, 35)
            pen.box(ink.deep, across - 2, 114, 4, 4)
            pen.box(ink.deep, across - 6, 87, 12, 1.1)
            for side in [-5.6, 0.0, 5.6] {
                let level = side == 0 ? 81.0 : 84.4
                pen.oval(ink.pale, across + side, level, 5.4, 5.4)
                pen.box(ink.deep, across + side - 1.4, level + 2.4, 2.8, 1)
            }
        }

        private static func stall(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, left: Double, stripe: Color) {
            pen.box(ink.ridge, left + 1, 98, 1.1, 20)
            pen.box(ink.ridge, left + 22.6, 98, 1.1, 20)
            pen.box(ink.deep, left + 2, 101, 20.6, 9)
            for (index, color) in [ink.caribbeanRose, ink.pale, ink.caribbeanMint, ink.caribbeanCoral].enumerated() {
                let hook = left + 3.4 + Double(index) * 4.8
                pen.shape(color, [(hook, 101.4), (hook + 3.6, 101.4), (hook + 4, 107.4), (hook - 0.4, 107.4)])
            }
            pen.box(ink.caribbeanSand, left + 0.6, 110, 23.6, 1.6)
            pen.shape(stripe, [(left + 1.4, 111.6), (left + 23.4, 111.6), (left + 22.6, 118), (left + 2.2, 118)])
            for (index, color) in [ink.accent, ink.leaf, ink.roof, ink.accent, ink.caribbeanLeaf].enumerated() {
                pen.oval(color, left + 3.8 + Double(index) * 4.2, 109, 3.8, 3)
            }
            for band in 0..<6 {
                let top = left + 2.6 + Double(band) * 3.2, foot = left - 1.6 + Double(band) * 4.6
                let color = band.isMultiple(of: 2) ? stripe : ink.pale
                pen.shape(color, [(top, 91), (top + 3.2, 91), (foot + 4.6, 99), (foot, 99)])
                pen.oval(color, foot + 2.3, 99, 4.6, 3)
            }
        }
    }
#endif
