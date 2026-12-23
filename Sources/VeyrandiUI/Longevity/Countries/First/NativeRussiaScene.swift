#if os(iOS)
    import SwiftUI

    enum NativeRussiaScene {
        static let fortress: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            let ochre = ink.accent.mix(with: ink.pale, by: 0.6), shade = ink.accent.mix(with: ink.mid, by: 0.5)
            for (center, height) in [(196.0, 22.0), (208.0, 19.0), (218.0, 23.0)] {
                pen.foliage(center, 108, height, ink)
            }
            nave(pen, ink, ochre, shade)
            belfry(pen, ink, ochre, shade)
            pen.shape(ink.slope, [(80, 114), (84, 102), (220, 102), (220, 114)])
            pen.shape(ink.stone, [(80, 114), (84, 102), (98, 102), (92, 114)])
            pen.shape(ink.mid, [(150, 102), (166, 102), (172, 114), (144, 114)])
            pen.shape(ink.stone, [(150, 102), (156, 102), (152, 114), (144, 114)])
            pen.box(ink.pale, 83, 100.8, 137, 1.8)
            for left in [104.0, 118.0, 132.0, 182.0] { pen.box(ink.mid, left, 105, 4, 1.2) }
            pen.shaded(.box(95, 95, 5.4, 9), ink.pale, ink.stone, from: 98)
            pen.shape(ink.roof, [(94, 95.4), (97.7, 90.6), (101.4, 95.4)])
            pen.shape(ink.pale, [(64, 116), (64, 113), (220, 113), (220, 116)])
            context.water(top: 115, from: 26, ink)
        }

        private static func nave(_ pen: NativeLandmarkPen, _ ink: NativeCountryInk, _ ochre: Color, _ shade: Color) {
            pen.shaded(.box(130, 84, 48, 20), ochre, shade, from: 170)
            pen.shape(ink.slope, [(128, 84), (133, 78), (174, 78), (180, 84)])
            pen.box(ink.pale, 128, 82.6, 52, 2)
            for index in 0..<5 {
                let left = 134 + Double(index) * 8.6
                pen.box(ink.pale, left - 2.6, 85, 1.6, 17)
                pen.arch(ink.ridge, left, 88, 4, 10)
            }
            pen.shaded(.box(157, 71, 15, 8), ochre, shade, from: 167)
            pen.box(ink.pale, 155.8, 69.8, 17.4, 1.8)
            pen.shaded(.box(159, 58, 11, 12), ochre, shade, from: 166.4)
            for left in [160.4, 163.6, 166.8] { pen.arch(ink.ridge, left, 60.4, 1.9, 7.6) }
            pen.box(ink.pale, 158, 56.8, 13, 1.7)
            let gold = ink.accent, dark = ink.accent.mix(with: ink.deep, by: 0.24)
            pen.dome(164.5, 57, CGSize(width: 11, height: 6.6), gold, dark)
            pen.shaded(.box(163, 46.6, 3, 4.4), ochre, shade, from: 165)
            pen.curve(gold, [(162.6, 46.8), (162.8, 44.6), (164.5, 41.6), (166.2, 44.6), (166.4, 46.8)])
            pen.boxes(gold, [[164.1, 37.4, 0.8, 5], [163, 38.8, 3, 0.8]])
        }

        private static func belfry(_ pen: NativeLandmarkPen, _ ink: NativeCountryInk, _ ochre: Color, _ shade: Color) {
            let gold = ink.accent, dark = ink.accent.mix(with: ink.deep, by: 0.24)
            for side in [pen, pen.mirrored(at: 120)] {
                side.curve(ochre, [(106.4, 78), (106.8, 73), (110, 71), (111.6, 64), (114, 64), (114, 78)])
            }
            for (left, top, width) in [(106.0, 78.0, 28.0), (111.0, 62.0, 18.0), (114.0, 49.0, 12.0)] {
                let height = top == 78 ? 25.0 : top == 62 ? 15 : 12
                pen.shaded(.box(left, top, width, height), ochre, shade, from: left + width * 0.66)
                pen.box(ink.pale, left - 1.4, top - 1.6, width + 2.8, 2)
                pen.boxes(
                    ink.pale,
                    [[left + 1, top, 1.5, height], [left + width - 2.5, top, 1.5, height]])
            }
            pen.shape(ink.pale, [(113, 80.4), (120, 76.6), (127, 80.4)])
            pen.arch(ink.ridge, 116.6, 83, 6.8, 19)
            pen.boxes(ink.pale, [[109.6, 80, 1.2, 22], [129.2, 80, 1.2, 22]])
            pen.arch(ink.ridge, 117.2, 64.4, 5.6, 11)
            pen.arch(ink.ridge, 118, 51, 4, 8)
            pen.curve(
                gold,
                [
                    (113.4, 47.6), (114.6, 43.6), (117.8, 41.6), (118, 38), (122, 38), (122.2, 41.6), (125.4, 43.6),
                    (126.6, 47.6),
                ])
            pen.curve(dark, [(121.6, 47.4), (121, 41), (122, 38.4), (122.2, 41.6), (125.4, 43.6), (126.4, 47.4)])
            pen.shaded(.box(117.8, 32.6, 4.4, 6), ink.pale, ink.stone, from: 120.6)
            pen.arch(ink.ridge, 119.2, 33.8, 1.6, 4.4)
            pen.curve(gold, [(117.2, 32.8), (118.2, 29.4), (120, 28), (121.8, 29.4), (122.8, 32.8)])
            pen.shaded(.polygon([(118.6, 30), (119.6, 10), (120.4, 10), (121.4, 30)]), gold, dark, from: 120.2)
            pen.oval(gold, 119, 8.4, 2, 2)
            pen.boxes(gold, [[119.6, 4.4, 0.8, 4.4], [118.6, 5.6, 2.8, 0.8]])
        }

        static let bridge: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            for side in [pen, pen.mirrored(at: 137)] {
                leaf(side.moved(74, 104, turn: -65), ink)
                side.shape(ink.deep, [(34, 101.6), (66, 101.6), (66, 113), (58, 107), (48, 105), (34, 105)])
                for left in [39.0, 45, 51, 57, 62] { side.line(ink.slope, 0.7, [(left, 101.8), (left - 2.4, 105)]) }
                side.boxes(ink.ridge, [[32, 99.4, 36, 2.6]])
                side.boxes(ink.stone, [[32, 98.8, 36, 0.9]])
                for post in 0..<9 { side.box(ink.ridge, 33 + Double(post) * 4, 95.6, 0.7, 3.4) }
                side.box(ink.ridge, 32.6, 95, 34, 0.8)
                for left in [41.0, 57.0] {
                    side.box(ink.deep, left, 88, 0.9, 11)
                    side.oval(ink.accent, left - 0.9, 85.6, 2.7, 2.7)
                }
                side.shaded(.polygon([(64, 98), (81, 98), (82.6, 121), (62.4, 121)]), ink.stone, ink.mid, from: 76)
                side.box(ink.pale, 62.6, 96, 20, 2.8)
                side.boxes(ink.mid, [[63.4, 104, 18, 0.8], [63, 110, 19, 0.8]])
                side.arch(ink.ridge, 69, 101, 5.4, 9)
                side.box(ink.ridge, 60.6, 118.6, 24, 3.4)
            }
        }

        private static func leaf(_ pen: NativeLandmarkPen, _ ink: NativeCountryInk) {
            pen.shape(ink.ridge, [(-4, -6), (54, -3.6), (55, 2), (30, 3), (10, 5), (-4, 4)])
            let lattice = (0...12).map { index -> (Double, Double) in
                let along = Double(index) * 4.2, foot = max(5.4 - Double(index) * 0.5, 1)
                return (2 + along, index.isMultiple(of: 2) ? -2 : foot)
            }
            pen.line(ink.slope, 0.8, lattice)
            pen.shape(ink.pale, [(-4, -7.4), (54, -4.8), (54, -3.2), (-4, -5.6)])
            for left in [16.0, 38.0] {
                pen.line(ink.deep, 0.9, [(left, -6), (left, -15)])
                pen.oval(ink.accent, left - 1.3, -17, 2.6, 2.6)
            }
            pen.boxes(ink.deep, [[52, -6, 3.4, 8]])
        }

        static let quay: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            pen.boxes(
                ink.slope,
                [
                    [58, 122.4, 20, 0.9], [98, 119, 13, 0.9], [150, 123.4, 18, 0.9], [120, 126.6, 15, 0.9],
                    [196, 124, 16, 0.9],
                ])
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let sway = 0.5 * sin(travel * 18)
            let pen = NativeLandmarkPen(context: context).moved(
                52 + 78 * travel, 124 + sway, turn: 0.8 * sin(travel * 14))
            pen.boxes(
                ink.pale,
                [
                    [-22 - 13 * travel, 1.4, 6 + 5 * travel, 0.9], [-21 - 7 * travel, 2.8, 4 + 4 * travel, 0.8],
                    [18.6, 2.2, 6, 0.8],
                ])
            pen.curve(ink.pale, [(15, 3), (18.4, -0.4), (22, 2.2), (19, 3.2)])
            pen.shape(ink.accent, [(-20, -4.4), (21.4, -5.6), (15.6, 3), (-17.4, 3)])
            pen.shape(ink.pale, [(-19.6, -3.2), (20.4, -4.2), (19.4, -2.6), (-19.1, -1.7)])
            pen.shape(ink.roof, [(-18, 1.2), (17, 0.8), (15.6, 3), (-17.4, 3)])
            pen.shape(ink.pale, [(-15, -11), (10.6, -11), (14.4, -4.8), (-15, -4.4)])
            for window in 0..<6 { pen.box(ink.deep, -13.4 + Double(window) * 3.9, -9.4, 2.7, 2.9) }
            pen.shape(ink.deep, [(-16.4, -11), (11.6, -11), (10.4, -12.4), (-16.4, -12.4)])
            pen.shape(ink.stone, [(0.6, -17), (6.2, -17), (8.2, -12.4), (0.6, -12.4)])
            pen.box(ink.deep, 1.8, -15.8, 4.4, 2)
            for post in [-15.0, -10.6, -6.2, -1.8] { pen.box(ink.ridge, post, -17, 0.7, 4.8) }
            pen.box(ink.roof, -16, -18, 17, 1.4)
            pen.line(ink.deep, 0.8, [(3.4, -17), (2.6, -23)])
            pen.context.stroke(
                Path(ellipseIn: CGRect(x: 11.6, y: -8.6, width: 2.4, height: 2.4)), with: .color(ink.roof),
                lineWidth: 0.8)
        }
    }
#endif
