#if os(iOS)
    import SwiftUI

    enum NativeGermanyScene {
        static let cathedral: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            let copper = ink.leaf.mix(with: ink.slope, by: 0.42), green = copper.mix(with: ink.deep, by: 0.3)
            let wall = ink.slope, shade = ink.mid
            pen.shaded(.box(58, 78, 62, 32), wall, shade, from: 96)
            pen.box(ink.stone, 56.6, 76.4, 65, 2.2)
            for left in [62.0, 74.0, 98.0, 110.0] {
                pen.arch(ink.ridge, left, 84, 5, 11)
                pen.box(ink.stone, left - 1, 97, 7, 1.2)
            }
            pen.shaded(.box(80, 70, 18, 40), ink.stone, wall, from: 91)
            pen.arch(ink.ridge, 83.4, 77, 11, 32)
            pen.shape(ink.stone, [(78.6, 70.4), (89, 63), (99.4, 70.4)])
            pen.shaded(.box(74, 58, 30, 14), wall, shade, from: 92)
            pen.context.arches(CGRect(x: 75, y: 60, width: 28, height: 10), count: 7, ink.ridge)
            pen.box(ink.stone, 72.4, 56.4, 33.2, 2)
            pen.dome(89, 56.6, CGSize(width: 31, height: 21), copper, green)
            for rib in [-9.6, -4.8, 0, 4.8, 9.6] {
                pen.line(
                    rib < 4 ? green : green.mix(with: ink.deep, by: 0.4), 0.8,
                    [(89 + rib * 1.4, 55), (89 + rib * 0.95, 44), (89 + rib * 0.25, 36.6)])
            }
            pen.shaded(.box(86.4, 30, 5.2, 7), ink.stone, shade, from: 89.6)
            pen.dome(89, 30.4, CGSize(width: 6.4, height: 4.6), copper, green)
            pen.boxes(ink.accent, [[88.5, 19.4, 1, 7], [86.9, 21.4, 4.2, 1]])
            for center in [62.4, 115.6] {
                pen.shaded(.box(center - 6, 56, 12, 21), wall, shade, from: center + 1.6)
                pen.arch(ink.ridge, center - 2, 61, 4, 10)
                pen.box(ink.stone, center - 7, 73, 14, 1.4)
                pen.box(ink.stone, center - 7, 54.6, 14, 1.8)
                pen.dome(center, 54.8, CGSize(width: 12.4, height: 8.4), copper, green)
                pen.boxes(ink.accent, [[center - 0.5, 42, 1, 5]])
            }
            for (center, height) in [(43.0, 24.0), (54.0, 30.0)] { pen.foliage(center, 110, height, ink) }
        }

        static let gate: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            pen.foliage(219, 110, 34, ink)
            pen.boxes(ink.stone, [[116, 84, 9, 26], [204, 84, 9, 26]])
            pen.box(ink.ridge, 125, 72, 79, 38)
            pen.boxes(ink.mid, [[125, 72, 79, 3]])
            for index in 0..<6 {
                let left = 124 + Double(index) * 14.8
                pen.box(ink.stone, left + 6.2, 74, 2.6, 34)
                pen.shaded(
                    .polygon([(left + 0.3, 74), (left + 6.7, 74), (left + 7, 108), (left, 108)]), ink.pale, ink.stone,
                    from: left + 4.6)
                pen.line(ink.haze, 0.7, [(left + 2.1, 76), (left + 2.1, 106)])
                pen.boxes(ink.pale, [[left - 0.8, 71.6, 8.6, 2.6], [left - 0.6, 107, 8.2, 3]])
            }
            pen.box(ink.pale, 119, 64, 91, 8)
            pen.box(ink.stone, 119, 70.6, 91, 1.4)
            for index in 0..<16 { pen.box(ink.slope, 121 + Double(index) * 5.6, 66.4, 2.2, 3) }
            pen.box(ink.pale, 117.4, 61.8, 94.2, 2.4)
            pen.box(ink.haze, 133, 54, 63, 8)
            pen.box(ink.stone, 142, 55.6, 45, 5)
            for index in 0..<7 { pen.box(ink.slope, 144 + Double(index) * 6.2, 56.6, 3.6, 3) }
            pen.boxes(ink.pale, [[131, 52.2, 67, 2.2], [148, 48.6, 33, 3.8]])
            quadriga(pen.moved(164.5, 48.8), ink)
        }

        private static func quadriga(_ pen: NativeLandmarkPen, _ ink: NativeCountryInk) {
            let copper = ink.leaf.mix(with: ink.deep, by: 0.12)
            for offset in [-13.0, -6.4, 6.4, 13.0] {
                let side = offset < 0 ? -1.0 : 1.0, horse = side < 0 ? pen : pen.mirrored(at: 0)
                let left = -abs(offset)
                horse.boxes(copper, [[left - 1.8, -5, 1.2, 5], [left + 0.8, -5, 1.2, 5]])
                horse.curve(
                    copper,
                    [
                        (left - 2.4, -4), (left - 2.2, -8), (left - 2.6, -11), (left - 1, -13.4), (left + 0.6, -11.6),
                        (left + 2.2, -8), (left + 2.2, -4),
                    ])
                horse.curve(
                    copper, [(left - 1.4, -13.2), (left - 4.4, -10.4), (left - 3.6, -9.2), (left - 0.8, -10.8)])
            }
            pen.box(copper, -3, -8, 6, 8)
            pen.curve(copper, [(-2, -8), (-1.8, -13), (0, -15), (1.8, -13), (2, -8)])
            pen.oval(copper, -1.3, -17.6, 2.6, 3)
            pen.curve(copper, [(-1.4, -13), (-5.4, -17), (-5, -12), (-2, -9.4)])
            pen.curve(copper, [(1.4, -13), (5.4, -17), (5, -12), (2, -9.4)])
            pen.line(copper, 0.9, [(2.4, -8), (2.4, -22)])
            pen.context.stroke(
                Path(ellipseIn: CGRect(x: 0.6, y: -25.4, width: 3.6, height: 3.6)), with: .color(copper), lineWidth: 0.9
            )
        }

        static let viaduct: NativeCountryDrawing = { context, ink in
            let pen = NativeLandmarkPen(context: context)
            let brick = ink.roof.mix(with: ink.deep, by: 0.42), light = ink.roof.mix(with: ink.deep, by: 0.2)
            pen.shape(brick, [(6, 132), (26, 110), (220, 110), (220, 132)])
            pen.shape(ink.leaf.mix(with: ink.deep, by: 0.34), [(4, 132), (24, 111), (32, 116), (30, 132)])
            for index in 0..<9 {
                let left = 36 + Double(index) * 21
                pen.arch(light, left - 1.6, 113.4, 17.2, 18)
                pen.arch(ink.deep, left, 115, 14, 16)
                pen.box(index.isMultiple(of: 3) ? ink.accent : ink.haze, left + 3, 122, 8, 3)
                pen.box(ink.ridge, left + 6.6, 122, 0.8, 8)
                pen.box(light, left + 16.6, 112, 2, 17)
            }
            pen.boxes(ink.stone, [[24, 108.6, 196, 2.6]])
            pen.box(ink.deep, 24, 107.6, 196, 1)
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let pen = NativeLandmarkPen(context: context).moved(28 + 29 * travel, 107.8)
            for left in [0.0, 28.4] {
                for wheel in [4.0, 8.6, 18.2, 22.8] {
                    pen.oval(ink.deep, left + wheel - 1.7, -3.2, 3.4, 3.4)
                    let spin = travel * 40
                    pen.oval(ink.stone, left + wheel - 0.6 + 0.8 * cos(spin), -2.1 + 0.8 * sin(spin), 1.2, 1.2)
                }
                pen.box(ink.deep, left + 2, -4, 23, 1.6)
                pen.box(ink.accent, left, -13, 27.4, 6)
                pen.box(ink.roof, left, -7.4, 27.4, 3.8)
                pen.shape(ink.stone, [(left - 0.4, -12.6), (left + 1.4, -15), (left + 26, -15), (left + 27.8, -12.6)])
                pen.boxes(
                    ink.pale,
                    [[left + 2, -11.6, 5, 3.6], [left + 11, -11.6, 5.4, 3.6], [left + 20.4, -11.6, 5, 3.6]])
                for door in [8.0, 17.4] {
                    pen.box(ink.deep, left + door, -11.8, 2.2, 7.4)
                    pen.box(ink.haze, left + door + 0.5, -11, 1.2, 3)
                }
            }
            pen.box(ink.deep, 27.2, -11, 1.4, 6)
            pen.shape(ink.accent, [(55.6, -13), (57.6, -8), (57.6, -4), (55.6, -3.6)])
            pen.oval(ink.pale, 55.8, -6.6, 1.5, 1.5)
        }
    }
#endif
