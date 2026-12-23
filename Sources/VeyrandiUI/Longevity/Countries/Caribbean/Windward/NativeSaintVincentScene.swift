#if os(iOS)
    import SwiftUI

    enum NativeSaintVincentScene {
        static let volcano = NativeCaribbeanPen.layer { pen, ink in
            let cone = Path.polygon([
                (58, 124), (76, 112), (92, 96), (106, 78), (118, 64), (126, 57), (133, 60), (142, 56), (152, 60),
                (160, 57),
                (174, 72), (190, 84), (220, 94), (220, 124),
            ])
            pen.fill(ink.slope, cone)
            let face = pen.within(cone)
            face.shape(ink.mid, [(140, 50), (146, 70), (138, 88), (150, 104), (146, 124), (222, 124), (222, 50)])
            face.shape(ink.stone, [(104, 82), (124, 56), (128, 60), (120, 76), (104, 98), (86, 114), (82, 108)])
            face.shape(
                ink.ridge, [(128, 60), (134, 61.4), (142, 57.4), (152, 61.4), (158, 58.6), (150, 65), (138, 66)])
            let foot = Path.caribbeanLand([
                (62, 124), (80, 114), (98, 108), (116, 100), (134, 98), (160, 104), (220, 100),
            ])
            pen.fill(ink.leaf, foot)
            pen.within(foot).shape(
                ink.caribbeanShade, [(112, 98), (122, 110), (116, 126), (220, 126), (220, 96), (140, 96)])
            pen.grove([(88, 118, 18), (102, 114, 18), (118, 110, 18)])
        }

        static let cathedral = NativeCaribbeanPen.layer { pen, ink in
            campanile(pen, ink)
            pen.shape(ink.ridge, [(150, 121), (150, 82), (164, 66), (190, 66), (190, 121)])
            pen.shape(ink.roof, [(147, 84), (163, 64), (190, 64), (190, 68), (165, 68), (150, 86)])
            pen.stones(ink.mid, CGRect(x: 151, y: 84, width: 38, height: 35), course: 4.2, block: 5)
            pen.oval(ink.pale, 169, 81, 12, 12)
            pen.oval(ink.deep, 169, 81, 9, 9)
            for angle in 0..<3 {
                let turn = Double(angle) * .pi / 3
                pen.wire(
                    ink.pale, 0.9,
                    [(169 - 4.4 * cos(turn), 81 - 4.4 * sin(turn)), (169 + 4.4 * cos(turn), 81 + 4.4 * sin(turn))])
            }
            pen.box(ink.pale, 150, 91, 40, 1.4)
            pen.arches(ink.pale, [152, 159, 166, 173, 180], CGRect(x: 0, y: 94, width: 6, height: 10.4))
            pen.arches(ink.deep, [153.2, 160.2, 167.2, 174.2, 181.2], CGRect(x: 0, y: 95.4, width: 3.6, height: 9))
            pen.box(ink.pale, 150, 105, 40, 1.2)
            pen.arches(ink.pale, [153, 175], CGRect(x: 0, y: 108, width: 9, height: 13))
            pen.arches(ink.deep, [154.6, 176.6], CGRect(x: 0, y: 109.8, width: 5.8, height: 11.2))
            pen.arch(ink.pale, 163, 106.6, 11.4, 14.4)
            pen.arch(ink.roof, 164.8, 108.8, 7.8, 12.2)
            pen.box(ink.deep, 168.3, 109, 0.9, 12)
            spire(pen, ink)
            pen.grove([(147, 122, 12), (216, 122, 14)])
        }

        private static func campanile(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.mid, 134, 58, 17, 63)
            pen.box(ink.ridge, 145, 58, 6, 63)
            pen.stones(ink.slope, CGRect(x: 135, y: 80, width: 10, height: 38), course: 4.2, block: 4)
            pen.quoins(ink.stone, 134, 76, 44, side: 1)
            for level in [74.0, 92.0] { pen.box(ink.pale, 133, level, 19, 1.5) }
            pen.arches(ink.pale, [135.6, 143], CGRect(x: 0, y: 61.6, width: 6, height: 11.4))
            pen.arches(ink.deep, [136.8, 144.2], CGRect(x: 0, y: 63, width: 3.6, height: 10))
            pen.arch(ink.deep, 140.4, 80, 4, 9)
            pen.arch(ink.deep, 140.4, 97, 4, 9)
            pen.box(ink.pale, 132.6, 56, 19.8, 2.4)
            pen.shape(ink.roof, [(132, 56.4), (142.5, 44), (153, 56.4)])
            pen.shape(ink.roof.mix(with: ink.deep, by: 0.3), [(142.5, 44), (153, 56.4), (145, 56.4)])
            pen.box(ink.ridge, 142, 39.6, 1.1, 5)
        }

        private static func spire(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.box(ink.mid, 188, 48, 24, 73)
            pen.box(ink.ridge, 203, 48, 9, 73)
            pen.stones(ink.slope, CGRect(x: 189, y: 56, width: 14, height: 62), course: 4.4, block: 5)
            pen.quoins(ink.stone, 188, 52, 66, side: 1)
            for level in [66.0, 86.0, 104.0] { pen.box(ink.pale, 186.8, level, 26.4, 1.6) }
            for (left, top, height) in [
                (190.6, 52.0, 12.0), (201.0, 52.0, 12.0), (190.6, 71.0, 13.0), (201.0, 71.0, 13.0),
            ] {
                pen.arch(ink.pale, left, top, 8, height)
                pen.arch(ink.deep, left + 1.4, top + 1.6, 5.2, height - 1.6)
            }
            pen.oval(ink.pale, 200, 95.4, 9.4, 9.4)
            pen.oval(ink.deep, 200, 95.4, 6.8, 6.8)
            pen.arch(ink.pale, 194, 107, 12, 14)
            pen.arch(ink.deep, 195.8, 109, 8.4, 12)
            pen.box(ink.pale, 186.4, 45.6, 27.2, 2.8)
            pen.shape(ink.mid, [(192, 45.6), (200, 14), (208, 45.6)])
            pen.shape(ink.ridge, [(200, 14), (208, 45.6), (201.6, 45.6)])
            for (level, half) in [(24.0, 2.6), (31.0, 4.4), (38.0, 6.2)] {
                pen.box(ink.stone, 200 - half, level, half * 2, 1)
            }
            for across in [189.4, 210.6] {
                pen.box(ink.slope, across - 1.8, 38, 3.6, 7.8)
                pen.shape(ink.pale, [(across - 2.6, 38.2), (across, 30.6), (across + 2.6, 38.2)])
            }
            pen.box(ink.ridge, 199.5, 9, 1.1, 6)
            pen.box(ink.ridge, 198, 10.8, 4.1, 1.1)
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            pen.coconut(123, base: 122, height: 40, lean: -6)
            pen.box(ink.stone, 104, 120.4, 116, 3)
            pen.box(ink.slope, 104, 123.4, 116, 1.6)
            pen.shape(ink.stone, [(96, 125), (104, 120.4), (106, 125)])
            pen.sea(ink.caribbeanLagoon, top: 122, from: 18)
            pen.box(ink.stone, 106, 119.8, 114, 2.4)
            pen.boxes(ink.ridge, [112, 132, 152, 172, 192, 212], CGRect(x: 0, y: 116.8, width: 2.2, height: 3.2))
            pen.swell(ink.slope, [(36, 125.4, 30), (108, 125, 40), (166, 127, 40)])
            pen.ripples([(36, 128, 12), (128, 128, 12), (190, 124.8, 12)])
            pen.context.ground(ink)
        }

        static func whaleboat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sea = NativeCaribbeanPen(context: context, ink: ink).moved(46 + 40 * travel, 126.2)
            let roll = 2.6 * sin(travel * 4 * .pi), belly = 1.4 * sin(travel * 5 * .pi)
            sea.surf(-34 - 8 * travel, -17, 0.8, height: 1.4)
            let pen = sea.moved(0, 0.5 * sin(travel * 6 * .pi), turn: -2 + roll)
            let main = Path { path in
                path.move(to: CGPoint(x: 3.4, y: -8))
                path.addLine(to: CGPoint(x: 4, y: -36))
                path.addLine(to: CGPoint(x: -14, y: -45))
                path.addQuadCurve(to: CGPoint(x: -20, y: -9), control: CGPoint(x: -20 - belly, y: -26))
                path.addQuadCurve(to: CGPoint(x: 3.4, y: -8), control: CGPoint(x: -8, y: -6 - belly))
            }
            pen.fill(ink.pale, main)
            let cloth = pen.within(main)
            cloth.shape(ink.stone, [(-24, -30), (-11, -27), (-12, -4), (-24, -4)])
            cloth.box(ink.haze, -22, -24, 28, 0.9)
            cloth.box(ink.haze, -22, -16, 28, 0.9)
            pen.shape(ink.haze, [(6.4, -35), (13 + belly, -22), (21, -8.6), (7, -9)])
            pen.shape(ink.pale, [(6.4, -35), (9, -22), (10, -9), (7, -9)])
            pen.wire(ink.ridge, 1, [(3.6, -10), (-14, -45)])
            pen.wire(ink.ridge, 1.8, [(5, -4), (5, -38)])
            pen.wire(ink.ridge, 1.1, [(-12, -7), (-22, -1)])
            pen.shape(ink.accent, [(-24, -11), (-15, -7), (0, -5.6), (15, -7), (25, -12), (18, 0.4), (-17, 0.4)])
            pen.shape(
                ink.pale,
                [
                    (-23.4, -9.4), (-15, -5.8), (0, -4.4), (15, -5.8), (24, -10.2), (22.4, -7.4), (0, -2.6),
                    (-21.6, -6.8),
                ])
            pen.shape(ink.roof, [(-18.6, -2), (19.4, -2), (18, 0.4), (-17, 0.4)])
            pen.boxes(ink.ridge, [-9, -1, 9], CGRect(x: 0, y: -7, width: 3, height: 1.4))
            sea.surf(-19, 20, 1.6, height: 1.4)
        }
    }
#endif
