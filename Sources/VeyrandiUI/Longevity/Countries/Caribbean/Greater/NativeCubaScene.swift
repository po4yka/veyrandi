#if os(iOS)
    import SwiftUI

    enum NativeCubaScene {
        static let castle = NativeCaribbeanPen.layer { pen, ink in
            lighthouse(pen, ink)
            pen.shape(ink.slope, [(150, 92), (154, 62), (220, 57), (220, 92)])
            pen.shape(ink.stone, [(152.6, 65), (153, 60), (220, 55), (220, 60)])
            for left in stride(from: 160.0, to: 220, by: 9) {
                pen.box(ink.ridge, left, 60.4 - (left - 154) * 0.076, 3, 3.4)
            }
            let bastion = Path.polygon([(110, 104), (117, 75), (158, 70), (164, 104)])
            let flank = Path.polygon([(164, 104), (158, 70), (183, 78), (186, 104)])
            let curtain = Path.polygon([(186, 104), (183, 74), (220, 69), (220, 104)])
            pen.fill(ink.caribbeanSand, bastion)
            pen.within(bastion).stones(ink.pale, CGRect(x: 110, y: 78, width: 54, height: 26), course: 4, block: 6)
            pen.fill(ink.stone, flank)
            pen.within(flank).stones(ink.haze, CGRect(x: 158, y: 82, width: 28, height: 22), course: 4, block: 6)
            pen.fill(ink.caribbeanSand, curtain)
            pen.within(curtain).stones(ink.pale, CGRect(x: 184, y: 80, width: 36, height: 24), course: 4, block: 6)
            pen.shape(ink.pale, [(116, 77), (116.6, 73), (158, 68), (184, 76), (184, 80), (158, 72.4)])
            pen.shape(ink.pale, [(182.4, 76), (182.4, 72), (220, 66.6), (220, 70.6)])
            pen.shape(ink.slope, [(116, 78.6), (116.2, 77), (158, 72.4), (184, 80), (184, 81.6), (158, 74)])
            for (left, top) in [(124.0, 81.0), (136.0, 79.6), (148.0, 78.2), (194.0, 78.0), (207.0, 76.2)] {
                pen.shape(
                    ink.ridge, [(left, top), (left + 5, top - 0.5), (left + 4, top + 3.6), (left + 1, top + 3.9)])
            }
            sentry(pen, ink)
        }

        static let sea = NativeCaribbeanPen.layer { pen, ink in
            let rock = Path.polygon([
                (84, 116), (90, 108), (97, 106), (101, 100), (108, 101), (113, 96), (124, 100), (134, 97), (146, 101),
                (158, 98),
                (170, 102), (182, 99), (196, 102), (208, 98), (220, 101), (220, 118), (84, 118),
            ])
            pen.fill(ink.mid, rock)
            let face = pen.within(rock)
            for (left, top) in [
                (92.0, 105.0), (110.0, 99.0), (131.0, 99.0), (154.0, 100.0), (179.0, 101.0), (205.0, 100.0),
            ] {
                face.shape(ink.slope, [(left, top), (left + 8, top - 3), (left + 12, top + 6), (left + 4, top + 12)])
                face.shape(
                    ink.ridge,
                    [(left + 12, top + 4), (left + 18, top + 2), (left + 20, top + 16), (left + 9, top + 16)])
            }
            pen.sea(ink.caribbeanLagoon, top: 113, from: 28)
            pen.surf(80, 220, 114.4, height: 2.6)
            pen.surf(50, 96, 117, height: 1.4)
            pen.ripples([(56, 115, 10), (104, 117.4, 14), (168, 117.6, 14)])
        }

        static let promenade = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.pale, [(32, 119), (220, 119), (220, 121.4), (29.6, 121.4)])
            pen.shape(ink.stone, [(29.6, 121.4), (220, 121.4), (220, 126), (25, 126)])
            for joint in stride(from: 46.0, to: 220, by: 14) { pen.box(ink.slope, joint, 121.4, 0.8, 4.6) }
            pen.shape(ink.slope, [(25, 126), (220, 126), (220, 130), (21, 130)])
            for across in [72.0, 206.0] { lamp(pen.moved(across, 121), ink) }
            pen.context.ground(ink)
        }

        private static func lighthouse(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let frame = CGRect(x: 124, y: 30, width: 15, height: 46)
            pen.tower(ink.pale, ink.stone, frame, taper: 1.4)
            pen.rings(ink.haze, [36, 42, 48, 54, 60, 66], frame, taper: 1.4)
            pen.rings(ink.slope, [33], frame, taper: 1.4, height: 1.4)
            for level in [38.4, 50.4, 62.4] { pen.box(ink.deep, 129.6, level, 2.6, 3.8) }
            pen.shape(ink.stone, [(125, 31), (122.6, 27.4), (140.4, 27.4), (138, 31)])
            pen.box(ink.pale, 122, 25.8, 19, 1.8)
            pen.balusters(ink.ridge, 122.4, 21, 18.2, 5)
            pen.box(ink.pale, 126.8, 14, 9.4, 11.8)
            for post in [126.8, 129.6, 132.4, 135.4] { pen.box(ink.ridge, post, 14, 0.9, 11.8) }
            pen.box(ink.ridge, 125.6, 13, 11.8, 1.5)
            pen.context.dome(131.5, base: 13.2, width: 10.4, height: 5, ink.mid)
            pen.box(ink.mid, 131, 5.4, 1, 3.6)
        }

        private static func sentry(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.slope, [(111.6, 78), (122.4, 78), (119, 84), (115, 84)])
            pen.box(ink.pale, 111.6, 64, 10.8, 13)
            pen.box(ink.stone, 118, 64, 4.4, 13)
            pen.box(ink.deep, 114.6, 67, 2.6, 5)
            pen.box(ink.haze, 110.6, 76.4, 12.8, 1.8)
            pen.box(ink.pale, 110.4, 62.6, 13.2, 1.8)
            pen.context.dome(117, base: 62.8, width: 11.6, height: 5.8, ink.stone)
            pen.oval(ink.pale, 117, 56.4, 2.2, 2.2)
        }

        private static func lamp(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.deep, [(-2.6, 0), (-1.6, -5), (1.6, -5), (2.6, 0)])
            pen.box(ink.deep, -0.8, -36, 1.6, 32)
            pen.line(ink.deep, 1.1, [(-7.4, -33), (-6, -37), (0, -35), (6, -37), (7.4, -33)])
            for side in [-7.4, 7.4] {
                pen.shape(ink.deep, [(side - 2.6, -33), (side, -35), (side + 2.6, -33)])
                pen.shape(ink.accent, [(side - 2, -33), (side + 2, -33), (side + 1.2, -28.4), (side - 1.2, -28.4)])
            }
        }

        static func classicCar(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let road = NativeCaribbeanPen(context: context, ink: ink).moved(50 + 116 * travel, 129.4)
            let pen = road.moved(0, -0.5 + 0.35 * sin(travel * 24 * .pi))
            pen.shape(ink.pale, [(-11, -12.4), (-6.6, -19.2), (7, -19.2), (13, -12.4)])
            pen.shape(ink.deep, [(-8.8, -12.6), (-5.6, -17.8), (0, -17.8), (0, -12.6)])
            pen.shape(ink.deep, [(1.2, -12.6), (1.2, -17.8), (6.2, -17.8), (10.6, -12.6)])
            pen.shape(ink.mid, [(3, -12.6), (5.6, -17.8), (6.2, -17.8), (4.8, -12.6)])
            let body = Path.polygon([
                (-29, -15.4), (-24, -13), (-9, -12.6), (13, -12.6), (25, -11), (28, -9), (28, -4), (-27, -4),
                (-27.6, -9),
            ])
            pen.fill(ink.accent, body)
            pen.within(body).shape(ink.caribbeanCoral, [(-30, -6), (30, -6), (30, -3), (-30, -3)])
            pen.shape(ink.pale, [(-26.6, -9.6), (6, -9.4), (15, -7), (6, -6.8), (-26.8, -6.6)])
            pen.shape(ink.roof, [(-29, -15.4), (-24, -13), (-24.4, -10.6), (-27.8, -10.6)])
            pen.oval(ink.pale, 26, -9.2, 3, 3.4)
            pen.box(ink.pale, 21, -4.8, 8.6, 1.9)
            pen.box(ink.pale, -30, -4.8, 8.6, 1.9)
            pen.box(ink.ridge, 25.4, -7.2, 2.6, 1.8)
            pen.box(ink.pale, 0.4, -10.8, 3, 0.9)
            for axle in [-16.0, 16.0] {
                pen.fill(
                    ink.ridge,
                    Path(ellipseIn: CGRect(x: axle - 6.2, y: -10, width: 12.4, height: 12)).intersection(body))
                road.oval(ink.deep, axle, -4.6, 9.2, 9.2)
                road.oval(ink.pale, axle, -4.6, 6.8, 6.8)
                road.oval(ink.roof, axle, -4.6, 4.8, 4.8)
                let angle = travel * 25
                road.wire(
                    ink.pale, 1,
                    [
                        (axle - cos(angle) * 2, -4.6 - sin(angle) * 2), (axle + cos(angle) * 2, -4.6 + sin(angle) * 2),
                    ])
            }
        }
    }
#endif
