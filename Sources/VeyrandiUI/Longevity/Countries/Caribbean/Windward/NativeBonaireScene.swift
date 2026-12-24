#if os(iOS)
    import SwiftUI

    enum NativeBonaireScene {
        static let salt = NativeCaribbeanPen.layer { pen, ink in
            for (left, right, top) in [(40.0, 104.0, 98.0), (74.0, 150.0, 86.0), (108.0, 186.0, 92.0)] {
                let peak = (left + right) / 2, base = 118.0, drop = base - top
                let pile = Path.caribbeanCurve([
                    (left, base), (left + drop * 0.7, base - drop * 0.46), (peak - 4, top + 1.6), (peak, top),
                    (peak + 4, top + 1.6), (right - drop * 0.7, base - drop * 0.46), (right, base),
                ])
                pen.fill(ink.pale, pile)
                pen.within(pile).shape(
                    ink.stone,
                    [(peak + 1, top - 2), (peak + drop * 0.5, base + 1), (right, base + 1), (right, top - 2)])
                for (part, reach) in [(-0.5, 0.86), (-0.22, 0.6), (0.62, 0.92)] {
                    pen.within(pile).wire(
                        ink.haze, 0.9,
                        [(peak + part * 5, top + drop * 0.26), (peak + part * drop * 1.4, top + drop * reach)])
                }
            }
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.ridge, [(28, 121), (40, 117.4), (150, 117.4), (150, 121)])
            pen.land(ink.caribbeanSand, [(124, 132), (140, 117), (160, 112), (184, 109), (220, 108)])
            keeper(pen, ink)
            tower(pen, ink)
            pen.land(ink.accent.mix(with: ink.pale, by: 0.44), [(134, 132), (152, 118.6), (180, 115), (220, 114.4)])
            for (across, level, size) in [(150.0, 116.4, 7.0), (171.0, 114.0, 9.0), (214.0, 113.4, 9.0)] {
                pen.oval(ink.stone, across, level, size, size * 0.56)
                pen.oval(ink.pale, across - size * 0.12, level - size * 0.1, size * 0.5, size * 0.2)
            }
        }

        static let pans = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanRose, top: 118.6, from: 20)
            pen.shape(ink.pale, [(39, 118.6), (220, 118.6), (220, 120.4), (34, 120.4)])
            pen.shape(
                ink.caribbeanCoral.mix(with: ink.pale, by: 0.28), [(140, 129), (152, 123.4), (220, 123.4), (220, 129)])
            pen.shape(ink.pale, [(141, 128.6), (153, 122.6), (155, 122.6), (143.4, 128.6)])
            pen.ripples([(48, 124.6, 14), (112, 123, 16), (170, 126, 16), (196, 125, 12)])
            pen.context.ground(ink)
            standing(pen.moved(84, 126.6, scale: 1.06))
            standing(pen.moved(108, 128.4, scale: 0.9).mirrored())
            feeding(pen.moved(130, 126.4, scale: 0.86))
        }

        private static func tower(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            let frame = CGRect(x: 180, y: 41, width: 21, height: 72)
            pen.tower(ink.pale, ink.stone, frame, taper: 3.2)
            pen.shape(ink.roof, [(187, 113), (187.8, 46), (192, 46), (192.6, 113)])
            for level in stride(from: 50.0, to: 100, by: 9.6) {
                pen.box(ink.deep, 188.6, level, 2.8, 4.6)
                pen.box(ink.pale, 188, level + 5, 4, 0.9)
            }
            pen.shape(ink.roof, [(179, 113), (180, 104.6), (201, 104.6), (202, 113)])
            pen.shape(
                ink.caribbeanCoral.mix(with: ink.deep, by: 0.3), [(193, 113), (193, 104.6), (201, 104.6), (202, 113)])
            pen.arch(ink.deep, 187.6, 106, 4.8, 7)
            pen.shape(ink.pale, [(183, 43), (180.6, 39), (200.4, 39), (198, 43)])
            pen.box(ink.stone, 179, 37.6, 23, 2)
            pen.balusters(ink.ridge, 179.6, 32.8, 21.8, 5)
            pen.box(ink.pale, 185.6, 26, 9.8, 11.8)
            for post in [187.6, 190.1, 192.6] { pen.box(ink.ridge, post, 27, 0.9, 9.4) }
            pen.box(ink.ridge, 184.6, 25.4, 11.8, 1.6)
            pen.context.dome(190.5, base: 25.6, width: 11, height: 6, ink.roof)
            pen.box(ink.roof, 190, 15.6, 1, 5)
        }

        private static func keeper(_ pen: NativeCaribbeanPen, _ ink: NativeCountryInk) {
            pen.shape(ink.stone, [(142, 114), (142, 97), (148, 96), (153, 96.6), (153, 114)])
            pen.shape(ink.caribbeanSand, [(153, 114), (153, 95), (164, 85), (167, 86.4), (178, 96), (178, 114)])
            pen.shape(ink.slope, [(170, 114), (170, 89), (178, 96), (178, 114)])
            pen.shape(ink.mid, [(178, 114), (178, 97.4), (184, 98), (184, 114)])
            for (left, top) in [(145.0, 102.0), (156.4, 101.0), (172.4, 102.0)] { pen.box(ink.deep, left, top, 3.6, 5) }
            pen.box(ink.deep, 163, 100, 4.6, 13)
            pen.box(ink.pale, 161.8, 98.6, 7, 1.2)
            pen.stones(ink.haze, CGRect(x: 154, y: 104, width: 9, height: 9), course: 3, block: 4)
        }

        private static func standing(_ pen: NativeCaribbeanPen) {
            let coral = pen.ink.caribbeanCoral
            pen.wire(coral, 1.1, [(-1.4, -13), (-1.6, 0)])
            pen.wire(coral, 1.1, [(1.6, -13), (4, -7), (1.4, 0)])
            pen.blob(coral, [(-11, -13), (-7, -18.4), (0, -20.4), (6, -19), (7.4, -15), (1, -11.4), (-6, -11.4)])
            pen.blob(pen.ink.caribbeanRose, [(-11, -12.8), (-6, -17.4), (2, -18), (1, -14), (-5, -12.2)])
            pen.shape(pen.ink.deep, [(-11.4, -12.6), (-7, -14.4), (-4.6, -12.4)])
            pen.line(coral, 2.1, [(5.4, -17), (9.6, -21), (7.2, -26), (6, -31), (8.6, -34.6), (11.4, -34)])
            pen.oval(coral, 11, -33.8, 4.8, 3.8)
            pen.shape(pen.ink.pale, [(12.4, -35), (15.4, -33.4), (15, -31.4), (12.6, -32.4)])
            pen.shape(pen.ink.deep, [(15.4, -33.6), (16, -30), (14, -29.4), (14, -32)])
        }

        private static func feeding(_ pen: NativeCaribbeanPen) {
            let coral = pen.ink.caribbeanCoral
            pen.wire(coral, 1.1, [(-2, -13), (-2.4, 0)])
            pen.wire(coral, 1.1, [(2, -13), (1.6, 0)])
            pen.blob(coral, [(-10, -14), (-5, -19), (3, -19.6), (7.4, -15.6), (3, -11.6), (-5, -11.6)])
            pen.blob(pen.ink.caribbeanRose, [(-10, -13.6), (-4, -17.6), (3, -17), (0, -13)])
            pen.line(coral, 2, [(6, -16), (11, -17), (14, -12), (12.6, -6), (13.6, -2.6)])
            pen.oval(coral, 13.4, -2.8, 3.8, 4)
            pen.shape(pen.ink.deep, [(12, -1.8), (10, 0.4), (13, 0.2)])
        }

        static func flamingos(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
            for (across, level, scale, phase) in [
                (0.0, 0.0, 1.0, 0.0), (-35.0, 11.0, 0.8, 0.7), (-31.0, -13.0, 0.72, -0.9),
            ] {
                flying(
                    pen.moved(82 + 66 * travel + across, 62 - 18 * travel + level, scale: scale, turn: -5),
                    beat: NativeCaribbeanPen.flap(travel, phase: phase))
            }
        }

        private static func flying(_ pen: NativeCaribbeanPen, beat: Double) {
            let coral = pen.ink.caribbeanCoral, lift = -4 - 9 * beat
            pen.wing(
                pen.ink.caribbeanRose, tips: pen.ink.ridge, reach: 0.44,
                NativeCaribbeanWing(front: (6, -1), back: (-1, -1), wrist: (9, lift * 0.8), tip: (3, lift * 1.7 - 2)))
            pen.wire(coral, 1.1, [(-5, 0.4), (-20, 2.4)])
            pen.wire(coral, 1.1, [(-5, 1.2), (-19, 4)])
            pen.blob(coral, [(-6, 0), (0, -2.8), (7, -2), (8.4, 0), (2, 2.6), (-3, 2)])
            pen.line(coral, 1.9, [(7, -0.8), (13, 0.4), (19.6, -0.6)])
            pen.oval(coral, 20.6, -0.8, 4, 3.2)
            pen.shape(pen.ink.deep, [(22, -2), (25.6, 0.6), (23.6, 1.6), (21.8, 0.4)])
            pen.wing(
                coral, tips: pen.ink.deep, reach: 0.46,
                NativeCaribbeanWing(front: (5, -1), back: (-5, 0), wrist: (4, lift * 0.9), tip: (-6, lift * 1.8 - 1)))
        }
    }
#endif
