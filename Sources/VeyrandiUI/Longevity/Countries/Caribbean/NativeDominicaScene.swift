#if os(iOS)
    import SwiftUI

    enum NativeDominicaScene {
        static let gorge = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.haze, [(84, 132), (96, 104), (106, 78), (120, 54), (136, 40), (152, 30), (174, 22), (220, 14)])
            let wall = Path.caribbeanLand([
                (74, 131), (88, 114), (100, 98), (108, 78), (118, 58), (128, 42), (146, 32), (164, 38), (180, 27),
                (200, 20),
                (220, 22),
            ])
            pen.fill(ink.leaf, wall)
            let side = pen.within(wall)
            side.shape(
                ink.caribbeanShade,
                [(160, 30), (156, 60), (168, 84), (160, 110), (168, 132), (220, 132), (220, 10), (180, 10)])
            cliff(
                side, ink,
                [
                    (128, 46), (136, 34), (156, 34), (162, 48), (158, 66), (166, 88), (164, 116), (122, 116), (128, 92),
                    (124, 70),
                ])
            cliff(
                side, ink,
                [
                    (174, 58), (180, 46), (202, 46), (208, 60), (204, 78), (212, 96), (210, 116), (168, 116), (174, 92),
                ])
        }

        static let falls = NativeCaribbeanPen.layer { pen, ink in
            cascade(
                pen, ink,
                [
                    (139, 35), (149, 35), (149.6, 58), (151.6, 82), (154, 110), (134, 110), (137.4, 82), (139, 58),
                ])
            cascade(
                pen, ink,
                [
                    (186, 47), (196, 47), (196, 66), (199, 69), (199.4, 88), (203, 92), (204, 110), (180, 110),
                    (182, 90),
                    (185, 87), (184, 67),
                ])
            for (across, base, width) in [
                (116.0, 82.0, 26.0), (108.0, 100.0, 28.0), (126.0, 52.0, 22.0), (98.0, 118.0, 30.0),
                (122.0, 104.0, 20.0),
                (168.0, 52.0, 24.0), (170.0, 74.0, 22.0), (168.0, 96.0, 22.0), (212.0, 46.0, 28.0), (215.0, 72.0, 22.0),
                (217.0, 96.0, 22.0), (163.0, 38.0, 22.0), (190.0, 33.0, 30.0),
            ] { pen.foliage(across, base, width, width * 0.72) }
            pen.surf(126, 162, 110.6, height: 3.4)
            pen.surf(172, 212, 110.6, height: 3.4)
        }

        static let forest = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 110, from: 52)
            pen.surf(122, 166, 112, height: 1.6)
            pen.surf(170, 214, 112, height: 1.6)
            pen.ripples([(82, 115, 12), (120, 119, 14), (164, 121, 12), (96, 124, 16)])
            for points in boulders { pen.boulder(points) }
            pen.land(ink.caribbeanShade, [(150, 132), (172, 126), (196, 122), (220, 118)])
            treeFern(pen.moved(212, 128), ink, height: 33, reach: 17)
            treeFern(pen.moved(88, 130), ink, height: 27, reach: 16)
            pen.agave(180, base: 129.6, reach: 12)
            pen.foliage(66, 130, 18, 10)
            pen.context.ground(ink)
        }

        private static let boulders: [[(Double, Double)]] = [
            [(104, 122), (106, 114), (115, 110), (125, 113), (128, 121), (116, 124)],
            [(130, 130), (133, 120), (144, 115.6), (156, 119.6), (160, 130)],
            [(160, 118), (162, 112), (169, 109), (176, 112.6), (177, 118), (168, 120)],
        ]

        private static func cliff(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ points: [(Double, Double)]) {
            let face = Path.polygon(points), frame = face.boundingRect
            pen.fill(ink.mid, face)
            let rock = pen.within(face)
            rock.box(ink.ridge, frame.midX + 4, frame.minY, frame.width, frame.height)
            for (part, level) in [
                (0.08, 0.16), (0.14, 0.4), (0.04, 0.62), (0.2, 0.8), (0.74, 0.26), (0.8, 0.5), (0.72, 0.72),
            ] {
                let across = frame.minX + frame.width * part, top = frame.minY + frame.height * level
                rock.shape(
                    ink.slope, [(across, top), (across + 6, top - 2), (across + 7, top + 3), (across + 1, top + 6)])
            }
        }

        private static func cascade(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ points: [(Double, Double)]) {
            let water = Path.polygon(points), frame = water.boundingRect
            pen.fill(ink.pale, water)
            let foam = pen.within(water)
            for (part, start, length) in [
                (0.3, 0.0, 0.42), (0.44, 0.12, 0.6), (0.6, 0.04, 0.5), (0.52, 0.56, 0.44), (0.34, 0.5, 0.5),
                (0.7, 0.6, 0.4),
                (0.2, 0.72, 0.28), (0.82, 0.8, 0.2),
            ] {
                foam.bar(
                    ink.stone, frame.minX + frame.width * part, frame.minY + frame.height * start, 1.3,
                    frame.height * length)
            }
        }

        private static func treeFern(
            _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, height: Double, reach: Double
        ) {
            let top = -height, middle = CGPoint(x: 0, y: top)
            pen.shape(
                ink.ridge, [(-2.6, 0), (-1.3, top), (1.3, top), (2.6, 0)])
            for scar in stride(from: top + 5, to: -2, by: 4.4) { pen.box(ink.mid, -1.6, scar, 2.4, 0.9) }
            for (side, drop, lift) in [(-0.9, 0.62, 0.5), (0.9, 0.62, 0.5), (-0.5, 0.86, 0.2), (0.5, 0.86, 0.2)] {
                let tip = CGPoint(x: side * reach, y: top + drop * reach)
                pen.frond(ink.caribbeanShade, from: middle, to: tip, lift: lift * reach, width: reach * 0.2)
            }
            for (side, drop, lift) in [
                (-1.0, 0.16, 0.52), (1.0, 0.16, 0.52), (-0.72, -0.3, 0.4), (0.72, -0.3, 0.4), (0.12, -0.7, 0.1),
            ] {
                let tip = CGPoint(x: side * reach, y: top + drop * reach)
                pen.frond(ink.caribbeanLeaf, from: middle, to: tip, lift: lift * reach, width: reach * 0.2)
            }
        }

        static func parrot(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(62 + 27 * travel, 74 - 30 * travel, scale: 1.16, turn: -16)
            let lift = -8 - 8 * NativeCaribbeanPen.flap(travel), plum = ink.roof.mix(with: ink.deep, by: 0.62)
            for (tip, drop, color) in [
                (-26.0, 2.0, ink.caribbeanShade), (-25.0, 5.0, ink.leaf), (-22.0, 7.0, ink.roof),
            ] {
                pen.shape(color, [(-8, -1.4), (tip, drop - 1.6), (tip + 1, drop + 1.8), (-7, 3)])
            }
            pen.wing(
                ink.caribbeanShade, tips: ink.ridge, reach: 0.44,
                NativeCaribbeanWing(front: (7, -2.6), back: (-1, -2), wrist: (14, lift), tip: (6, lift * 1.8 - 2)))
            pen.blob(plum, [(-9, 1), (-3, -4.4), (6, -5.4), (13, -3.4), (14, 1.6), (6, 5.4), (-4, 4.6)])
            pen.blob(ink.leaf, [(-10, 0.4), (-4, -4.4), (3, -5), (4, -1), (-2, 2.6), (-8, 2.6)])
            for (across, level) in [(5.0, 2.6), (8.0, 3.4), (8.6, 0.6), (11.4, 1.8)] {
                pen.oval(ink.mid, across, level, 2.2, 1.4)
            }
            pen.blob(plum, [(9, -3), (11.6, -8), (17, -9), (20.6, -5.6), (19, -0.8), (13.4, 1.4)])
            pen.shape(ink.deep, [(19, -7.6), (23.6, -6), (24, -2.6), (22.4, -0.4), (21.6, -3), (18.8, -3.2)])
            pen.shape(ink.stone, [(18.6, -2.8), (21.2, -2.6), (20.6, -0.4), (18.6, -0.8)])
            pen.oval(ink.accent, 16.6, -5.6, 2.6, 2.6)
            pen.oval(ink.deep, 16.8, -5.6, 1.4, 1.4)
            let near = NativeCaribbeanWing(
                front: (6, -2.8), back: (-7, 0.6), wrist: (4, lift * 1.1), tip: (-12, lift * 1.9 - 1))
            pen.wing(ink.leaf, tips: ink.ridge, reach: 0.52, near)
            let feathers = pen.within(near.path)
            feathers.line(ink.roof, 2.2, [(6.4, -2.8), (3.4, lift * 0.62), (-1, lift * 1.12)])
            feathers.line(ink.caribbeanLeaf, 1.1, [(1, -2), (-1.6, lift * 0.6), (-5, lift * 1.1)])
            feathers.line(ink.caribbeanShade, 1, [(-2, -1), (-5, lift * 0.5), (-8, lift * 0.96)])
        }
    }
#endif
