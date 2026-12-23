#if os(iOS)
    import SwiftUI

    enum NativeAnguillaScene {
        static let house = NativeCaribbeanPen.layer { pen, ink in
            pen.context.sun(CGPoint(x: 130, y: 48), radius: 16, ink)
            pen.oval(ink.leaf, 148, 80, 32, 28)
            pen.oval(ink.leaf, 214, 72, 30, 34)
            pen.box(ink.pale, 203, 52, 10, 46)
            pen.box(ink.stone, 208.6, 52, 4.4, 46)
            pen.box(ink.pale, 201.6, 50, 12.8, 3)
            pen.shape(ink.roof, [(153, 70), (166, 50), (190, 50), (203, 70)])
            pen.shape(ink.caribbeanCoral, [(180, 50), (190, 50), (203, 70), (186, 70)])
            pen.box(ink.caribbeanSand, 157, 70, 42, 16)
            pen.box(ink.pale, 154, 69, 48, 2.2)
            for left in [160.4, 170.0, 182.0, 191.0] {
                pen.box(ink.leaf, left - 1.4, 73, 7.4, 10)
                pen.box(ink.deep, left, 73, 4.6, 10)
            }
            pen.box(ink.stone, 155, 86, 46, 12)
            for (left, top) in [(158.0, 88.0), (168.0, 92.0), (190.0, 88.6), (194.0, 93.0)] {
                pen.box(ink.pale, left, top, 5, 1.6)
            }
            for step in 0..<4 {
                pen.box(ink.pale, 175 - Double(step) * 1.6, 86 + Double(step) * 3, 7 + Double(step) * 3.2, 3)
                pen.box(ink.slope, 175 - Double(step) * 1.6, 88.2 + Double(step) * 3, 7 + Double(step) * 3.2, 0.8)
            }
        }

        static let cliff = NativeCaribbeanPen.layer { pen, ink in
            let rock = Path.polygon([
                (112, 132), (118, 116), (126, 113), (120, 106), (126, 98), (140, 96), (220, 96), (220, 132),
            ])
            pen.fill(ink.caribbeanSand, rock)
            let inner = pen.within(rock)
            inner.shape(
                ink.stone,
                [(134, 132), (142, 116), (156, 112), (160, 104), (190, 106), (196, 100), (220, 102), (220, 132)])
            inner.shape(ink.ridge, [(112, 132), (118, 116), (128, 112.6), (138, 118), (134, 132)])
            for (left, top, width) in [(130.0, 103.0, 22.0), (166.0, 109.0, 24.0), (198.0, 106.0, 22.0)] {
                pen.box(ink.pale, left, top, width, 1.2)
            }
            pen.shape(ink.leaf, [(123, 98.6), (132, 95), (220, 94), (220, 98)])
            goat(pen.moved(136, 96))
        }

        private static func goat(_ pen: NativeCaribbeanPen) {
            let coat = pen.ink.ridge
            for leg in [-4.6, -2.8, 2.6, 4.4] { pen.wire(coat, 1.2, [(leg, -5), (leg, 0)]) }
            pen.blob(coat, [(-6, -7), (-3, -9), (4, -9), (6, -7), (4, -4.4), (-5, -4.4)])
            pen.shape(coat, [(-5, -7), (-8, -12), (-5.4, -13), (-2, -8)])
            pen.shape(coat, [(-5, -13.4), (-10.6, -11), (-10, -9.2), (-5, -10)])
            pen.wire(pen.ink.pale, 1, [(-5.6, -13), (-3, -16)])
            pen.wire(coat, 1.2, [(6, -7.6), (8, -10)])
        }

        static let bay = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 115, from: 16)
            for (across, width) in [(122.0, 26.0), (156.0, 30.0), (202.0, 40.0)] {
                pen.oval(ink.pale, across, 115.2, width, 2.6)
            }
            pen.ripples([(42, 120, 14), (104, 124, 18), (154, 121, 20), (194, 125, 16)])
            pen.context.ground(ink)
        }

        static func sloop(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(50 + 38 * travel, 127, turn: 3 * sin((1 - travel) * 8))
            pen.shape(ink.pale, [(20, -56), (20, -10), (-17, -11), (-4, -30)])
            pen.shape(ink.haze, [(20, -40), (20, -10), (-17, -11), (-8, -24)])
            for (left, right, level) in [(-8.6, 20.0, -24.0), (-0.6, 20.0, -36.0), (8.6, 20.0, -46.0)] {
                pen.wire(ink.slope, 0.8, [(left, level), (right, level - 1)])
            }
            pen.shape(ink.stone, [(23, -50), (38, -9), (23, -10)])
            pen.wire(ink.deep, 1.5, [(22, -6), (20.8, -58)])
            pen.wire(ink.deep, 1.2, [(-18, -9.4), (21, -8.6)])
            pen.wire(ink.deep, 1, [(30, -7), (39, -8.4)])
            pen.shape(ink.accent, [(-4, -7), (36, -8), (30, 0), (2, 0)])
            pen.shape(ink.pale, [(-3, -5.4), (34.6, -6.2), (33.6, -4.6), (-1.8, -3.9)])
        }
    }

    enum NativeSaintKittsScene {
        static let peak = NativeCaribbeanPen.layer { pen, ink in
            let cone = Path.caribbeanLand([
                (44, 132), (70, 116), (94, 94), (112, 66), (126, 42), (134, 36), (144, 42), (160, 66), (184, 88),
                (220, 98),
            ])
            pen.fill(ink.slope, cone)
            pen.within(cone).shape(
                ink.mid, [(134, 30), (130, 56), (140, 74), (132, 96), (142, 132), (220, 132), (220, 30)])
            for (left, top, width) in [(100.0, 50.0, 62.0), (114.0, 43.0, 44.0), (122.0, 35.0, 26.0)] {
                pen.bar(ink.haze, left, top, width, 10)
            }
            pen.bar(ink.pale, 108, 53, 34, 7)
        }

        static let fortress = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.ridge, [(160, 84), (166, 58), (190, 54), (196, 84)])
            pen.shape(ink.mid, [(190, 54), (220, 60), (220, 84), (196, 84)])
            pen.shape(ink.pale, [(165, 62), (166, 58), (190, 54), (220, 60), (220, 63), (190, 57)])
            pen.shape(ink.pale, [(160, 84), (166, 58), (168, 58), (163, 84)])
            pen.shape(ink.pale, [(189, 55), (191, 55), (197, 84), (194, 84)])
            for (left, top) in [(172.0, 68.0), (181.0, 66.4), (201.0, 66.0), (211.0, 68.0)] {
                pen.context.arches(CGRect(x: left - 2, y: top, width: 8, height: 8), count: 1, ink.deep)
            }
            pen.context.wall(CGRect(x: 172, y: 44, width: 16, height: 12), ink)
            pen.context.hip(CGRect(x: 172, y: 44, width: 16, height: 12), height: 7, ink.roof)
            pen.land(
                ink.caribbeanShade, [(118, 132), (132, 108), (148, 94), (158, 84), (180, 80), (204, 82), (220, 80)])
            for (across, level, size) in [
                (148.0, 100.0, 20.0), (168.0, 92.0, 22.0), (190.0, 94.0, 24.0), (212.0, 90.0, 22.0),
            ] {
                pen.oval(ink.leaf, across, level, size, size * 0.72)
            }
        }

        static let railway = NativeCaribbeanPen.layer { pen, ink in
            for index in 0..<30 {
                let across = 40 + Double(index) * 6.2, rise = 9 + Double((index * 7) % 5)
                pen.shape(ink.caribbeanLeaf, [(across - 1, 113), (across - 3, 113 - rise), (across + 1, 113)])
                pen.shape(ink.leaf, [(across, 113), (across + 3.4, 112 - rise), (across + 2.4, 113)])
            }
            pen.shape(ink.roof, [(30, 114), (34, 111.6), (220, 111.6), (220, 114)])
            pen.shape(ink.ridge, [(12, 130), (30, 114), (72, 114), (78, 130)])
            pen.shape(ink.ridge, [(184, 130), (190, 114), (220, 114), (220, 130)])
            pen.box(ink.mid, 72, 114, 120, 3)
            for bay in 0..<4 {
                let left = 80 + Double(bay) * 27
                pen.shape(ink.mid, [(left - 3, 130), (left - 1.4, 116), (left + 1.4, 116), (left + 3, 130)])
                pen.wire(ink.mid, 0.9, [(left + 1, 117), (left + 25, 128)])
                pen.wire(ink.mid, 0.9, [(left + 25, 117), (left + 1, 128)])
            }
            pen.context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(34 + 84 * travel, 111.6)
            for left in [0.0, 34.0] {
                pen.box(ink.pale, left, -29, 32, 2.6)
                for post in 0..<5 { pen.box(ink.deep, left + 1 + Double(post) * 7.3, -26.6, 1, 8) }
                pen.box(ink.pale, left, -21.4, 32, 3)
                pen.box(ink.accent, left, -18.6, 32, 15)
                pen.context.windows(CGRect(x: left, y: -17.6, width: 32, height: 9), columns: 4, rows: 1, ink.deep)
                pen.box(ink.pale, left, -7.4, 32, 1.2)
                pen.box(ink.deep, left + 32, -5, 2, 1.4)
                for wheel in [6.0, 12.0, 21.0, 27.0] { pen.oval(ink.deep, left + wheel, -2.2, 4.4, 4.4) }
            }
            pen.shape(ink.roof, [(68, -3.6), (68, -21), (80, -21), (80, -14), (91, -13), (92, -3.6)])
            pen.box(ink.deep, 66.6, -22.6, 15, 2)
            pen.box(ink.pale, 71, -18.6, 6.4, 5.4)
            pen.box(ink.deep, 85, -16, 2.6, 3)
            pen.box(ink.pale, 68, -7.4, 24, 1.2)
            for wheel in [73.0, 80.0, 87.0] { pen.oval(ink.deep, wheel, -2.2, 4.4, 4.4) }
        }
    }
#endif
