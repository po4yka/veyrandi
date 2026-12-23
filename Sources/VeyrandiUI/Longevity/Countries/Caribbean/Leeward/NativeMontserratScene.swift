#if os(iOS)
    import SwiftUI

    enum NativeMontserratScene {
        static let volcano = NativeCaribbeanPen.layer { pen, ink in
            let mount = Path.polygon([
                (52, 132), (70, 118), (88, 106), (101, 92), (113, 82), (120, 70), (129, 65), (137, 54), (143, 57),
                (147, 49),
                (153, 43), (162, 40), (170, 43), (175, 50), (180, 48), (186, 60), (195, 66), (203, 80), (213, 90),
                (220, 98),
                (220, 132),
            ])
            pen.fill(ink.mid, mount)
            let face = pen.within(mount)
            face.shape(
                ink.ridge, [(174, 44), (178, 66), (188, 78), (184, 96), (196, 110), (194, 132), (222, 132), (222, 44)])
            face.shape(
                ink.slope, [(50, 132), (92, 98), (120, 68), (138, 52), (134, 72), (118, 88), (112, 104), (92, 132)])
            for gully in gullies { face.shape(ink.ridge, gully) }
            for fall in falls { face.shape(ink.stone, fall) }
            face.shape(
                ink.pale,
                [(147, 66), (156, 62), (152, 80), (142, 96), (126, 112), (112, 124), (100, 126), (122, 106), (138, 86)])
            face.shape(
                ink.pale, [(172, 66), (177, 66), (184, 86), (196, 104), (204, 122), (194, 118), (182, 98), (174, 82)])
            dome(pen, ink)
        }

        private static let gullies: [[(Double, Double)]] = [
            [(126, 72), (129, 72), (120, 90), (104, 108), (92, 120), (108, 100), (118, 86)],
            [(138, 68), (141, 68), (134, 86), (118, 102), (108, 108), (126, 90)],
            [(160, 74), (163, 74), (164, 92), (172, 110), (170, 122), (160, 104)],
            [(188, 74), (190, 74), (198, 92), (210, 106), (208, 110), (194, 94)],
        ]

        private static let falls: [[(Double, Double)]] = [
            [(143, 66), (159, 60), (157, 82), (148, 100), (132, 116), (116, 128), (92, 130), (120, 106), (136, 84)],
            [(169, 64), (179, 64), (188, 86), (200, 104), (208, 124), (190, 120), (178, 98), (170, 82)],
            [(110, 94), (114, 90), (104, 106), (86, 120), (78, 122), (96, 106)],
        ]

        private static func dome(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let lobe = Path.polygon([
                (142, 66), (144, 55), (149, 47), (152, 49), (155, 41), (160, 37), (163, 41), (168, 39), (172, 46),
                (175, 47),
                (179, 57), (180, 66), (168, 70), (152, 70),
            ])
            pen.fill(ink.slope, lobe)
            let crust = pen.within(lobe)
            crust.shape(ink.mid, [(164, 34), (160, 52), (166, 60), (162, 74), (184, 74), (184, 34)])
            crust.shape(ink.stone, [(144, 64), (147, 53), (151, 50), (150, 60), (146, 68)])
            for (across, top) in [(153.0, 48.0), (158.0, 44.0), (167.0, 48.0), (173.0, 54.0)] {
                crust.shape(
                    ink.ridge, [(across, top), (across + 2, top + 1), (across + 1, top + 16), (across - 1.4, top + 17)])
            }
            crust.shape(ink.roof, [(158, 52), (162, 49), (165, 53), (163, 60), (159, 62), (160, 57)])
            crust.shape(ink.accent, [(160, 53), (162.4, 51.4), (163, 55), (161, 58)])
        }

        static func steam(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
            let puffs = (0..<13).map { index -> (Double, CGPoint, Double) in
                let age = (Double(index) / 13 + travel * 1.4).truncatingRemainder(dividingBy: 1)
                let reach = age * (0.62 + 0.38 * travel)
                let sway = [-3.4, 2.6, -0.6, 4.2, -4.6][index % 5] * age * 1.5
                let bulk = [1.12, 0.74, 1.0, 0.62, 0.9][index % 5]
                let size = 25 * bulk * sqrt(age) * min(1, (1 - age) * 5) + 1
                return (age, CGPoint(x: 160 - 74 * reach, y: 40 - 22 * reach + sway), size)
            }.sorted { $0.0 > $1.0 }
            for (_, spot, size) in puffs { pen.oval(ink.stone, spot.x + 0.6, spot.y + size * 0.13, size, size * 0.76) }
            for (_, spot, size) in puffs { pen.oval(ink.haze, spot.x, spot.y - size * 0.04, size * 0.96, size * 0.7) }
            for (_, spot, size) in puffs where size > 6 {
                pen.oval(ink.pale, spot.x - size * 0.1, spot.y - size * 0.2, size * 0.5, size * 0.26)
            }
        }

        static let valley = NativeCaribbeanPen.layer { pen, ink in
            let hills = Path.caribbeanLand([
                (60, 132), (76, 121), (94, 114), (112, 112), (130, 106), (150, 108), (170, 102), (190, 100), (220, 90),
            ])
            pen.fill(ink.leaf, hills)
            pen.within(hills).shape(
                ink.caribbeanShade,
                [(126, 102), (138, 114), (130, 132), (220, 132), (220, 86), (176, 98), (168, 110), (150, 104)])
            pen.grove([
                (92, 122, 20), (108, 118, 20), (128, 112, 20), (150, 113, 22), (172, 107, 22), (192, 104, 22),
                (213, 98, 24),
            ])
            pen.shape(ink.caribbeanLeaf, [(100, 132), (124, 121), (170, 116), (220, 112), (220, 132)])
            pen.line(ink.caribbeanSand, 2.2, [(120, 130), (138, 124.6), (160, 126), (180, 121), (204, 120)])
        }

        static let hamlet = NativeCaribbeanPen.layer { pen, ink in
            cottage(pen.moved(132, 122), ink, ink.caribbeanSand, ink.roof)
            cottage(pen.moved(154, 121), ink, ink.pale, ink.mid)
            cottage(pen.moved(175, 117.6), ink, ink.caribbeanRose, ink.roof)
            pen.grove([(143, 126, 10), (166, 124, 11), (187, 121, 14)])
            pen.shape(ink.caribbeanShade, [(64, 132), (84, 126), (112, 129), (128, 132)])
            pen.shape(ink.caribbeanShade, [(174, 132), (190, 124), (220, 120), (220, 132)])
            heliconia(pen.moved(97, 130.4, scale: 0.86), ink)
            heliconia(pen.moved(203, 130.4, scale: 1.2), ink)
            oriole(pen.moved(200.4, 77.6, scale: 1.3), ink)
            pen.context.ground(ink)
        }

        private static func cottage(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ wall: Color, _ roof: Color) {
            pen.box(ink.slope, -7, -1.4, 14, 2.4)
            pen.box(wall, -7, -9, 14, 8)
            pen.shape(roof, [(-8.8, -8.8), (-4.6, -14.4), (4.6, -14.4), (8.8, -8.8)])
            pen.box(ink.pale, -8.8, -9.2, 17.6, 0.9)
            pen.boxes(ink.leaf, [-5.8, 2.6], CGRect(x: 0, y: -7.2, width: 3.4, height: 3.6))
            pen.boxes(ink.deep, [-4.9, 3.5], CGRect(x: 0, y: -7.2, width: 1.6, height: 3.6))
            pen.box(ink.ridge, -1.1, -7, 2.4, 6)
        }

        private static func heliconia(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            for (color, vein, tip) in [
                (ink.caribbeanShade, ink.leaf, (-17.0, -27.0)), (ink.caribbeanShade, ink.leaf, (17.0, -29.0)),
                (ink.leaf, ink.caribbeanLeaf, (-10.0, -36.0)), (ink.leaf, ink.caribbeanLeaf, (12.0, -20.0)),
                (ink.leaf, ink.caribbeanLeaf, (-14.0, -14.0)),
            ] {
                let side = tip.0 > 0 ? 1.0 : -1.0
                pen.blob(
                    color,
                    [
                        (0, 0), (tip.0 * 0.4 - side * 3, tip.1 * 0.6), tip, (tip.0 * 0.86 + side * 2, tip.1 * 0.5),
                        (tip.0 * 0.4 + side, tip.1 * 0.1),
                    ])
                pen.wire(vein, 0.9, [(0, -1), (tip.0 * 0.62, tip.1 * 0.52), (tip.0 * 0.94, tip.1 * 0.9)])
            }
            pen.line(ink.caribbeanLeaf, 1.8, [(0, 0), (1, -20), (-0.6, -40)])
            for (step, side) in [(0.0, 1.0), (1.0, -1.0), (2.0, 1.0), (3.0, -1.0), (4.0, 1.0)] {
                let base = -20 - step * 4.6, reach = 9.4 - step * 1.1
                pen.shape(
                    ink.roof,
                    [(-side, base + 2.4), (side * reach, base - 4.6), (side * 1.4, base - 3), (-side, base - 2)])
                pen.shape(
                    ink.accent, [(side * 1.4, base - 3), (side * reach, base - 4.6), (side * reach * 0.6, base - 1.8)])
            }
        }

        private static func oriole(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.deep, [(-3, -1), (-11.4, 6), (-9.2, 7.6), (-1, 2.4)])
            pen.blob(ink.accent, [(-5, 2.8), (-2, -2.4), (4.4, -4), (5.6, 0), (2.4, 4), (-2, 5)])
            pen.blob(ink.deep, [(-7, 3), (-4.4, -1.8), (0.6, -4), (0.4, -0.6), (-3, 2.6)])
            pen.blob(ink.deep, [(0.6, -3.6), (2.6, -7.4), (6.8, -7), (7, -3.4), (4, -1.6)])
            pen.shape(ink.slope, [(6.6, -6.2), (11, -4.4), (6.8, -4)])
            pen.oval(ink.pale, 5, -5.4, 1.3, 1.3)
        }
    }
#endif
