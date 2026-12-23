#if os(iOS)
    import SwiftUI

    enum NativeMartiniqueScene {
        static let coast = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.haze,
                [(46, 120), (62, 108), (76, 99), (90, 93), (102, 95), (116, 86), (132, 90), (160, 96), (220, 92)])
            let hills = Path.caribbeanLand([
                (58, 121), (72, 113), (88, 106), (102, 107), (118, 101), (140, 104), (190, 104), (208, 96), (220, 92),
            ])
            pen.fill(ink.leaf, hills)
            let slopes = pen.within(hills)
            slopes.shape(ink.caribbeanShade, [(100, 104), (112, 114), (108, 132), (220, 132), (220, 90), (150, 100)])
            slopes.shape(ink.caribbeanLeaf, [(66, 118), (86, 106), (92, 110), (80, 120)])
            for (across, level) in [(78.0, 115.0), (90.0, 112.0), (97.0, 116.0)] {
                pen.box(ink.pale, across - 2.4, level, 4.8, 3.6)
                pen.shape(ink.roof, [(across - 3.4, level), (across, level - 2.8), (across + 3.4, level)])
            }
        }

        private static let outline: [(Double, Double)] = [
            (100, 122), (103, 106), (107, 98), (109, 84), (116, 72), (119, 60), (128, 48), (135, 38), (147, 31),
            (160, 26),
            (172, 27), (184, 33), (193, 43), (199, 55), (206, 66), (209, 82), (215, 94), (219, 122),
        ]

        static let rock = NativeCaribbeanPen.layer { pen, ink in
            let shape = Path.polygon(outline)
            pen.fill(ink.mid, shape)
            let face = pen.within(shape)
            face.shape(
                ink.ridge, [(170, 20), (166, 44), (176, 60), (168, 78), (180, 96), (172, 124), (222, 124), (222, 20)])
            face.shape(
                ink.stone, [(96, 124), (100, 92), (122, 46), (138, 40), (130, 60), (134, 74), (122, 92), (126, 124)])
            face.shape(
                ink.haze, [(98, 122), (106, 96), (114, 74), (121, 62), (122, 74), (114, 90), (116, 106), (110, 122)])
            face.shape(
                ink.slope, [(138, 44), (148, 50), (144, 70), (152, 86), (146, 108), (138, 122), (128, 122), (136, 78)])
            face.shape(ink.slope, [(184, 60), (194, 72), (190, 88), (200, 104), (198, 120), (190, 108), (182, 86)])
            face.shape(ink.mid, [(202, 66), (210, 88), (206, 104), (212, 122), (222, 122), (222, 66)])
            for crack in cracks { face.shape(ink.ridge, crack) }
            for ledge in ledges {
                face.shape(ink.pale, ledge)
                face.shape(ink.stone, ledge.map { ($0.0 + 1, $0.1 + 2.4) })
            }
            crown(pen, face, ink)
            pen.shape(ink.deep, [(150, 122), (152, 110), (158, 105), (165, 109), (167, 122)])
            for stone in [
                [(94.0, 122.0), (97, 115), (103, 113), (109, 117), (111, 122)],
                [(176, 122), (180, 114), (188, 113), (194, 118), (196, 122)],
                [(204, 122), (208, 115), (216, 116), (220, 122)],
            ] { pen.boulder(stone) }
        }

        private static let cracks: [[(Double, Double)]] = [
            [(126, 66), (128.4, 66), (126, 90), (129, 108), (126.4, 108), (123.6, 90)],
            [(156, 56), (158.6, 56), (161, 78), (157, 98), (155, 98), (158, 78)],
        ]

        private static let ledges: [[(Double, Double)]] = [
            [(106, 104), (116, 101), (124, 104), (116, 106)], [(132, 98), (142, 95), (150, 98), (141, 100)],
            [(140, 74), (148, 72), (155, 75), (147, 77)], [(172, 90), (180, 87), (186, 91), (179, 93)],
        ]

        private static func crown(_ pen: NativeCaribbeanPen, _ face: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            face.shape(
                ink.leaf,
                [
                    (110, 66), (122, 58), (126, 64), (132, 54), (138, 60), (143, 50), (150, 56), (154, 47), (161, 53),
                    (167, 45), (172, 52), (180, 47), (184, 58), (192, 53), (198, 66), (206, 72), (212, 20), (110, 20),
                ])
            face.shape(
                ink.caribbeanShade,
                [(168, 20), (166, 38), (174, 44), (180, 40), (186, 50), (192, 46), (198, 60), (208, 70), (214, 20)])
            face.shape(
                ink.caribbeanLeaf, [(126, 52), (138, 38), (150, 32), (158, 32), (148, 38), (140, 46), (132, 52)])
            for (across, base, width) in [
                (133.0, 45.0, 12.0), (145.0, 38.0, 13.0), (158.0, 33.0, 14.0), (172.0, 34.0, 13.0), (184.0, 41.0, 12.0),
            ] { pen.foliage(across, base, width, width * 0.6) }
            for patch in [
                [(112.0, 88.0), (120, 83), (124, 87), (117, 92)], [(144, 64), (151, 60), (155, 64), (149, 68)],
                [(186, 78), (194, 74), (199, 80), (192, 84)], [(202, 98), (208, 94), (213, 99), (207, 103)],
            ] {
                face.blob(ink.caribbeanShade, patch)
                face.blob(ink.leaf, patch.map { ($0.0 - 1, $0.1 - 1.6) })
            }
        }

        static let sea = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 119, from: 18)
            pen.surf(90, 220, 120.6, height: 2.6)
            pen.swell(ink.slope, [(40, 123, 34), (100, 126, 44), (164, 125.4, 42)])
            pen.swell(ink.caribbeanMint, [(64, 126.8, 26), (142, 123.4, 26)])
            pen.ripples([(36, 126.6, 12), (118, 128, 14), (192, 128, 14)])
            pen.context.ground(ink)
        }

        static func yole(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink).moved(44 + 56 * travel, 125.4)
            let heel = 3.4 * sin(travel * 3 * .pi), belly = 1 + 0.6 * sin(travel * 6 * .pi)
            sea.surf(-34 - 8 * travel, -16, 1, height: 1.4)
            let pen = sea.moved(0, 0.6 * sin(travel * 6 * .pi), scale: 0.98, turn: -3 + heel)
            for (root, tip) in [(-13.0, -21.0), (-7.0, -14.0), (0.0, -6.0)] {
                pen.wire(ink.ridge, 1.2, [(root, -4), (tip, -13)])
            }
            let sail = Path { path in
                path.move(to: CGPoint(x: 8, y: -7))
                path.addLine(to: CGPoint(x: 8.6, y: -45))
                path.addQuadCurve(to: CGPoint(x: -18, y: -58), control: CGPoint(x: -4, y: -50))
                path.addQuadCurve(to: CGPoint(x: -24, y: -10), control: CGPoint(x: -17 - 2.4 * belly, y: -34))
                path.addQuadCurve(to: CGPoint(x: 8, y: -7), control: CGPoint(x: -8, y: -6 - belly))
            }
            pen.fill(ink.pale, sail)
            let cloth = pen.within(sail)
            cloth.shape(ink.accent, [(12, -36), (-28, -47), (-28, -66), (12, -56)])
            cloth.shape(ink.roof, [(12, -28), (-28, -37), (-28, -47), (12, -36)])
            cloth.shape(ink.stone, [(-30, -36), (-13, -33), (-15, -4), (-30, -4)])
            cloth.shape(ink.caribbeanCoral, [(-30, -47), (-12.6, -42.4), (-13, -33.6), (-30, -37)])
            cloth.wire(ink.ridge, 0.8, [(8, -10), (-18, -58)])
            pen.wire(ink.ridge, 1.8, [(8.4, -3), (8.8, -47)])
            pen.shape(ink.leaf, [(-25, -7), (-12, -5), (6, -4.6), (22, -8.4), (26, -9.6), (17, 0.6), (-19, 0.6)])
            pen.shape(
                ink.pale, [(-24.4, -5.6), (-10, -3.4), (6, -3), (23.4, -7.6), (21.8, -5.4), (6, -1.2), (-23, -3.4)])
            pen.shape(ink.caribbeanShade, [(-21.4, -1.6), (19, -1.8), (17, 0.6), (-19, 0.6)])
            pen.shape(ink.ridge, [(-24, -8), (-33, -1), (-31.6, 0.4), (-22, -5.6)])
            sea.surf(-20, 21, 1.8, height: 1.5)
        }
    }
#endif
