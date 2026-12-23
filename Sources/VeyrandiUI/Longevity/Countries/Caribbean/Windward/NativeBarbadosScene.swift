#if os(iOS)
    import SwiftUI

    enum NativeBarbadosScene {
        static let coast = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(150, 108), (166, 88), (184, 76), (204, 70), (220, 72)])
            pen.land(ink.leaf, [(156, 112), (172, 100), (190, 90), (206, 86), (220, 84)])
            pen.grove([(184, 98, 22), (212, 92, 24)])
            pen.sea(ink.slope, top: 106, from: 18)
            pen.surf(44, 92, 109, height: 1.5)
            pen.surf(82, 190, 110.4, height: 1.7)
            pen.boulder([(74, 112), (76, 105), (82, 101), (90, 102), (94, 107), (93, 112)])
            pen.surf(68, 100, 113, height: 1.6)
        }

        static let cottage = NativeCaribbeanPen.layer { pen, ink in
            mushroom(pen, ink)
            pen.coconut(212, base: 112, height: 78, lean: -5)
            pen.land(ink.caribbeanSand, [(154, 132), (168, 118), (182, 112.6), (200, 110.6), (220, 110)])
            chattel(pen, ink)
        }

        static let surf = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.mid, top: 116, from: 22)
            pen.surf(52, 164, 117.6, height: 2.6)
            pen.surf(30, 128, 122.6, height: 1.8)
            pen.land(ink.accent.mix(with: ink.pale, by: 0.45), [(140, 132), (156, 124.6), (180, 121), (220, 119.6)])
            pen.surf(124, 160, 126.6, height: 1.7)
            pen.swell(ink.slope, [(46, 126.6, 32), (92, 128, 30)])
            pen.ripples([(66, 126, 12), (104, 125, 12)])
            pen.boulder([(166, 129.6), (168, 124), (175, 121.6), (182, 125), (184, 129.6)])
            pen.agave(204, base: 129.4, reach: 10)
            pen.context.ground(ink)
        }

        static func flyingFish(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink)
            sea.surf(30 + 12 * travel, 58 - 12 * travel, 121.6, height: 3 * (1 - travel))
            let pen = sea.within(.box(0, 0, 220, 121)).moved(
                48 + 30 * travel, 112 - 64 * travel + 16 * travel * travel, scale: 1.05, turn: -40 + 28 * travel)
            for (across, level, size) in [(-24.0, 3.0, 2.2), (-28.0, 0.4, 1.6), (-31.0, 4.4, 1.8), (-35.0, 2.0, 1.3)] {
                pen.oval(ink.slope, across - 5 * travel, level + 3 * travel, size, size)
            }
            let beat = 2.4 * sin(travel * 16 * .pi)
            pen.wing(
                ink.slope, tips: ink.haze, reach: 0.4,
                NativeCaribbeanWing(front: (7, -2), back: (1, -2), wrist: (7, -12), tip: (-6, -21 + beat * 0.6)))
            pen.shape(ink.mid, [(-12, -0.6), (-21, -8), (-18, 0), (-23, 10.6), (-12, 1.4)])
            let body = Path.caribbeanCurve(
                [(-14, 0), (-4, -3.4), (8, -4), (15, -2), (17.4, 0.4), (13, 2.8), (4, 3.6), (-6, 2.4)], closed: true)
            pen.fill(ink.ridge, body)
            pen.within(body).shape(ink.mid, [(-15, -1.4), (18, -2.4), (18, 0.6), (-15, 0.6)])
            pen.within(body).shape(ink.pale, [(-15, 0.6), (18, 0.6), (18, 5), (-15, 5)])
            pen.shape(ink.ridge, [(-8, -2), (-12, -5.4), (-3, -3.2)])
            pen.shape(ink.accent, [(-1, 2.6), (-9, 8.4 + beat * 0.3), (-7, 3)])
            pen.line(ink.stone, 0.8, [(9.4, -3), (8.4, 0), (9.4, 2.6)])
            pen.oval(ink.pale, 12.6, -0.8, 3.8, 3.8)
            pen.oval(ink.deep, 12.9, -0.8, 2, 2)
            let near = NativeCaribbeanWing(front: (7, -0.6), back: (-0.6, 1), wrist: (2, -15), tip: (-17, -19 + beat))
            pen.wing(ink.accent, tips: ink.caribbeanCoral, reach: 0.56, near)
            let rays = pen.within(near.path)
            for reach in [-0.2, 0.18, 0.56] {
                rays.wire(ink.caribbeanSand, 0.8, [(5 - reach * 5, 0), (-15 - reach * 8, -20 + beat + reach * 12)])
            }
        }

        private static func mushroom(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.ridge, [(123, 114), (126, 100), (120, 92), (160, 90), (153, 101), (157, 114)])
            pen.shape(ink.mid, [(123, 114), (126, 100), (122, 94), (134, 94), (133, 114)])
            let outline = Path.polygon([
                (104, 91), (99, 84), (100, 74), (105, 69), (106, 62), (113, 57), (118, 51), (127, 49), (134, 45),
                (146, 46),
                (152, 50), (161, 53), (166, 61), (173, 67), (174, 77), (178, 84), (172, 92), (160, 94), (150, 98),
                (136, 99),
                (124, 97), (114, 95),
            ])
            pen.rock(outline, lit: ink.pale, body: ink.stone, dark: ink.slope)
            let face = pen.within(outline)
            face.shape(
                ink.mid, [(98, 88), (112, 90), (126, 94), (142, 94), (158, 90), (180, 86), (180, 102), (98, 102)])
            for crack in [
                [(116.0, 58.0), (113.0, 66.0), (118.0, 73.0), (114.0, 82.0)],
                [(134.0, 54.0), (138.0, 62.0), (133.0, 70.0)],
                [(152.0, 60.0), (148.0, 70.0), (154.0, 78.0)],
            ] { face.wire(ink.mid, 1, crack) }
            for (across, level, size) in [
                (124.0, 66.0, 4.4), (128.0, 80.0, 5.6), (142.0, 74.0, 4.8), (108.0, 78.0, 3.8), (146.0, 84.0, 5.0),
                (162.0, 72.0, 4.4), (164.0, 84.0, 4.0),
            ] { face.oval(ink.mid, across, level, size, size * 0.62) }
            pen.grove([(121, 52, 16), (150, 51, 18)])
            pen.foliage(135, 49, 24, 12)
            for (across, level) in [(113.0, 57.0), (161.0, 54.0)] { pen.agave(across, base: level + 1, reach: 5) }
            pen.surf(112, 168, 114, height: 2.2)
        }

        private static func chattel(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            for left in stride(from: 176.0, to: 218, by: 5.4) {
                pen.oval(ink.stone, left + 2, 112.8, 5.2, 3.8)
                pen.oval(ink.pale, left + 1.4, 112, 2.6, 1.4)
            }
            pen.box(ink.caribbeanMint, 175, 88, 45, 23.6)
            for board in stride(from: 90.4, to: 111, by: 2.8) { pen.box(ink.caribbeanLagoon, 175, board, 45, 0.7) }
            pen.box(ink.pale, 175, 88, 1.8, 23.6)
            pen.shape(ink.roof, [(171, 89), (181, 72), (220, 72), (220, 89)])
            for rib in stride(from: 182.0, to: 220, by: 3.6) {
                pen.wire(ink.caribbeanCoral, 0.8, [(rib, 73), (rib - 8, 88.4)])
            }
            pen.box(ink.pale, 170.4, 88.2, 50, 1.5)
            for left in [180.0, 210.0] {
                pen.casement(CGRect(x: left, y: 94, width: 5.6, height: 9), shutter: ink.pale)
            }
            pen.box(ink.pale, 194, 93, 8.8, 18.6)
            pen.box(ink.accent, 195.4, 94.4, 6, 17.2)
            pen.box(ink.caribbeanCoral, 196.4, 96, 4, 5.4)
            pen.box(ink.caribbeanCoral, 196.4, 103, 4, 6.4)
            pen.shape(ink.pale, [(190, 93.4), (198.4, 85.6), (206.8, 93.4)])
            pen.shape(ink.roof, [(193, 92.4), (198.4, 87.4), (203.8, 92.4)])
            for step in 0..<2 {
                pen.box(ink.pale, 193 - Double(step), 111.6 + Double(step) * 1.7, 10.8 + Double(step) * 2, 1.3)
            }
        }
    }
#endif
