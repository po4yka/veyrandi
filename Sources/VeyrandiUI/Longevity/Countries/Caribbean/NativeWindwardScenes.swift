#if os(iOS)
    import SwiftUI

    enum NativeSaintVincentScene {
        static let volcano = NativeCaribbeanPen.layer { pen, ink in
            let cone = Path.polygon([
                (38, 132), (66, 115), (92, 92), (114, 62), (132, 33), (140, 27), (147, 31), (158, 28), (167, 32),
                (176, 26), (186, 36), (202, 60), (220, 76), (220, 132),
            ])
            pen.fill(ink.slope, cone)
            pen.within(cone).shape(
                ink.mid, [(176, 24), (170, 46), (182, 62), (172, 84), (180, 132), (220, 132), (220, 24)])
            pen.within(cone).shape(
                ink.haze, [(132, 33), (140, 27), (147, 31), (142, 44), (126, 66), (112, 82), (122, 58)])
            pen.within(cone).shape(ink.mid, [(158, 28), (167, 32), (160, 50), (150, 70), (154, 50)])
            pen.land(ink.leaf, [(50, 132), (78, 116), (104, 104), (134, 98), (170, 96), (220, 92)])
        }

        static let arcades = NativeCaribbeanPen.layer { pen, ink in
            for (left, width, top, wall) in [
                (96.0, 36.0, 84.0, ink.caribbeanSand), (133.0, 48.0, 78.0, ink.caribbeanRose),
                (182.0, 40.0, 84.0, ink.pale),
            ] {
                pen.box(wall, left, top, width, 22)
                pen.context.hip(CGRect(x: left, y: top, width: width, height: 10), height: 11, ink.roof)
                pen.box(ink.pale, left - 1, top - 0.6, width + 2, 2)
                let bays = Int(width / 11), step = width / Double(bays)
                for bay in 0..<bays {
                    let across = left + step * (Double(bay) + 0.5)
                    pen.box(ink.leaf, across - 4.2, top + 5, 8.4, 10)
                    pen.box(ink.deep, across - 2.2, top + 5, 4.4, 10)
                }
                pen.box(ink.stone, left, 100, width, 19)
                pen.box(ink.pale, left, 99, width, 2)
                pen.context.arches(CGRect(x: left, y: 103, width: width, height: 16), count: bays, ink.deep)
            }
            for (across, top) in [(120.0, 73.0), (157.0, 67.0)] {
                pen.box(ink.pale, across - 4, top, 8, 7)
                pen.box(ink.deep, across - 2, top + 1.6, 4, 5)
                pen.context.gable(CGRect(x: across - 3, y: top, width: 6, height: 7), height: 4.6, ink.ridge)
            }
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.ridge, [(76, 123), (82, 118.4), (220, 118.4), (220, 123)])
            pen.shape(ink.stone, [(80.6, 119.8), (82, 118.4), (220, 118.4), (220, 119.8)])
            pen.context.palm(86, base: 120, height: 50, lean: -7, ink)
            pen.sea(ink.mid, top: 121, from: 18)
            pen.ripples([(42, 125, 14), (108, 124, 20), (156, 126, 14), (196, 124, 16)])
            pen.context.ground(ink)
        }

        static func whaleboat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(46 + 108 * travel, 127.6, turn: -2 + 2 * sin((1 - travel) * 9))
            pen.shape(ink.pale, [(17, -34), (17, -9), (0, -9), (1.4, -31)])
            pen.shape(ink.haze, [(17, -22), (17, -9), (0, -9), (0.8, -20)])
            pen.shape(ink.stone, [(19.4, -29), (31, -9), (19.4, -9)])
            pen.wire(ink.deep, 1.2, [(18.2, -5), (18.2, -35)])
            pen.wire(ink.deep, 0.9, [(17.6, -11), (1.4, -31)])
            pen.blob(
                ink.accent, [(-6, -10), (0, -7.6), (14, -6.6), (28, -7.6), (35, -10.4), (30, -2), (16, 0.6), (0, -1.6)])
            pen.line(ink.pale, 1.1, [(-3, -7), (6, -4.8), (16, -4.2), (26, -4.8), (32, -7)])
        }
    }

    enum NativeDominicaScene {
        static let gorge = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.slope,
                [
                    (62, 132), (82, 104), (102, 72), (120, 44), (132, 32), (146, 40), (160, 30), (178, 18), (196, 26),
                    (220, 22),
                ])
            pen.land(ink.mid, [(94, 132), (112, 84), (126, 60), (142, 52), (160, 48), (184, 40), (220, 44)])
            pen.shape(ink.ridge, [(122, 68), (146, 62), (158, 50), (188, 48), (200, 124), (112, 124)])
            pen.shape(ink.mid, [(150, 64), (160, 54), (164, 90), (156, 118), (148, 96)])
        }

        static let falls = NativeCaribbeanPen.layer { pen, ink in
            for (left, width, top, base) in [(166.0, 13.0, 50.0, 116.0), (131.0, 17.0, 70.0, 118.0)] {
                pen.shape(
                    ink.pale,
                    [
                        (left + 1, top), (left + width - 2, top - 1), (left + width, base * 0.6 + top * 0.4),
                        (left + width + 3, base), (left - 3, base), (left - 1, base * 0.5 + top * 0.5),
                    ])
                for (part, start, end) in [(0.26, 0.12, 0.62), (0.56, 0.3, 0.9), (0.8, 0.06, 0.48)] {
                    let drop = base - top
                    pen.bar(ink.slope, left + width * part, top + drop * start, 1.5, drop * (end - start))
                }
            }
            pen.land(
                ink.caribbeanShade,
                [(66, 132), (84, 108), (100, 82), (112, 68), (122, 66), (128, 78), (130, 100), (126, 124)])
            pen.land(ink.caribbeanShade, [(182, 124), (184, 84), (188, 54), (200, 42), (220, 40)])
            pen.land(ink.caribbeanShade, [(148, 124), (152, 98), (157, 82), (161, 90), (164, 112), (164, 124)])
            for (across, level, size) in [
                (92.0, 100.0, 22.0), (106.0, 84.0, 20.0), (118.0, 74.0, 16.0), (118.0, 100.0, 20.0),
                (200.0, 58.0, 24.0),
                (214.0, 48.0, 22.0), (194.0, 80.0, 18.0), (212.0, 84.0, 28.0),
            ] { pen.oval(ink.leaf, across, level, size, size * 0.76) }
        }

        static let forest = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.mid, [(52, 132), (84, 123), (116, 117), (150, 115), (190, 117), (220, 122)])
            for (across, level, width) in [(140.0, 117.0, 32.0), (172.0, 116.0, 30.0)] {
                pen.oval(ink.pale, across, level, width, 6)
                pen.oval(ink.haze, across + 7, level + 2, width * 0.7, 5)
            }
            for (across, level, width) in [
                (110.0, 124.0, 20.0), (156.0, 124.0, 18.0), (126.0, 128.0, 14.0), (188.0, 125.0, 20.0),
            ] {
                pen.oval(ink.stone, across, level, width, width * 0.6)
                pen.oval(ink.pale, across - width * 0.14, level - width * 0.12, width * 0.5, width * 0.22)
            }
            for (across, height, lean) in [(84.0, 42.0, -4.0), (208.0, 48.0, 3.0)] {
                pen.shape(
                    ink.deep,
                    [
                        (across - 2.4, 130), (across + lean - 1.4, 130 - height), (across + lean + 1.4, 130 - height),
                        (across + 2.4, 130),
                    ])
                pen.fronds(across + lean, 130 - height, reach: 21, color: ink.caribbeanLeaf)
                pen.within(.box(across - 30, 60, 60, 70)).moved(across + lean, 131 - height, scale: 0.6).fronds(
                    0, 0, reach: 21, color: ink.caribbeanLeaf)
            }
            pen.bush(70, 131, 24)
            pen.context.ground(ink)
        }

        static func parrot(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(62 + 42 * travel, 66 - 30 * travel, scale: 1.1, turn: -12)
            let lift = 5 + 8 * NativeCaribbeanPen.flap(travel)
            pen.shape(ink.caribbeanShade, [(4, -2), (4, -5 - lift), (-3, -8 - lift), (-6, -2)])
            pen.shape(ink.roof, [(-8, -2), (-19, -1), (-20, 3), (-8, 3.4)])
            pen.shape(ink.leaf, [(-6, -2.6), (-16, -1.6), (-16.6, 1.4), (-6, 3)])
            pen.blob(ink.ridge, [(-9, 0), (-1, -4.4), (8, -5), (10, 0), (4, 4.6), (-5, 4)])
            pen.oval(ink.mid, 9.4, -3.6, 9.4, 9)
            pen.blob(ink.stone, [(12, -6), (16.6, -4.6), (16.4, 0.4), (14.4, -1), (12.4, -1)])
            pen.oval(ink.accent, 10.6, -4.8, 2.4, 2.4)
            pen.blob(ink.leaf, [(5, -2), (0, -9 - lift), (-9, -12 - lift), (-14, -8 - lift * 0.7), (-9, -1)])
            pen.shape(
                ink.roof, [(-1, -5 - lift * 0.5), (-5, -7 - lift * 0.6), (-8, -4 - lift * 0.4), (-4, -3 - lift * 0.3)])
            pen.shape(
                ink.ridge,
                [(-6, -10.4 - lift * 0.9), (-10, -11.8 - lift), (-14, -8 - lift * 0.7), (-9.6, -7 - lift * 0.6)])
        }
    }
#endif
