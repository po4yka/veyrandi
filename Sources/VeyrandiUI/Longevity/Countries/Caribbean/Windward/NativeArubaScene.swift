#if os(iOS)
    import SwiftUI

    enum NativeArubaScene {
        static let hill = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(66, 132), (88, 120), (112, 111), (150, 106), (220, 104)])
            let cone = Path.caribbeanLand([
                (74, 131), (90, 118), (106, 104), (118, 86), (127, 71), (134, 64), (140, 64), (148, 72), (158, 88),
                (172, 103), (190, 111),
            ])
            pen.fill(ink.slope, cone)
            let face = pen.within(cone)
            face.shape(ink.mid, [(136, 60), (141, 76), (135, 88), (146, 102), (142, 132), (200, 132), (200, 60)])
            face.shape(ink.stone, [(126, 68), (134, 60), (136, 66), (130, 78), (122, 86)])
            face.wire(ink.pale, 1, [(118, 112), (124, 96), (129, 82), (136, 66)])
            for (across, level) in [
                (112.0, 102.0), (120.0, 104.0), (131.0, 96.0), (138.0, 84.0), (146.0, 92.0), (152.0, 102.0),
                (134.0, 106.0),
                (160.0, 106.0), (128.0, 88.0), (145.0, 78.0),
            ] { face.oval(ink.caribbeanShade, across, level, 5, 3) }
        }

        static let lighthouse = NativeCaribbeanPen.layer { pen, ink in
            plinth(pen, ink)
            let frame = CGRect(x: 183.6, y: 36, width: 17, height: 53)
            pen.tower(ink.pale, ink.stone, frame, taper: 2.6)
            pen.rings(ink.haze, [48.6, 61.4, 74.2], frame, taper: 2.6)
            for (across, level) in [(188.4, 79.0), (191.6, 66.4), (188.8, 53.6), (191.4, 41.0)] {
                pen.box(ink.pale, across - 0.9, level - 1.4, 4.4, 1.2)
                pen.box(ink.deep, across, level, 2.6, 4.2)
                pen.box(ink.haze, across - 0.6, level + 4.2, 3.8, 0.9)
            }
            pen.shape(ink.stone, [(186, 37.4), (182, 31), (202.2, 31), (198.2, 37.4)])
            for corbel in stride(from: 184.0, to: 201, by: 3.4) { pen.box(ink.pale, corbel, 31, 1.5, 3) }
            pen.box(ink.pale, 180.8, 29.2, 22.6, 2)
            pen.balusters(ink.pale, 181.4, 24, 21.4, 5.4)
            pen.box(ink.ridge, 186.4, 15.6, 11.4, 13.8)
            for pane in [187.6, 190.8, 194.0] { pen.box(ink.pale, pane, 17.2, 2.4, 8.6) }
            pen.box(ink.deep, 185.2, 14.6, 13.8, 1.8)
            pen.context.dome(192.1, base: 14.8, width: 11.6, height: 5.6, ink.ridge)
            pen.box(ink.deep, 191.6, 6.4, 1, 3.6)
            pen.land(ink.caribbeanSand, [(98, 132), (122, 121), (150, 114.6), (178, 111), (220, 110.4)])
        }

        static let tree = NativeCaribbeanPen.layer { pen, ink in
            pen.cactus(214, base: 124, height: 34)
            pen.cactus(166, base: 122, height: 24)
            pen.land(ink.accent.mix(with: ink.pale, by: 0.45), [(120, 132), (146, 125), (176, 121.6), (220, 120.6)])
            pen.boulder([(182, 124), (184, 117), (191, 114), (199, 116.4), (203, 124), (192, 126)])
            pen.boulder([(174, 129.6), (177, 124.4), (184, 122.6), (190, 125.4), (192, 129.6)])
            divi(pen, ink)
            pen.agave(160, base: 129.4, reach: 10)
            pen.agave(206, base: 129.4, reach: 12)
            pen.agave(100, base: 129.4, reach: 7)
            pen.context.ground(ink)
        }

        private static func plinth(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.pale, [(177, 116), (179.4, 89), (186, 89), (184.8, 116)])
            pen.shape(ink.caribbeanSand, [(184.8, 116), (186, 89), (198.4, 89), (199.6, 116)])
            pen.shape(ink.slope, [(199.6, 116), (198.4, 89), (205, 89), (207.4, 116)])
            pen.box(ink.pale, 178, 86.6, 28.4, 2.6)
            pen.box(ink.slope, 178.8, 89.2, 26.8, 0.9)
            pen.box(ink.pale, 187.8, 96.4, 8.8, 1.6)
            pen.arch(ink.deep, 189, 98.6, 6.4, 14)
            pen.box(ink.pale, 186.8, 111, 10.8, 1.4)
            pen.box(ink.stone, 185.4, 112.4, 13.6, 1.6)
            pen.box(ink.deep, 180.6, 97, 2.4, 5)
            pen.box(ink.deep, 201.6, 97, 2.2, 5)
        }

        private static func divi(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            for frame in [
                CGRect(x: 104, y: 74, width: 36, height: 20), CGRect(x: 70, y: 82, width: 32, height: 14),
                CGRect(x: 52, y: 89, width: 26, height: 9),
            ] { pen.canopy(frame, dark: ink.caribbeanShade, body: ink.caribbeanShade, light: ink.leaf) }
            for (tip, level) in [(88.0, 92.0), (66.0, 95.0), (112.0, 88.0)] {
                pen.line(ink.caribbeanWood, 1.8, [(132, 104), (122, 97), ((tip + 120) / 2, 95), (tip, level)])
            }
            pen.blob(
                ink.caribbeanWood,
                [
                    (124, 131), (130, 122), (129, 111), (122, 101), (110, 95), (122, 95.6), (134, 101), (141, 111),
                    (142, 122),
                    (149, 131),
                ])
            pen.line(ink.caribbeanHide, 1.6, [(134, 130), (136, 118), (132, 107), (123, 98.6)])
            pen.line(ink.caribbeanHide, 1, [(129, 130), (132.6, 119), (129, 108.4)])
            for frame in [
                CGRect(x: 114, y: 70, width: 27, height: 17), CGRect(x: 88, y: 74, width: 34, height: 18),
                CGRect(x: 64, y: 82, width: 30, height: 11),
            ] { pen.canopy(frame, dark: ink.caribbeanShade, body: ink.leaf, light: ink.caribbeanLeaf) }
        }

        static func troupial(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(66 + 72 * travel, 58 - 16 * travel, scale: 1.12, turn: -8)
            let lift = -7 - 7 * NativeCaribbeanPen.flap(travel)
            pen.shape(ink.ridge, [(-8, -1.4), (-22, -0.6), (-23, 3.4), (-7, 2.4)])
            pen.wire(ink.mid, 0.8, [(-8, 0.6), (-21.6, 1.6)])
            pen.wing(
                ink.ridge, tips: ink.deep, reach: 0.5,
                NativeCaribbeanWing(front: (6, -2.4), back: (-1, -2), wrist: (12, lift), tip: (5, lift * 1.8 - 2)))
            let body = Path.caribbeanCurve(
                [(-11, 0), (-3, -4.8), (5, -5.8), (11, -4.4), (12, 1.6), (4, 6.2), (-6, 4.4)], closed: true)
            pen.fill(ink.accent, body)
            pen.within(body).shape(ink.caribbeanCoral, [(-12, 2), (12, 3), (12, 8), (-12, 8)])
            pen.blob(
                ink.deep, [(9, -5.4), (12, -8), (16, -6.6), (17.6, -3.4), (15.2, 0), (12.4, 4), (9.6, 3), (10.4, -1)])
            pen.shape(ink.ridge, [(16.6, -5), (24, -2), (16.8, -1.2)])
            pen.shape(ink.stone, [(16.8, -2), (21.2, -2), (16.8, -1.2)])
            pen.oval(ink.pale, 13.6, -4.4, 3.2, 2.3)
            pen.oval(ink.deep, 13.9, -4.4, 1.4, 1.4)
            let near = NativeCaribbeanWing(
                front: (3.6, -2.4), back: (-7, 0), wrist: (2, lift * 1.1), tip: (-11, lift * 1.9 - 1))
            pen.wing(ink.deep, tips: ink.ridge, reach: 0.6, near)
            pen.within(near.path).shape(
                ink.pale, [(4, -2.4), (-0.6, lift * 0.8), (-5.4, lift * 0.8), (-2.4, -1.4)])
        }
    }
#endif
