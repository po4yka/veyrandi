#if os(iOS)
    import SwiftUI

    enum NativeCubaScene {
        static let castle = NativeCaribbeanPen.layer { pen, ink in
            pen.tower(ink.pale, ink.stone, CGRect(x: 144, y: 26, width: 13, height: 40), taper: 1.6)
            for top in [34.0, 46.0] { pen.box(ink.deep, 148.6, top, 2.4, 5) }
            pen.box(ink.ridge, 143, 24, 15, 2.4)
            pen.box(ink.pale, 146.4, 16.6, 8.2, 7.6)
            for mullion in [148.6, 151.6] { pen.box(ink.ridge, mullion, 16.6, 1, 7.6) }
            pen.context.dome(150.5, base: 17, width: 10.4, height: 5.4, ink.roof)
            pen.box(ink.roof, 150, 8, 1, 4.4)
            pen.shape(ink.slope, [(130, 80), (134, 57), (220, 50), (220, 90)])
            pen.shape(ink.stone, [(133.6, 59), (134, 56), (220, 49), (220, 52)])
            pen.shape(ink.pale, [(102, 108), (111, 74), (148, 69), (154, 108)])
            pen.shape(ink.stone, [(148, 69), (170, 76), (174, 108), (154, 108)])
            pen.shape(ink.pale, [(170, 108), (170, 66), (200, 60), (204, 108)])
            pen.shape(ink.stone, [(200, 60), (220, 66), (220, 108), (204, 108)])
            pen.shape(ink.ridge, [(110.2, 77.6), (110.7, 75.8), (148.3, 70.8), (148.6, 72.6)])
            pen.shape(ink.ridge, [(148.6, 72.6), (148.3, 70.8), (170, 77.6), (170, 79.4)])
            pen.shape(ink.ridge, [(170, 69.6), (170, 67.8), (200.2, 61.8), (200.3, 63.6)])
            pen.shape(ink.ridge, [(200.3, 63.6), (200.2, 61.8), (220, 67.8), (220, 69.6)])
            pen.shape(ink.stone, [(107.6, 75.6), (115.4, 75.6), (112.4, 81)])
            pen.box(ink.pale, 108, 67, 7, 9)
            pen.box(ink.deep, 110.6, 69.6, 1.8, 3.6)
            pen.context.dome(111.5, base: 67.4, width: 8.6, height: 5, ink.stone)
            for place in [(124.0, 80.0), (135.0, 78.6), (180.0, 73.0), (190.0, 71.0)] {
                pen.box(ink.deep, place.0, place.1, 3.4, 3.4)
            }
        }

        static let sea = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.ridge, [(74, 132), (90, 112), (104, 104), (132, 101), (160, 104), (190, 98), (220, 100)])
            for points in [
                [(96.0, 112.0), (106.0, 105.0), (124.0, 103.0), (116.0, 110.0)],
                [(140.0, 110.0), (150.0, 104.5), (168.0, 106.0), (156.0, 111.0)],
                [(182.0, 108.0), (192.0, 100.0), (210.0, 101.0), (200.0, 108.0)],
            ] { pen.shape(ink.mid, points) }
            pen.sea(ink.mid, top: 110, from: 22)
            for (across, width) in [(84.0, 26.0), (112.0, 30.0), (150.0, 26.0), (188.0, 34.0)] {
                pen.oval(ink.pale, across, 110.4, width, 3.4)
            }
            pen.ripples([(56, 115, 16), (100, 116, 20), (166, 115, 18)])
        }

        static let promenade = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.stone, [(14, 130), (24, 119), (220, 119), (220, 130)])
            pen.shape(ink.pale, [(21.4, 122), (24.6, 118), (220, 118), (220, 122)])
            for joint in 0..<10 { pen.box(ink.slope, 36 + Double(joint) * 20, 122, 0.9, 7) }
            for across in [70.0, 206.0] {
                pen.box(ink.deep, across - 0.8, 92, 1.6, 30)
                pen.line(
                    ink.deep, 1.1,
                    [(across - 7, 92), (across - 5, 89.6), (across, 91.6), (across + 5, 89.6), (across + 7, 92)])
                pen.oval(ink.accent, across - 7, 94, 4.4, 4.4)
                pen.oval(ink.accent, across + 7, 94, 4.4, 4.4)
            }
            pen.context.ground(ink)
        }

        static func convertible(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(46 + 104 * travel, 129.4)
            pen.shape(ink.pale, [(13, -11), (17, -18), (28, -18), (34, -11)])
            pen.shape(ink.deep, [(15.4, -11.4), (18.4, -16.4), (22.4, -16.4), (22.4, -11.4)])
            pen.shape(ink.deep, [(24, -11.4), (24, -16.4), (27.4, -16.4), (31.6, -11.4)])
            pen.shape(
                ink.accent,
                [
                    (0, -4), (0.6, -9), (-1.6, -14), (4, -12.6), (12, -11.6), (35, -11.6), (45, -9.8), (48, -7.6),
                    (48, -3.4), (0, -3.4),
                ])
            pen.shape(ink.pale, [(1, -8.6), (30, -8.6), (45, -7), (30, -7), (1, -6.6)])
            pen.box(ink.pale, -1.4, -4.4, 5, 1.6)
            pen.box(ink.pale, 43.6, -4.4, 5.4, 1.6)
            pen.oval(ink.pale, 46, -7.8, 2.6, 3)
            for wheel in [9.5, 37.5] {
                pen.oval(ink.deep, wheel, -3.4, 8, 8)
                pen.oval(ink.pale, wheel, -3.4, 4.2, 4.2)
            }
        }
    }

    enum NativeDominicanRepublicScene {
        static let palms = NativeCaribbeanPen.layer { pen, ink in
            pen.context.sun(CGPoint(x: 152, y: 68), radius: 24, ink)
            pen.royalPalm(98, base: 124, height: 76)
            pen.royalPalm(215, base: 124, height: 96)
            for (across, width) in [(76.0, 30.0), (204.0, 40.0)] { pen.bush(across, 124, width) }
        }

        static let palace = NativeCaribbeanPen.layer { pen, ink in
            pen.box(ink.stone, 118, 66, 70, 56)
            for (left, width) in [(96.0, 24.0), (186.0, 24.0)] {
                pen.context.wall(CGRect(x: left, y: 60, width: width, height: 62), ink)
                pen.box(ink.haze, left - 1.4, 58, width + 2.8, 3)
                pen.box(ink.mid, left - 1.4, 61, width + 2.8, 0.9)
                pen.box(ink.mid, left, 90, width, 1.4)
                pen.box(ink.deep, left + 9, 71, 6, 10)
                pen.box(ink.pale, left + 11.6, 71, 0.9, 10)
                pen.box(ink.deep, left + 9.6, 98, 4.8, 7)
            }
            pen.box(ink.haze, 120, 63.4, 66, 3)
            for (top, height) in [(70.0, 19.0), (95.0, 27.0)] {
                pen.box(ink.pale, 120, top - 3.4, 66, height + 3.4)
                pen.context.arches(CGRect(x: 121, y: top, width: 64, height: height), count: 5, ink.ridge)
            }
            for baluster in 0..<16 { pen.box(ink.pale, 122.4 + Double(baluster) * 4, 83.4, 1.4, 5.6) }
            pen.box(ink.pale, 121, 82.4, 64, 1.4)
            pen.box(ink.mid, 120, 89, 66, 2)
        }

        static let plaza = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.slope, [(28, 132), (46, 122), (220, 122), (220, 132)])
            pen.shape(ink.stone, [(46, 122), (220, 122), (220, 123.6), (43, 123.6)])
            for (left, width) in [(70.0, 22.0), (118.0, 30.0), (176.0, 26.0)] {
                pen.box(ink.stone, left, 126, width, 0.9)
            }
            pen.context.ground(ink)
        }

        static func carriage(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink).moved(48 + 100 * travel, 129)
            let step = 2.6 * sin((1 - travel) * 12 * .pi + 0.9)
            pen.shape(ink.deep, [(1, -26), (4, -30), (20, -30), (24, -26)])
            pen.box(ink.deep, 3, -27, 1.2, 14)
            pen.box(ink.deep, 19.6, -27, 1, 14)
            pen.blob(
                ink.accent, [(0, -17), (6, -16), (9, -11.4), (17, -11.4), (20, -16), (25, -15), (22, -7), (5, -7)])
            pen.wire(ink.deep, 1.1, [(22, -9), (40, -12)])
            for (across, radius) in [(6.0, 6.4), (20.0, 4.6)] {
                let wheel = Path(
                    ellipseIn: CGRect(x: across - radius, y: -radius * 2, width: radius * 2, height: radius * 2))
                pen.context.stroke(wheel, with: .color(ink.deep), lineWidth: 1.4)
                for spoke in 0..<3 {
                    let angle = Double(spoke) * .pi / 3 + travel * 14
                    let reach = CGPoint(x: cos(angle) * radius, y: sin(angle) * radius)
                    pen.wire(
                        ink.deep, 0.8, [(across - reach.x, -radius - reach.y), (across + reach.x, -radius + reach.y)])
                }
            }
            horse(pen.moved(44, 0), step)
        }

        private static func horse(_ pen: NativeCaribbeanPen, _ step: Double) {
            let coat = pen.ink.roof
            for (hip, side) in [(-6.0, 1.0), (-4.0, -1.0), (6.0, -1.0), (7.6, 1.0)] {
                pen.wire(coat, 1.8, [(hip, -12), (hip + side * step * 0.5 + 0.6, -6), (hip + side * step, 0)])
            }
            pen.blob(coat, [(-9, -15), (-5, -18), (4, -17), (9, -19), (10, -13), (4, -10), (-6, -10.4)])
            pen.shape(coat, [(4, -17), (10, -26), (14, -25), (10.4, -13)])
            pen.shape(coat, [(9.4, -27), (11, -29.6), (12.4, -27.4), (18.6, -22), (17, -20), (12, -22)])
            pen.line(pen.ink.deep, 1.8, [(5, -18), (8, -23), (10.4, -27)])
            pen.line(pen.ink.deep, 1.7, [(-9, -15.6), (-12, -13), (-12, -7)])
        }
    }
#endif
