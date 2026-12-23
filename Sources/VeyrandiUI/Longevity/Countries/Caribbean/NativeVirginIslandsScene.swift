#if os(iOS)
    import SwiftUI

    enum NativeVirginIslandsScene {
        static let islands = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(54, 132), (76, 104), (96, 92), (112, 86), (130, 92), (150, 82), (180, 76), (220, 80)])
            pen.land(ink.slope, [(96, 132), (116, 106), (138, 94), (160, 84), (190, 68), (220, 62)])
        }

        static let mill = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.leaf, [(84, 132), (104, 116), (128, 108), (158, 102), (190, 96), (220, 94)])
            pen.box(ink.pale, 122, 62, 9, 48)
            pen.box(ink.stone, 127, 62, 4, 48)
            pen.shape(
                ink.stone, [(108, 112), (108, 84), (120, 82), (126, 88), (138, 86), (144, 80), (158, 82), (158, 108)])
            pen.shape(ink.pale, [(108, 112), (108, 84), (120, 82), (126, 88), (134, 87), (134, 112)])
            pen.context.arches(CGRect(x: 110, y: 91, width: 48, height: 18), count: 4, ink.ridge)
            for (left, top) in [(110.0, 87.0), (117.0, 85.4), (128.0, 91.0), (146.0, 84.6), (152.0, 87.0)] {
                pen.box(ink.caribbeanSand, left, top, 4, 1.8)
            }
            pen.shape(ink.pale, [(162, 104), (169, 46), (175, 43), (182, 45), (190, 41), (200, 46), (207, 104)])
            pen.shape(ink.stone, [(188, 104), (187, 43), (190, 41), (200, 46), (207, 104)])
            for (left, top, width) in [
                (170.0, 54.0, 6.0), (177.0, 60.0, 7.0), (168.0, 68.0, 7.0), (178.0, 50.0, 5.0), (166.0, 92.0, 7.0),
                (167.0, 82.0, 5.0),
            ] { pen.box(ink.caribbeanSand, left, top, width, 2) }
            for (left, top, width) in [(192.0, 56.0, 6.0), (194.0, 72.0, 7.0), (196.0, 88.0, 7.0)] {
                pen.box(ink.slope, left, top, width, 2)
            }
            pen.context.arches(CGRect(x: 173, y: 78, width: 16, height: 26), count: 1, ink.deep)
            pen.box(ink.deep, 178, 62, 6, 8)
            for (across, level, width) in [(196.0, 46.0, 10.0), (173.0, 46.0, 7.0)] {
                pen.oval(ink.leaf, across, level, width, 6)
            }
            for (across, width) in [(160.0, 20.0), (210.0, 26.0), (100.0, 20.0)] {
                pen.bush(across, across == 100 ? 120 : 108, width)
            }
        }

        static let bay = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.caribbeanSand, [(84, 122), (108, 117), (150, 113), (190, 114), (220, 110), (220, 122)])
            pen.sea(ink.caribbeanLagoon, top: 118, from: 16)
            pen.land(ink.ridge, [(176, 132), (188, 124), (204, 121), (220, 122)])
            pen.cactus(196, base: 124, height: 26)
            for (side, rise) in [(-9.0, 11.0), (-5.0, 16.0), (0.0, 18.0), (5.0, 15.0), (8.0, 10.0)] {
                pen.shape(ink.caribbeanLeaf, [(209, 128), (212 + side, 126 - rise), (213, 128)])
            }
            pen.ripples([(40, 122, 14), (84, 125, 20), (132, 121.6, 20), (150, 126, 14)])
            pen.context.ground(ink)
        }

        static func seaplane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let wake = 26 * max(0, travel - 0.86) / 0.14
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(62 + 32 * travel, 44 + 68 * travel, scale: 1.1, turn: 8 - 10 * travel)
            if wake > 2 { pen.bar(ink.pale, -4 - wake, 11, wake, 2) }
            pen.shape(ink.roof, [(-20, -4), (-25, -15), (-19, -15), (-12, -5)])
            pen.shape(ink.ridge, [(-25, -4.6), (-27, -6.6), (-15, -6.6), (-16, -4)])
            pen.blob(ink.pale, [(-23, -4), (-10, -6.4), (6, -7), (15, -5), (18, -1), (14, 2.6), (0, 3), (-12, 0.6)])
            pen.shape(ink.roof, [(-18, -2.4), (17, -1.4), (17.4, 0.4), (-10, 0)])
            for window in 0..<4 { pen.box(ink.deep, -8 + Double(window) * 4, -5, 2.6, 2.4) }
            pen.shape(ink.deep, [(8.4, -5.8), (12, -5), (14, -2.6), (8.4, -2.6)])
            pen.bar(ink.accent, -7, -10, 19, 2.8)
            pen.wire(ink.deep, 0.9, [(1, -1), (4, -8)])
            pen.box(ink.deep, 18, -7.4, 1.2, 13)
            pen.wire(ink.deep, 1.1, [(-6, 2), (-7, 8)])
            pen.wire(ink.deep, 1.1, [(8, 2), (9, 8)])
            pen.wire(ink.deep, 0.9, [(-6, 2), (9, 8)])
            pen.blob(ink.accent, [(-17, 8), (-4, 7.4), (13, 7.4), (21, 6), (15, 11), (-4, 11.4)])
        }
    }
#endif
