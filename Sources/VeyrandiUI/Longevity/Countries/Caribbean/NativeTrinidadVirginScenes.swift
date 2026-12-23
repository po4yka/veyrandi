#if os(iOS)
    import SwiftUI

    enum NativeTrinidadScene {
        static let range = NativeCaribbeanPen.layer { pen, ink in
            pen.context.sun(CGPoint(x: 118, y: 56), radius: 18, ink)
            pen.land(
                ink.slope, [(56, 132), (80, 104), (104, 88), (126, 78), (148, 64), (170, 54), (190, 58), (220, 44)])
            pen.land(ink.mid, [(40, 132), (66, 114), (96, 104), (128, 96), (160, 86), (190, 82), (220, 76)])
        }

        static let mangrove = NativeCaribbeanPen.layer { pen, ink in
            for (trunk, top) in [(116.0, 84.0), (146.0, 72.0), (178.0, 66.0), (208.0, 62.0)] {
                pen.line(ink.deep, 3, [(trunk, 104), (trunk + 1, 94), (trunk, top)])
                pen.line(ink.deep, 1.8, [(trunk, 96), (trunk + 7, 86), (trunk + 11, top + 4)])
                for (reach, start) in [
                    (-14.0, 100.0), (-9.0, 96.0), (9.0, 98.0), (14.0, 101.0), (-4.0, 102.0), (4.6, 103.0),
                ] {
                    pen.line(
                        ink.deep, 1.5,
                        [
                            (trunk, start), (trunk + reach * 0.6, start + 1.4), (trunk + reach * 0.92, start + 9),
                            (trunk + reach, 122),
                        ])
                }
            }
            for (across, level, width, height) in [
                (106.0, 90.0, 30.0, 16.0), (124.0, 80.0, 36.0, 22.0), (146.0, 68.0, 40.0, 28.0),
                (172.0, 58.0, 44.0, 32.0),
                (202.0, 50.0, 48.0, 36.0), (160.0, 80.0, 44.0, 18.0), (192.0, 76.0, 56.0, 22.0),
                (218.0, 68.0, 24.0, 24.0),
            ] { pen.oval(ink.leaf, across, level, width, height) }
            for (across, level, width) in [
                (140.0, 62.0, 22.0), (166.0, 51.0, 24.0), (198.0, 41.0, 26.0), (120.0, 76.0, 18.0),
            ] {
                pen.oval(ink.caribbeanLeaf, across, level, width, 8)
            }
            for (across, level, flip) in [
                (150.0, 74.0, false), (170.0, 62.0, true), (186.0, 72.0, false), (204.0, 56.0, true),
                (128.0, 84.0, true),
                (212.0, 74.0, false),
            ] {
                let place = pen.moved(across, level, scale: 0.72)
                roosting(flip ? place.mirrored() : place)
            }
        }

        private static func roosting(_ pen: NativeCaribbeanPen) {
            let scarlet = pen.ink.caribbeanCoral
            pen.wire(scarlet, 1.2, [(0, 0), (0.6, 7)])
            pen.blob(scarlet, [(-8, 1), (-3, -5), (4, -5.4), (5, 0), (0, 2.4)])
            pen.line(scarlet, 2.2, [(3, -3), (6, -7), (5, -10.4)])
            pen.oval(scarlet, 5.6, -11, 4.6, 4)
            pen.line(pen.ink.pale, 1.1, [(7, -11.4), (11, -10.4), (12.6, -6.6)])
        }

        static let swamp = NativeCaribbeanPen.layer { pen, ink in
            pen.sea(ink.caribbeanLagoon, top: 117, from: 18)
            for (left, top, width) in [(104.0, 120.0, 26.0), (138.0, 122.0, 30.0), (178.0, 120.0, 34.0)] {
                pen.bar(ink.caribbeanShade, left, top, width, 1.8)
            }
            pen.ripples([(42, 122, 14), (76, 125, 18), (128, 126, 16), (172, 126, 20)])
            pen.wire(ink.caribbeanCoral, 1.1, [(74, 112), (73, 125)])
            pen.wire(ink.caribbeanCoral, 1.1, [(77, 112), (78, 125)])
            roosting(pen.moved(75, 110, scale: 1.3))
            pen.context.ground(ink)
        }

        static func ibises(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
            for (index, start) in [(0.0, 0.0, 1.0), (-20.0, 11.0, 0.86), (-35.0, -7.0, 0.8)].enumerated() {
                let bird = pen.moved(82 + 54 * travel + start.0, 64 - 34 * travel + start.1, scale: start.2, turn: -10)
                let lift = 3 + 8 * NativeCaribbeanPen.flap(travel, phase: Double(index) * 0.5)
                bird.wire(ink.caribbeanCoral, 0.9, [(-7, 0.6), (-13, 1.6)])
                bird.shape(ink.caribbeanCoral, [(4, -1), (4, -6 - lift * 0.5), (0, -10 - lift * 0.8), (-3, -1)])
                bird.blob(ink.caribbeanCoral, [(-8, 0), (-2, -2.8), (5, -2.2), (7, 0), (3, 2.6), (-4, 2)])
                bird.line(ink.caribbeanCoral, 2, [(5, -0.8), (9, -1.6), (12, -1)])
                bird.oval(ink.caribbeanCoral, 12.4, -1, 4.2, 3.6)
                bird.line(ink.ridge, 1.1, [(14, -1), (18, 0), (20, 3)])
                bird.shape(
                    ink.roof, [(4, -1), (0, -5 - lift * 0.6), (-11, -9 - lift), (-9, -4 - lift * 0.4), (-6, -1)])
                bird.shape(ink.deep, [(-6.4, -7.2 - lift * 0.84), (-11, -9 - lift), (-10, -6.4 - lift * 0.7)])
            }
        }
    }

    enum NativeVirginGordaScene {
        static let bay = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.slope, [(72, 132), (90, 100), (108, 88), (126, 80), (146, 86), (170, 98), (220, 104)])
            pen.land(ink.leaf, [(130, 132), (146, 84), (168, 62), (196, 54), (220, 58)])
            pen.context.palm(150, base: 90, height: 54, lean: -8, ink)
            pen.context.palm(208, base: 80, height: 56, lean: -5, ink)
            pen.sea(ink.caribbeanLagoon, top: 107, from: 14)
            pen.ripples([(40, 113, 16), (92, 111, 18), (66, 121, 20), (110, 125, 14)])
        }

        static let boulders = NativeCaribbeanPen.layer { pen, ink in
            boulder(pen, CGRect(x: 172, y: 40, width: 46, height: 40), turn: 14)
            boulder(pen, CGRect(x: 148, y: 62, width: 42, height: 44), turn: -10)
            pen.shape(ink.deep, [(170, 128), (174, 96), (186, 80), (198, 92), (202, 128)])
            boulder(pen, CGRect(x: 188, y: 72, width: 48, height: 58), turn: 8)
            boulder(pen, CGRect(x: 134, y: 92, width: 46, height: 42), turn: 6)
        }

        private static func boulder(_ canvas: NativeCaribbeanPen, _ frame: CGRect, turn: Double) {
            let ink = canvas.ink, half = frame.width / 2, rise = frame.height / 2
            let pen = canvas.moved(frame.midX, frame.midY, turn: turn)
            let stone = Path.caribbeanCurve(
                [
                    (-half, rise * 0.1), (-half * 0.78, -rise * 0.68), (-half * 0.1, -rise), (half * 0.68, -rise * 0.8),
                    (half, 0), (half * 0.8, rise * 0.74), (0, rise), (-half * 0.8, rise * 0.76),
                ], closed: true)
            pen.fill(ink.stone, stone)
            let inner = pen.within(stone)
            inner.blob(
                ink.mid,
                [
                    (half * 0.5, -rise * 1.2), (half * 0.4, -rise * 0.1), (-half * 0.3, rise * 0.62),
                    (-half, rise * 0.9), (0, rise * 1.5), (half * 1.4, rise), (half * 1.3, -rise),
                ])
            inner.blob(
                ink.pale,
                [
                    (-half * 0.8, -rise * 0.1), (-half * 0.62, -rise * 0.72), (0, -rise * 0.86),
                    (half * 0.2, -rise * 0.6), (-half * 0.36, -rise * 0.34),
                ])
        }

        static let shore = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.caribbeanSand, [(104, 132), (130, 126), (160, 124), (190, 122), (220, 123)])
            for (across, level, width) in [(122.0, 126.0, 20.0), (184.0, 125.0, 24.0)] {
                pen.oval(ink.stone, across, level, width, width * 0.62)
                pen.oval(ink.pale, across - width * 0.12, level - width * 0.12, width * 0.5, width * 0.2)
            }
            pen.oval(ink.pale, 108, 129, 24, 2.4)
            pen.context.ground(ink)
        }

        static func catamaran(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(46 + 40 * travel, 120, turn: 1.4 * sin((1 - travel) * 8))
            pen.blob(ink.pale, [(16, -61), (15, -30), (15.4, -13), (-4, -12), (0, -36), (8, -56)])
            pen.shape(ink.slope, [(-3.6, -20), (15.2, -22), (15.4, -20.6), (-4, -18.6)])
            pen.shape(ink.slope, [(-0.8, -34), (15, -37), (15, -35.6), (-1.2, -32.6)])
            pen.shape(ink.accent, [(19, -56), (38, -9), (20, -12)])
            pen.wire(ink.deep, 1.4, [(17.4, -9), (17.4, -63)])
            pen.shape(ink.pale, [(1, -8), (4, -13), (24, -13), (28, -8)])
            pen.shape(ink.deep, [(5, -9), (6.6, -12), (22, -12), (24.6, -9)])
            pen.shape(ink.stone, [(0, -6), (43, -7.4), (40, -2), (4, -2)])
            pen.shape(ink.haze, [(-5, -7), (40, -8), (36, 0), (-2, 0)])
            pen.shape(ink.accent, [(-4.4, -5), (38.8, -5.8), (38, -4), (-3.8, -3.2)])
        }
    }
#endif
