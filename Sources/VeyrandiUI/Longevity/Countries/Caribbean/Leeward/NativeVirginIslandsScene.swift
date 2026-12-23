#if os(iOS)
    import SwiftUI

    enum NativeVirginIslandsScene {
        static let islands = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.haze,
                [(56, 126), (74, 112), (90, 101), (106, 96), (122, 99), (140, 88), (162, 80), (184, 84), (220, 98)])
            let near = Path.caribbeanLand([
                (92, 128), (112, 116), (132, 108), (156, 103), (180, 101), (202, 100), (220, 102),
            ])
            pen.fill(ink.leaf, near)
            pen.within(near).shape(
                ink.caribbeanShade, [(150, 98), (160, 112), (154, 130), (220, 130), (220, 96), (184, 98)])
            pen.grove([(118, 120, 18), (134, 112, 18), (154, 107, 18), (170, 106, 18), (216, 108, 16)])
        }

        static let mill = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanLeaf, [(78, 128), (94, 121), (120, 118.6), (160, 117), (190, 113), (220, 111)])
            factory(pen, ink)
            tower(pen, ink)
            pen.land(ink.leaf, [(84, 130), (104, 122.6), (130, 121), (170, 119.6), (220, 114.6)])
            pen.grove([(98, 123, 14), (164, 121, 13), (214, 118, 15)])
        }

        private static func factory(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let wall = Path.polygon([
                (104, 122), (104, 97), (108, 95), (113, 97), (120, 94), (128, 95), (134, 92.4), (142, 94), (142, 122),
            ])
            pen.fill(ink.stone, wall)
            let stone = pen.within(wall)
            stone.stones(ink.haze, CGRect(x: 104, y: 97, width: 38, height: 25), course: 3.4, block: 4.4)
            stone.stones(ink.caribbeanSand, CGRect(x: 106, y: 100.4, width: 36, height: 20), course: 6.8, block: 8)
            pen.arches(ink.caribbeanSand, [106.6, 115.6, 124.6, 133.6], CGRect(x: 0, y: 100, width: 6.8, height: 11.4))
            pen.arches(
                ink.caribbeanShade, [107.8, 116.8, 125.8, 134.8], CGRect(x: 0, y: 101.4, width: 4.4, height: 10))
            let gable = Path.polygon([
                (140, 123), (140, 92), (147, 80), (151, 74), (155, 77), (160, 86), (163, 90), (167, 94), (167, 123),
            ])
            pen.fill(ink.pale, gable)
            let front = pen.within(gable)
            front.shape(ink.stone, [(158, 72), (160, 124), (170, 124), (170, 72)])
            front.stones(ink.stone, CGRect(x: 140, y: 82, width: 19, height: 40), course: 3.6, block: 4.6)
            front.stones(ink.caribbeanSand, CGRect(x: 142, y: 86, width: 24, height: 36), course: 7.2, block: 8)
            pen.arch(ink.caribbeanSand, 148.4, 84.6, 7.4, 11)
            pen.arch(ink.caribbeanShade, 149.8, 86, 4.6, 9.6)
            pen.arch(ink.caribbeanSand, 147, 102, 11, 20)
            pen.arch(ink.deep, 148.8, 104, 7.4, 18)
            pen.foliage(142, 94, 9, 5)
            pen.foliage(161, 88, 8, 5)
        }

        private static func tower(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.ridge, 171, 42.6, 33, 8)
            let drum = Path.polygon([
                (158, 121), (169, 42), (182, 42), (182, 44.6), (187, 44.6), (187, 47.6), (195, 47.6), (195, 45),
                (199, 45), (199, 42), (206, 42), (217, 121),
            ])
            pen.fill(ink.pale, drum)
            let wall = pen.within(drum)
            wall.shape(ink.stone, [(193, 34), (199, 122), (220, 122), (220, 34)])
            wall.shape(ink.slope, [(202, 34), (209, 122), (220, 122), (220, 34)])
            wall.stones(ink.stone, CGRect(x: 158, y: 51, width: 40, height: 68), course: 4.4, block: 5.4)
            wall.stones(ink.caribbeanSand, CGRect(x: 160, y: 55.4, width: 56, height: 62), course: 8.8, block: 10)
            for level in [48.6, 78.0] { wall.box(ink.caribbeanSand, 156, level, 64, 2) }
            pen.box(ink.caribbeanSand, 181, 57, 10, 13.4)
            pen.box(ink.deep, 183, 59, 6, 11.4)
            pen.box(ink.ridge, 179, 55.4, 14, 1.8)
            pen.arch(ink.caribbeanSand, 176, 87, 21, 33)
            pen.arch(ink.deep, 179, 90, 15, 30)
            pen.box(ink.caribbeanWood, 179, 99.6, 15, 1.9)
            pen.shape(ink.stone, [(176, 121), (179.6, 117), (193.6, 117), (197, 121)])
            pen.foliage(206, 46, 12, 7)
            pen.line(ink.leaf, 1.6, [(205, 46), (207.4, 54), (206, 62)])
            pen.foliage(206.4, 64, 6, 3.6)
        }

        static let bay = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanSand, [(92, 130), (108, 124), (140, 122.4), (180, 121.6), (220, 119)])
            pen.sea(ink.caribbeanLagoon, top: 122, from: 18)
            pen.swell(ink.caribbeanMint, [(36, 124.6, 34), (92, 126.8, 40), (142, 124.4, 30)])
            pen.ripples([(40, 127.8, 12), (84, 124.2, 12), (134, 128, 12)])
            pen.surf(108, 176, 122.6, height: 1.5)
            pen.shape(ink.ridge, [(164, 132), (172, 125), (184, 121.4), (204, 119.6), (220, 118), (220, 132)])
            pen.shape(ink.mid, [(172, 125), (184, 121.4), (204, 119.6), (220, 118), (220, 121), (190, 124.4)])
            pen.agave(211, base: 127, reach: 15)
            pen.line(ink.caribbeanLeaf, 2, [(211, 124), (212.4, 96), (212, 66)])
            for (step, side) in [(0.0, 1.0), (1.0, -1.0), (2.0, 1.0), (3.0, -1.0), (4.0, 0.2)] {
                let root = 86 - step * 5, reach = side * (6.4 - step * 0.9)
                pen.wire(ink.caribbeanLeaf, 1.1, [(212.2, root), (212.2 + reach, root - 3)])
                pen.oval(ink.accent, 212.2 + reach, root - 4, 6.4 - step * 0.5, 3.4)
                pen.oval(ink.caribbeanSand, 211.4 + reach, root - 4.6, 3, 1.2)
            }
            pen.context.ground(ink)
        }

        static func seaplane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let landing = min(1, travel / 0.82), run = max(0, travel - 0.82) / 0.18
            let across = 56 + 27 * travel, level = 48 + 62 * landing * landing * (3 - 2 * landing)
            let sea = NativeCaribbeanPen(context: context, ink: ink)
            if run > 0 {
                sea.surf(across - 24 - 14 * run, across - 12, 126.6, height: 2.6 * run)
                sea.surf(across - 12, across + 22, 126.8, height: 1.8 * run)
            }
            let pen = sea.moved(across, level, turn: 6 * (1 - landing))
            pen.shape(ink.stone, [(-22, 10.6), (14, 10.6), (20, 11.6), (14, 14.4), (-12, 14.4)])
            for (top, foot) in [(-6.0, -9.0), (9.0, 11.0)] { pen.wire(ink.ridge, 1.3, [(top, 2), (foot, 11.6)]) }
            pen.wire(ink.ridge, 1, [(-6, 3), (10, 11)])
            pen.blob(
                ink.pale,
                [(-29, -4), (-14, -5), (4, -6), (15, -5.4), (22, -1.6), (24, 1), (18, 3.8), (4, 4.2), (-12, 1.4)])
            pen.shape(ink.mid, [(-31, -3), (-19, -3), (-25, -17), (-31, -17)])
            pen.shape(ink.ridge, [(-31, -3), (-19, -3), (-12, 1.2), (-22, -0.8)])
            pen.shape(ink.accent, [(-27.6, -11), (-22.6, -11), (-23.8, -13.8), (-28.4, -13.8)])
            pen.shape(ink.mid, [(-16, 0.4), (4, 1.4), (23.4, 0.8), (18, 3.8), (4, 4.2), (-10, 1.8)])
            pen.shape(ink.accent, [(-20, -0.6), (4, 0.6), (23.6, 0.2), (23.4, 1), (4, 1.6)])
            pen.boxes(ink.deep, [-12, -8, -4, 0, 4, 8], CGRect(x: 0, y: -4, width: 2.4, height: 2.6))
            pen.shape(ink.deep, [(12.4, -5), (15.4, -4.8), (20, -1.4), (12.4, -1.4)])
            pen.shape(ink.ridge, [(-32, -4.4), (-20, -5), (-18, -3.6), (-31, -2.8)])
            pen.wire(ink.ridge, 1.1, [(3, 2), (6, -7.6)])
            pen.bar(ink.slope, 0, -7.4, 13.4, 4.2)
            pen.bar(ink.pale, -6, -9.8, 19, 3)
            pen.box(ink.mid, -4, -8, 15, 1.1)
            let blade = 7 * abs(cos(travel * 25 * .pi)) + 1.6
            pen.shape(ink.ridge, [(13.4, -5.4), (14.2, -5.4 - blade), (15, -5.4), (14.2, -5.4 + blade)])
            pen.oval(ink.accent, 14.6, -5.4, 2.4, 2.4)
            pen.shape(ink.pale, [(-23, 11.6), (15, 11.6), (22, 12.6), (16, 16.4), (-2, 16.4), (-4, 15.2), (-14, 15)])
            pen.shape(ink.mid, [(-16, 14.4), (18.6, 14.4), (16, 16.4), (-2, 16.4), (-4, 15.2), (-14, 15)])
        }
    }
#endif
