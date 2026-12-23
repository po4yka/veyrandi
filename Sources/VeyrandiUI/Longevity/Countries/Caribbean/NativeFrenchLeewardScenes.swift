#if os(iOS)
    import SwiftUI

    enum NativeSaintBarthelemyScene {
        static let hills = NativeCaribbeanPen.layer { pen, ink in
            pen.land(
                ink.slope, [(36, 132), (56, 116), (74, 98), (88, 88), (100, 92), (114, 104), (134, 114), (150, 132)])
            pen.land(
                ink.leaf, [(92, 132), (112, 108), (132, 88), (152, 62), (170, 46), (184, 42), (200, 50), (220, 60)])
            pen.land(
                ink.caribbeanShade, [(156, 132), (166, 104), (172, 78), (182, 62), (184, 42), (200, 50), (220, 60)])
            for (left, top) in [(140.0, 86.0), (158.0, 74.0), (152.0, 98.0), (172.0, 90.0)] {
                let frame = CGRect(x: left, y: top, width: 12, height: 8)
                pen.context.wall(frame, ink)
                pen.context.hip(frame, height: 5, ink.roof)
                pen.context.windows(frame.insetBy(dx: 1, dy: 1), columns: 2, rows: 1, ink.deep)
            }
            for (across, level) in [(134.0, 98.0), (168.0, 64.0), (148.0, 76.0)] {
                pen.oval(ink.caribbeanShade, across, level, 11, 8)
            }
        }

        static let harbour = NativeCaribbeanPen.layer { pen, ink in
            for (left, width, top, wall) in [
                (104.0, 22.0, 106.0, ink.pale), (128.0, 26.0, 102.0, ink.caribbeanSand), (156.0, 24.0, 105.0, ink.pale),
            ] {
                let frame = CGRect(x: left, y: top, width: width, height: 120 - top)
                pen.fill(wall, Path(frame))
                pen.context.hip(frame, height: 9, ink.roof)
                pen.context.windows(
                    CGRect(x: left + 1, y: top + 2, width: width - 2, height: 14), columns: 4, rows: 1, ink.leaf)
            }
            pen.shape(ink.stone, [(84, 122), (92, 118), (220, 118), (220, 122)])
            pen.sea(ink.caribbeanLagoon, top: 120, from: 18)
            for (across, height) in [(66.0, 34.0), (84.0, 40.0), (116.0, 30.0)] {
                pen.wire(ink.ridge, 1, [(across, 121), (across, 124 - height)])
                pen.wire(ink.ridge, 0.8, [(across, 118), (across + 9, 117)])
                pen.shape(ink.pale, [(across - 11, 120), (across + 12, 120), (across + 8, 125), (across - 8, 125)])
                pen.shape(ink.mid, [(across - 5, 120), (across - 3, 117.6), (across + 5, 117.6), (across + 7, 120)])
            }
        }

        static let belfry = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.ridge, [(172, 132), (178, 122), (190, 119), (220, 118), (220, 132)])
            pen.tower(ink.pale, ink.stone, CGRect(x: 185, y: 88, width: 28, height: 34), taper: 1.6)
            for (left, top) in [(189.0, 94.0), (196.0, 100.0), (188.0, 112.0), (199.0, 92.0)] {
                pen.box(ink.stone, left, top, 4.6, 1.5)
            }
            pen.context.arches(CGRect(x: 193, y: 104, width: 11, height: 18), count: 1, ink.deep)
            pen.box(ink.caribbeanMint, 188, 58, 22, 30)
            pen.box(ink.leaf, 201, 58, 9, 30)
            pen.box(ink.pale, 185.4, 86, 27.2, 2.8)
            pen.box(ink.pale, 187, 72, 24, 1.6)
            pen.oval(ink.deep, 197, 65.4, 9.6, 9.6)
            pen.oval(ink.pale, 197, 65.4, 7, 7)
            pen.wire(ink.deep, 0.9, [(197, 62.6), (197, 65.4), (199, 66.6)])
            pen.box(ink.deep, 193, 75.6, 8, 9.4)
            for slat in 0..<3 { pen.box(ink.caribbeanMint, 193, 77.6 + Double(slat) * 2.6, 8, 0.9) }
            pen.shape(ink.roof, [(184.6, 58.6), (197, 36), (209.4, 58.6)])
            pen.shape(ink.caribbeanCoral, [(197, 36), (209.4, 58.6), (201, 58.6)])
            pen.box(ink.deep, 196.5, 29, 1, 8)
            pen.context.ground(ink)
        }

        static func plane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeCaribbeanPen(context: context, ink: ink)
                .moved(66 + 50 * travel, 38 + 30 * travel, scale: 1.1, turn: 7 - 3 * travel)
            pen.shape(ink.accent, [(-23, -4), (-27, -15), (-21, -15), (-14, -5)])
            pen.shape(ink.ridge, [(-27, -5), (-29, -7), (-17, -7), (-18, -4)])
            pen.blob(ink.pale, [(-25, -4), (-12, -6), (8, -6.6), (17, -4), (21, 0), (16, 3), (0, 3.6), (-14, 1)])
            pen.shape(ink.accent, [(-20, -2.6), (20, -1), (20.6, 0.6), (16, 1), (-12, 0)])
            for window in 0..<5 { pen.box(ink.deep, -9 + Double(window) * 4, -4.8, 2.4, 2.2) }
            pen.shape(ink.deep, [(11.6, -5.2), (15.4, -4.2), (17, -2.2), (11.6, -2.2)])
            pen.bar(ink.ridge, -6, -8.6, 18, 2.6)
            pen.bar(ink.slope, 1, -9.6, 15, 4)
            pen.box(ink.deep, 16.4, -13.4, 1.1, 12)
            pen.wire(ink.deep, 1.1, [(-2, 3), (-3, 7)])
            pen.wire(ink.deep, 1.1, [(15, 2), (15.4, 6.6)])
            for (across, level) in [(-3.0, 7.6), (15.4, 7.0)] { pen.oval(ink.deep, across, level, 4, 4) }
        }
    }

    enum NativeSaintMartinScene {
        static let fort = NativeCaribbeanPen.layer { pen, ink in
            pen.land(ink.slope, [(96, 132), (130, 100), (160, 74), (188, 56), (220, 48)])
            pen.shape(ink.pale, [(78, 64), (82, 47), (104, 44), (108, 64)])
            pen.shape(ink.stone, [(104, 44), (136, 49), (142, 68), (108, 66)])
            pen.shape(ink.ridge, [(81.4, 49.6), (82, 47), (104, 44), (104.4, 46.6)])
            pen.shape(ink.ridge, [(104.4, 46.6), (104, 44), (136, 49), (136.6, 51.6)])
            pen.shape(ink.stone, [(110, 45), (111, 33), (122, 34), (123, 47)])
            pen.shape(ink.pale, [(110, 45), (111, 33), (116, 33.4), (116, 46)])
            pen.box(ink.deep, 113, 37, 2.2, 4)
            for (left, top) in [(88.0, 54.0), (96.0, 53.0), (116.0, 55.0), (126.0, 57.0)] {
                pen.box(ink.deep, left, top, 3, 4)
            }
            let hill = Path.caribbeanLand([
                (48, 132), (60, 108), (70, 80), (78, 64), (92, 60), (112, 61), (138, 64), (152, 82), (176, 96),
                (220, 100),
            ])
            pen.fill(ink.leaf, hill)
            for (across, level, size) in [
                (74.0, 82.0, 18.0), (92.0, 74.0, 18.0), (70.0, 102.0, 18.0), (92.0, 100.0, 18.0), (84.0, 116.0, 20.0),
            ] {
                pen.within(hill).oval(ink.caribbeanShade, across, level, size, size * 0.7)
            }
        }

        static let houses = NativeCaribbeanPen.layer { pen, ink in
            gallery(pen, CGRect(x: 104, y: 84, width: 34, height: 36), ink.caribbeanMint, 3)
            gallery(pen, CGRect(x: 180, y: 80, width: 44, height: 40), ink.caribbeanRose, 4)
            gallery(pen, CGRect(x: 141, y: 74, width: 36, height: 46), ink.caribbeanSand, 3)
        }

        private static func gallery(_ pen: NativeCaribbeanPen, _ frame: CGRect, _ wall: Color, _ bays: Int) {
            let ink = pen.ink, left = frame.minX, top = frame.minY, width = frame.width
            let floor = top + frame.height * 0.48, step = width / Double(bays)
            pen.shape(
                ink.roof,
                [(left - 3, top), (left + 7, top - 15), (left + width - 7, top - 15), (left + width + 3, top)])
            pen.box(ink.pale, frame.midX - 4.4, top - 11, 8.8, 9)
            pen.box(ink.deep, frame.midX - 2.4, top - 9, 4.8, 7)
            pen.shape(
                ink.ridge, [(frame.midX - 6.4, top - 10), (frame.midX, top - 16.4), (frame.midX + 6.4, top - 10)])
            pen.box(wall, left, top, width, frame.height)
            for bay in 0..<bays {
                let across = left + step * (Double(bay) + 0.5)
                pen.box(ink.leaf, across - 3.8, top + 4, 7.6, floor - top - 4)
                pen.box(ink.deep, across - 2, top + 4, 4, floor - top - 4)
                pen.context.arches(
                    CGRect(x: across - 4, y: floor + 5, width: 8, height: frame.maxY - floor - 5), count: 1, ink.deep)
            }
            pen.box(ink.pale, left - 3, top - 0.6, width + 6, 2)
            pen.box(ink.pale, left - 3, floor, width + 6, 2.4)
            pen.box(ink.pale, left - 3, floor - 6, width + 6, 1.1)
            for baluster in 0...Int(width / 2.6) {
                pen.box(ink.pale, left - 2.6 + Double(baluster) * 2.8, floor - 6, 0.8, 6)
            }
            for post in 0...bays {
                let across = left - 2.6 + (width + 4) / Double(bays) * Double(post)
                pen.box(ink.pale, across, top, 1.3, frame.height)
                pen.shape(ink.pale, [(across - 2.6, top + 1), (across + 4, top + 1), (across + 0.7, top + 5)])
            }
        }

        static let quay = NativeCaribbeanPen.layer { pen, ink in
            pen.shape(ink.stone, [(72, 123), (78, 118.6), (220, 118.6), (220, 123)])
            pen.sea(ink.caribbeanLagoon, top: 121, from: 18)
            pen.ripples([(42, 125, 14), (92, 124, 18), (140, 126, 16), (194, 124, 16)])
            pen.context.ground(ink)
        }

        static func ferry(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 44 + 112 * travel, y: 127.4))
        }
    }
#endif
