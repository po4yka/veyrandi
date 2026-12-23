#if os(iOS)
    import SwiftUI

    enum NativeSaintLuciaScene {
        static let pitons = NativeCaribbeanPen.layer { pen, ink in
            let gros = Path.caribbeanLand([
                (128, 112), (142, 92), (154, 70), (166, 54), (178, 47), (190, 48), (200, 58), (210, 74), (220, 88),
            ])
            pen.fill(ink.slope, gros)
            let far = pen.within(gros)
            far.shape(ink.mid, [(184, 40), (180, 62), (190, 78), (182, 96), (192, 132), (220, 132), (220, 40)])
            far.shape(ink.stone, [(160, 62), (170, 51), (172, 60), (164, 76), (156, 90), (150, 86)])
            far.shape(ink.ridge, [(200, 58), (206, 74), (202, 90), (212, 104), (214, 80)])
            let petit = Path.caribbeanLand([
                (66, 128), (80, 114), (92, 94), (100, 70), (107, 44), (114, 24), (120, 18), (126, 22), (134, 44),
                (143, 68),
                (156, 92), (174, 110),
            ])
            pen.fill(ink.mid, petit)
            let near = pen.within(petit)
            near.shape(
                ink.ridge, [(120, 12), (117, 40), (126, 58), (118, 78), (132, 98), (126, 132), (190, 132), (150, 12)])
            near.shape(ink.stone, [(107, 48), (114, 26), (116, 38), (110, 56), (113, 70), (103, 88), (98, 82)])
            near.shape(ink.slope, [(118, 22), (122, 20), (120, 34), (114, 42)])
            near.shape(ink.mid, [(130, 40), (138, 60), (134, 72), (146, 88), (142, 70), (136, 48)])
            near.shape(ink.slope, [(112, 74), (116, 82), (108, 100), (102, 102)])
            for patch in ledges {
                near.blob(ink.caribbeanShade, patch)
                near.blob(ink.leaf, patch.map { ($0.0 - 1.6, $0.1 - 1.8) })
            }
        }

        private static let ledges: [[(Double, Double)]] = [
            [(111, 44), (113, 38), (117, 35), (119, 38), (116, 42), (114, 48)],
            [(121, 34), (125, 29), (128, 31), (130, 38), (127, 40), (124, 36)],
            [(101, 72), (104, 64), (109, 58), (111, 62), (107, 70), (104, 78)],
            [(120, 64), (125, 57), (130, 59), (134, 67), (130, 72), (125, 66)],
            [(134, 80), (138, 72), (143, 74), (148, 84), (143, 87), (139, 80)],
            [(94, 98), (100, 86), (107, 82), (109, 88), (103, 95), (98, 104)],
            [(114, 94), (120, 84), (127, 83), (131, 90), (126, 95), (118, 99)],
        ]

        static let town = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.leaf, [(62, 129), (78, 116), (96, 104), (118, 100), (140, 104), (164, 100), (220, 92)])
            pen.land(ink.caribbeanShade, [(110, 124), (132, 112), (160, 108), (220, 100)])
            pen.grove([(84, 118, 22), (100, 111, 24), (122, 110, 24), (146, 109, 20), (212, 102, 24)])
            church(pen.moved(186, 117), ink)
            hut(pen.moved(152, 117), ink, wall: ink.caribbeanMint, roof: ink.roof)
            hut(pen.moved(168, 116), ink, wall: ink.caribbeanSand, roof: ink.mid)
            hut(pen.moved(211, 117), ink, wall: ink.caribbeanRose, roof: ink.roof)
            pen.coconut(141, base: 119, height: 40, lean: -7)
            pen.coconut(202, base: 119, height: 48, lean: 6)
            pen.land(ink.caribbeanSand, [(122, 124), (140, 118), (170, 116), (220, 115.4)])
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 119.4, from: 20)
            pen.surf(116, 220, 120.4, height: 1.7)
            pen.swell(ink.slope, [(44, 123, 30), (94, 126.6, 36), (160, 125, 36)])
            pen.ripples([(38, 126, 12), (84, 122.6, 12), (142, 127.6, 14)])
            for (across, color) in [(176.0, ink.accent), (204.0, ink.roof)] {
                pen.shape(color, [(across - 12, 119.6), (across + 13, 118), (across + 8, 124), (across - 8, 124)])
                pen.shape(
                    ink.pale,
                    [(across - 10.6, 121), (across + 11.6, 119.8), (across + 10.6, 121.4), (across - 9.8, 122.4)])
                pen.box(ink.ridge, across - 4, 118.6, 8, 0.9)
                pen.surf(across - 9, across + 10, 124.4, height: 1)
            }
            pen.context.ground(ink)
        }

        private static func hut(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, wall: Color, roof: Color) {
            pen.box(wall, -7, -11, 14, 11)
            pen.box(ink.pale, -7.6, -11.4, 15.2, 1.1)
            pen.shape(roof, [(-9, -11), (0, -18), (9, -11)])
            pen.boxes(ink.pale, [-5.4, 2], CGRect(x: 0, y: -8.6, width: 3.6, height: 4.6))
            pen.boxes(ink.deep, [-4.6, 2.8], CGRect(x: 0, y: -7.8, width: 2, height: 3))
            pen.box(ink.ridge, -1, -7.6, 2.4, 7.6)
        }

        private static func church(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.pale, -9, -14, 20, 14)
            pen.shape(ink.roof, [(-10, -14), (-5, -21), (8, -21), (13, -14)])
            pen.box(ink.pale, -14, -26, 8, 26)
            pen.box(ink.stone, -8.6, -26, 2.6, 26)
            pen.shape(ink.roof, [(-15.4, -26), (-10, -36), (-4.6, -26)])
            pen.arch(ink.deep, -12, -23, 2.8, 5)
            pen.arch(ink.deep, -12.4, -6, 3.4, 6)
            pen.arches(ink.deep, [-3, 2, 7], CGRect(x: 0, y: -10.4, width: 2.4, height: 6))
        }

        static func brig(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink).moved(50 + 42 * travel, 125.2)
            sea.surf(-36 - 8 * travel, -18, 1.4, height: 1.5)
            let pen = sea.moved(0, 0, scale: 0.94, turn: -1 + 1.3 * sin(travel * 3 * .pi))
            let fill = 1 + 0.12 * sin(travel * 6 * .pi)
            pen.shape(ink.pale, [(-11, -30), (-22, -36), (-29, -12), (-11, -11)])
            pen.shape(ink.stone, [(-26.4, -20), (-11, -18.6), (-11, -11), (-29, -12)])
            pen.boxes(ink.ridge, [-10, 9.4], CGRect(x: 0, y: -57, width: 1.6, height: 52))
            for (mast, color) in [(-9.2, ink.haze), (10.2, ink.pale)] {
                for (foot, height, half) in [(-12.0, 15.0, 10.0), (-28.0, 13.0, 8.0), (-42.0, 10.0, 6.0)] {
                    square(pen.moved(mast, foot), ink, CGSize(width: half, height: height), color, fill)
                }
            }
            pen.shape(ink.pale, [(15.6, -44), (23, -26), (32, -12.6), (19, -15)])
            pen.shape(ink.stone, [(20.6, -45), (38.6, -13.4), (33.6, -14)])
            pen.wire(ink.ridge, 0.7, [(11, -56), (41, -13)])
            pen.wire(ink.ridge, 0.7, [(-10, -55), (-27, -6)])
            pen.wire(ink.ridge, 1.5, [(22, -7.4), (42, -13.4)])
            pen.box(ink.caribbeanSand, -18, -9.4, 9, 3)
            pen.shape(ink.ridge, [(-28, -9.4), (0, -5), (30, -9.4), (22, 2), (-21, 2), (-26, -3)])
            pen.shape(ink.accent, [(-27.4, -7.6), (0, -3.4), (28.6, -7.4), (27, -5), (0, -1), (-26.6, -5)])
            pen.shape(ink.roof, [(-22.6, 0), (23.4, 0), (22, 2), (-21, 2)])
            sea.surf(-22, 24, 2.3, height: 1.5)
        }

        private static func square(
            _ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ size: CGSize, _ color: Color, _ belly: Double
        ) {
            let half = size.width, top = -size.height
            let sail = Path { path in
                path.move(to: CGPoint(x: -half * 0.66, y: top))
                path.addLine(to: CGPoint(x: half * 0.66, y: top))
                path.addQuadCurve(
                    to: CGPoint(x: half * 0.8, y: 0), control: CGPoint(x: half * 1.3 * belly, y: top * 0.4))
                path.addQuadCurve(to: CGPoint(x: -half * 0.8, y: 0), control: CGPoint(x: 0, y: -2.6))
                path.addQuadCurve(to: CGPoint(x: -half * 0.66, y: top), control: CGPoint(x: -half * 0.4, y: top * 0.4))
            }
            pen.fill(color, sail)
            pen.within(sail).box(ink.stone, -half, top * 0.34, half * 2.4, size.height * 0.4)
            pen.box(ink.ridge, -half * 0.8, top - 0.6, half * 1.6, 1.2)
        }
    }
#endif
