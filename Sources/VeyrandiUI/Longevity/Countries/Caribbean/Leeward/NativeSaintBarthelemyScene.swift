#if os(iOS)
    import SwiftUI

    enum NativeSaintBarthelemyScene {
        static let hills = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.haze, [(48, 122), (64, 108), (78, 97), (92, 92), (106, 97), (124, 104), (220, 104)])
            let hill = Path.caribbeanLand([
                (78, 124), (98, 112), (114, 98), (128, 82), (142, 66), (156, 54), (172, 49), (188, 52), (204, 60),
                (220, 62),
            ])
            pen.fill(ink.leaf, hill)
            let slopes = pen.within(hill)
            slopes.shape(
                ink.caribbeanShade,
                [(170, 44), (166, 62), (176, 76), (164, 92), (174, 108), (168, 132), (220, 132), (220, 44)])
            slopes.shape(
                ink.caribbeanLeaf, [(120, 92), (138, 70), (156, 56), (152, 68), (140, 82), (128, 98), (116, 106)])
            slopes.line(ink.caribbeanSand, 2, [(176, 58), (156, 66), (164, 76), (142, 86), (152, 96), (128, 104)])
            pen.grove([
                (124, 104, 16), (140, 98, 14), (150, 78, 13), (168, 66, 13), (166, 92, 16), (212, 74, 18),
                (178, 80, 15),
            ])
            for (across, level) in [(150.0, 74.0), (134.0, 93.0), (171.0, 86.0)] {
                pen.box(ink.pale, across - 4.6, level, 9.2, 6)
                pen.box(ink.stone, across + 2, level, 2.6, 6)
                pen.shape(
                    ink.roof,
                    [
                        (across - 6.4, level + 0.4), (across - 2.6, level - 4.4), (across + 2.6, level - 4.4),
                        (across + 6.4, level + 0.4),
                    ])
                pen.boxes(
                    ink.deep, [across - 3.2, across + 0.2], CGRect(x: 0, y: level + 1.6, width: 1.8, height: 2.6))
            }
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            store(pen.moved(114, 121), ink, ink.pale, 22)
            store(pen.moved(139, 121), ink, ink.caribbeanSand, 24)
            store(pen.moved(165, 121), ink, ink.pale, 24)
            pen.royalPalm(127, base: 122, height: 34)
            pen.sea(ink.caribbeanLagoon, top: 121, from: 20)
            pen.box(ink.stone, 96, 119.6, 124, 2.8)
            pen.box(ink.slope, 96, 122.4, 124, 1.2)
            pen.swell(ink.slope, [(36, 124.6, 30), (86, 127, 40), (140, 126.2, 30)])
            pen.ripples([(38, 127.8, 12), (108, 125.6, 12), (152, 128.2, 12)])
            sloop(pen.moved(66, 125.4), ink, ink.pale, 44)
            sloop(pen.moved(94, 127.2, scale: 0.86), ink, ink.leaf, 48)
            sloop(pen.moved(142, 127.4, scale: 0.8), ink, ink.pale, 38)
        }

        private static func store(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ wall: Color, _ width: Double) {
            pen.box(ink.stone, 0, -9, width, 9)
            pen.box(wall, 0, -20, width, 11)
            pen.box(ink.pale, -1, -10, width + 2, 1.4)
            pen.shape(ink.roof, [(-2, -19.6), (4, -28), (width - 4, -28), (width + 2, -19.6)])
            pen.shape(ink.caribbeanCoral, [(4, -28), (width - 4, -28), (width - 2.8, -26.4), (2.8, -26.4)])
            pen.box(ink.pale, -2, -20, width + 4, 1.1)
            let bays = [width * 0.1, width * 0.4, width * 0.7]
            pen.boxes(ink.leaf, bays, CGRect(x: 0, y: -17.4, width: 4.8, height: 6))
            pen.boxes(ink.deep, bays.map { $0 + 1.4 }, CGRect(x: 0, y: -17.4, width: 2, height: 6))
            pen.arches(ink.deep, bays, CGRect(x: 0, y: -7.6, width: 4.8, height: 7.6))
        }

        private static func sloop(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ hull: Color, _ mast: Double) {
            pen.box(ink.mid, 0.6, -mast, 1.5, mast - 4)
            pen.wire(ink.slope, 0.8, [(1.4, -mast + 1), (14, -4)])
            pen.wire(ink.slope, 0.8, [(1.4, -mast + 1), (-13, -4)])
            pen.box(ink.mid, -3.6, -mast * 0.62, 10, 0.9)
            pen.bar(ink.accent, -11, -9.4, 12, 2.6)
            pen.shape(ink.stone, [(-6, -4), (-4, -7), (5, -7), (8, -4)])
            pen.boxes(ink.deep, [-3, 1.6], CGRect(x: 0, y: -6, width: 2.6, height: 1.2))
            pen.shape(hull, [(-14, -4.4), (16, -5), (11.6, 1), (-11, 1)])
            pen.shape(ink.roof, [(-11.8, -0.6), (12.6, -0.6), (11.6, 1), (-11, 1)])
        }

        static let belfry = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.ridge, [(168, 132), (174, 125), (184, 122.6), (220, 121), (220, 132)])
            pen.shape(ink.mid, [(174, 125), (184, 122.6), (220, 121), (220, 124), (186, 126)])
            let trunk = Path.polygon([(181, 125), (185.4, 76), (210.6, 76), (215, 125)])
            pen.fill(ink.stone, trunk)
            let wall = pen.within(trunk)
            wall.shape(ink.slope, [(202, 74), (204, 126), (218, 126), (218, 74)])
            for (index, spot) in rubble.enumerated() {
                let tint = [ink.pale, ink.caribbeanSand, ink.haze][index % 3]
                wall.blob(
                    tint,
                    [
                        (spot.0 - 2.4, spot.1), (spot.0 - 1, spot.1 - 1.6), (spot.0 + 1.8, spot.1 - 1.4),
                        (spot.0 + 2.4, spot.1 + 0.6),
                        (spot.0, spot.1 + 1.6),
                    ])
            }
            for level in [82.0, 91.0, 100.0, 109.0, 118.0] {
                wall.boxes(ink.mid, [206, 210.6], CGRect(x: 0, y: level, width: 3, height: 1.8))
            }
            pen.box(ink.pale, 183.4, 73.6, 29.2, 3.2)
            pen.box(ink.pale, 190.4, 102, 12.4, 23)
            pen.box(ink.leaf, 192, 104, 9.2, 21)
            pen.box(ink.pale, 196.1, 104, 1, 21)
            pen.boxes(ink.caribbeanShade, [193, 198], CGRect(x: 0, y: 106, width: 2.2, height: 7))
            pen.box(ink.stone, 188, 123.6, 17.2, 2.4)
            pen.box(ink.pale, 193, 84, 8, 11)
            pen.box(ink.deep, 194.4, 85.4, 5.2, 8.2)
            clapboard(pen, ink)
            pen.context.ground(ink)
        }

        private static let rubble: [(Double, Double)] = [
            (188, 81), (195, 80), (190, 88), (187, 95), (203, 83), (189, 101), (195.6, 98.6), (186, 109), (203, 92),
            (187.6, 116),
            (184.6, 121.6), (204.6, 101), (205, 112), (207, 120),
        ]

        private static func clapboard(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.leaf, 185, 44, 26, 30)
            pen.box(ink.caribbeanShade, 203, 44, 8, 30)
            for level in stride(from: 47.0, to: 74, by: 3.4) { pen.box(ink.caribbeanLeaf, 185, level, 18, 0.8) }
            pen.boxes(ink.pale, [184.4, 209.8], CGRect(x: 0, y: 44, width: 1.8, height: 30))
            pen.box(ink.pale, 183.6, 58.6, 28.8, 1.6)
            pen.oval(ink.pale, 196.6, 51.4, 12, 12)
            pen.oval(ink.deep, 196.6, 51.4, 9.8, 9.8)
            pen.oval(ink.pale, 196.6, 51.4, 7.8, 7.8)
            pen.wire(ink.deep, 1, [(196.6, 48.4), (196.6, 51.6), (199, 52.8)])
            pen.box(ink.pale, 191, 61.6, 11, 11)
            for slat in 0..<4 { pen.box(ink.ridge, 192, 62.6 + Double(slat) * 2.4, 9, 1.4) }
            pen.shape(ink.roof, [(181, 45), (190, 32), (198, 18), (206, 32), (215, 45)])
            pen.shape(ink.roof.mix(with: ink.deep, by: 0.3), [(198, 18), (206, 32), (215, 45), (203, 45), (200, 32)])
            for (level, half) in [(26.0, 4.0), (32.0, 7.4), (38.0, 11.2)] {
                pen.box(ink.caribbeanCoral, 198 - half, level, half + 1.4, 0.9)
            }
            pen.box(ink.pale, 180.4, 44.4, 35.2, 1.6)
            pen.box(ink.ridge, 197.4, 11, 1.3, 8)
            pen.oval(ink.accent, 198, 10.6, 3, 3)
        }

        static func plane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(60 + 58 * travel, 30 + 22 * travel + 0.8 * sin(travel * 5 * .pi), turn: 7 - 5 * travel)
            pen.shape(ink.stone, [(0, -6), (9, -6), (16, -21), (11, -21)])
            pen.shape(ink.roof, [(8.6, -16), (13.6, -16), (16, -21), (11, -21)])
            pen.bar(ink.slope, 6, -13.6, 11, 3.6)
            propeller(pen.moved(17.6, -11.8), ink, travel)
            pen.shape(ink.stone, [(-22, -3), (-15, -3), (-12, -8), (-16, -8)])
            pen.wire(ink.ridge, 1.2, [(-1, 3), (-3.6, 8)])
            pen.wire(ink.ridge, 1.2, [(14.6, 2.6), (15.6, 8)])
            pen.blob(
                ink.pale,
                [(-25, -3.6), (-12, -4.8), (4, -6), (13, -5.4), (20, -1.4), (22, 1), (17, 3.6), (4, 4), (-10, 1)])
            pen.shape(ink.stone, [(-18, -1), (-8, 1), (4, 3), (18, 2.6), (12, 4), (2, 4), (-10, 1.4)])
            pen.shape(ink.pale, [(-26, -3), (-17, -3), (-22, -16), (-27, -16)])
            pen.shape(ink.roof, [(-25.4, -8), (-19, -8), (-20.4, -11.6), (-26, -11.6)])
            pen.shape(ink.accent, [(-26.4, -12.6), (-20.8, -12.6), (-22, -16), (-27, -16)])
            pen.shape(ink.roof, [(-22, -1.6), (18.4, -0.2), (21, 1), (4, 1.2)])
            pen.shape(ink.accent, [(-14, -0.4), (4, 1.2), (20, 1), (16, 2.2), (2, 2.2)])
            pen.boxes(ink.deep, [-10, -6.4, -2.8, 0.8, 4.4], CGRect(x: 0, y: -4, width: 2.2, height: 2.4))
            pen.shape(ink.deep, [(9.6, -5), (13, -5), (18, -1.6), (10, -1.6)])
            for (across, level) in [(-3.8, 9.0), (15.8, 9.0)] {
                pen.oval(ink.deep, across, level, 4.6, 4.6)
                pen.oval(ink.stone, across, level, 1.7, 1.7)
            }
            pen.shape(ink.pale, [(-1, -7), (9, -7), (4, 12), (-2.4, 12)])
            pen.shape(ink.haze, [(-1, -7), (2, -7), (-0.6, 12), (-2.4, 12)])
            pen.shape(ink.roof, [(-1.9, 7), (5.3, 7), (4, 12), (-2.4, 12)])
            pen.bar(ink.slope, 0.6, 0, 11.4, 4)
            propeller(pen.moved(12.6, 2), ink, travel + 0.03)
            pen.shape(ink.stone, [(-26, -3), (-18, -3), (-22, 2), (-27, 2)])
        }

        private static func propeller(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk, _ travel: Double) {
            let blade = 6.4 * abs(cos(travel * 26 * .pi)) + 1.4
            pen.shape(ink.ridge, [(-0.8, 0), (0, -blade), (0.8, 0), (0, blade)])
            pen.oval(ink.accent, 0.4, 0, 2.2, 2.2)
        }
    }
#endif
