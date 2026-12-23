#if os(iOS)
    import SwiftUI

    enum NativePapuaNewGuineaScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [34, 130], [78, 82], [92, 70], [106, 76], [122, 62], [140, 72], [222, 60], [222, 130])
            context.oceania(ink.slope, [26, 132], [72, 99], [96, 88], [118, 92], [222, 84], [222, 132])
            context.oceaniaTree(CGPoint(x: 100, y: 114), CGSize(width: 34, height: 50), ink)
            context.oceaniaPalm(CGPoint(x: 74, y: 115), height: 27, lean: -3, ink)
            context.oceaniaTree(CGPoint(x: 212, y: 112), CGSize(width: 40, height: 74), ink)
            context.oceaniaThicket(62...224, base: 114, height: 14, ink)
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [30, 132], [68, 115, 112, 113], [222, 110], [222, 132])
            let slope = Path.oceania([[146, 8], [154, 14], [226, 72], [226, 112], [190, 115]])
            context.fill(slope, with: .color(ink.oceaniaReed))
            context.oceaniaThatched(
                slope, [30, 40, 50, 60, 70, 80, 90, 100], across: 150...230, bend: 0, ink.oceaniaHusk)
            let edge = Path.oceania([[146, 5], [110, 113], [116, 115], [186, 115], [193, 113]])
            context.fill(edge, with: .color(ink.oceaniaThatch))
            let front = Path.oceania([[146, 14], [117, 113], [185, 113]])
            context.fill(front, with: .color(ink.oceaniaSand))
            var face = context
            face.clip(to: front)
            paint(face, ink)
            matting(face, ink)
            context.oceaniaLine(ink.oceaniaHusk, 1.8, [146, 13], [116.6, 113.6])
            context.oceaniaLine(ink.oceaniaHusk, 1.8, [146, 13], [185.6, 113.6])
            context.oceania(ink.oceaniaStraw, [142, 11], [143, 4], [146, 0.6], [149, 4], [150, 11])
            for top in [4.4, 7.4] { context.fill(.box(142.4, top, 7.2, 1), with: .color(ink.oceaniaHusk)) }
            for left in [122.0, 137.0, 166.0, 180.0] {
                context.fill(.box(left - 1.2, 88, 2.4, 27), with: .color(ink.oceaniaHusk))
                context.oceania(ink.oceaniaStraw, [left - 1.8, 88], [left, 84.6], [left + 1.8, 88], [left, 90.6])
            }
            context.oceania(ink.oceaniaHusk, [143, 115], [143, 104], [151, 99], [159, 104], [159, 115])
            context.oceania(ink.deep, [145, 115], [145, 105], [151, 101.4], [157, 105], [157, 115])
        }

        private static func paint(_ face: GraphicsContext, _ ink: NativeCountryInk) {
            face.oceania(ink.roof, [146, 12], [136, 34], [160, 34])
            face.oceania(ink.pale, [146, 18], [140, 31], [152, 31])
            face.disc(CGPoint(x: 146.4, y: 27), 2.4, ink.deep)
            for (row, top) in [36.0, 50.0, 64.0].enumerated() {
                let half = (top + 12) * 0.345 - 1, count = [3, 4, 6][row], step = half * 2 / Double(count)
                face.fill(.box(100, top - 2, 100, 2), with: .color(ink.deep))
                face.fill(.box(100, top, 100, 12), with: .color(row == 1 ? ink.accent : ink.roof))
                for index in 0..<count {
                    let middle = 148 + Double(row) - half + step * (Double(index) + 0.5), wide = min(step * 0.86, 10)
                    face.oceaniaOval(ink.pale, middle - wide / 2, top + 0.7, (wide, 10.6))
                    face.oceania(
                        ink.oceaniaHusk, [middle - wide * 0.38, top + 6], [middle, top + 1.8],
                        [middle + wide * 0.38, top + 6],
                        [middle, top + 10.2])
                    face.disc(CGPoint(x: middle, y: top + 6), 1.7, ink.accent)
                    face.disc(CGPoint(x: middle, y: top + 6), 0.8, ink.deep)
                }
            }
        }

        private static func matting(_ face: GraphicsContext, _ ink: NativeCountryInk) {
            face.fill(.box(100, 76, 100, 7), with: .color(ink.deep))
            for index in 0..<13 {
                face.oceaniaOval(ink.accent, 118 + Double(index) * 5.4, 77.2, (3.8, 4.6))
                face.disc(CGPoint(x: 119.9 + Double(index) * 5.4, y: 79.4), 0.9, ink.pale)
            }
            face.fill(.box(100, 83, 100, 34), with: .color(ink.oceaniaStraw))
            for row in 0..<4 {
                for index in 0..<11 {
                    let left = 112 + Double(index) * 7.6 + Double(row % 2) * 3.8, top = 84 + Double(row) * 7.6
                    face.oceania(
                        ink.oceaniaThatch, [left, top + 3.6], [left + 3.4, top], [left + 6.8, top + 3.6],
                        [left + 3.4, top + 7.2])
                    face.oceania(
                        ink.oceaniaSand, [left + 2, top + 3.6], [left + 3.4, top + 2.1], [left + 4.8, top + 3.6],
                        [left + 3.4, top + 5.1])
                }
            }
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaPandan, [96, 124], [112, 116, 140, 115.6], [222, 114], [222, 124])
            context.oceaniaBlades(CGPoint(x: 104, y: 120), height: 15, spread: 9, count: 9, ink.oceaniaMeadow)
            context.oceaniaBlades(CGPoint(x: 206, y: 119), height: 17, spread: 10, count: 9, ink.oceaniaForest)
            context.oceania(ink.mid, [10, 132], [34, 121, 84, 121], [150, 120, 222, 118], [222, 132])
            context.oceaniaWaves(ink.pale, [44, 125, 14], [84, 127, 15], [196, 124, 16], [112, 123.4, 14])
            context.oceania(
                ink.oceaniaHusk, [120, 121], [128, 122.6], [186, 122.6], [192, 119.4], [199, 117.4], [206, 119],
                [203, 121], [198, 121.4],
                [190, 127], [130, 127])
            context.oceania(ink.oceaniaReed, [124, 121.8], [186, 122.6], [184, 124.4], [130, 124.4])
            context.disc(CGPoint(x: 197, y: 119), 0.9, ink.pale)
            context.oceaniaLine(ink.pale, 0.8, [199, 120.4], [204, 120])
            context.oceaniaLine(ink.oceaniaThatch, 1.2, [142, 122], [166, 116])
            context.oceaniaWaves(ink.pale, [128, 127.4, 24], [160, 127.8, 26])
            context.ground(ink)
        }

        static func bird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.oceaniaPlaced(
                CGPoint(x: 70 + 19 * travel.oceaniaRise, y: 98 - 57 * travel.oceaniaRise), turn: -0.42 + 0.14 * travel,
                scale: 1.16)
            let lift = 0.2 - 0.8 * cos(travel * 5 * .pi), wave = sin(travel * 13)
            let blade = [
                [4.0, -2], [9.6, -11], [3, -19], [-1.6, -19.4], [-5.4, -17], [-8, -13], [-8.6, -8], [-6, 0],
            ]
            bird.oceaniaWing(ink.oceaniaHusk, blade.map { [$0[0] + 3, $0[1] * 0.94] }, lift: lift, notch: 0.1)
            for (index, plume) in [[-31.0, -5.0], [-34, -0.6], [-34.6, 4.4], [-31, 9], [-26, 12]].enumerated() {
                let sway = wave * (1.4 + Double(index) * 0.3)
                bird.oceania(
                    index % 2 == 0 ? ink.roof : ink.accent, [-1, -1.4],
                    [-16, plume[1] * 0.4 - 3 + sway, plume[0], plume[1] + sway],
                    [plume[0] + 5, plume[1] + 1.6 + sway], [plume[0] + 2, plume[1] + 3.4 + sway],
                    [-14, plume[1] * 0.6 + 5, 0, 3])
            }
            bird.oceania(ink.oceaniaHusk, [-6, -1.4], [-17, -0.8], [-18, 2.2], [-6, 2.6])
            bird.oceania(
                ink.oceaniaHusk, [-9, 0.6], [-3, -4.6, 5, -4], [10, -3, 9, 1], [4, 5, -2, 4.4], [-6, 4, -9, 0.6])
            bird.oceania(ink.oceaniaReed, [0, 2], [5, 1, 9, -1], [7, 3.6, 2, 4], [-2, 4, 0, 2])
            bird.oceania(ink.accent, [4, -4.2], [8, -7.6, 12, -6], [14, -4.4, 13, -2.4], [9, -1.4, 6, -1.8])
            bird.oceania(ink.leaf, [9, -2.6], [13.2, -3], [13, 0, 9.4, 1.6], [7.6, 0, 9, -2.6])
            bird.oceania(ink.slope, [12.8, -4.8], [16.6, -4.6, 19, -2.6], [15.4, -2.4, 12.8, -2.8])
            bird.oceaniaWing(ink.oceaniaReed, blade, lift: lift, notch: 0.1)
            bird.oceaniaWing(
                ink.oceaniaHusk, [[3.6, -1.6], [7.6, -8], [1, -12.4], [-3, -11], [-5, -7.6], [-4.4, 0]], lift: lift,
                notch: 0.1)
            bird.disc(CGPoint(x: 11, y: -4.2), 0.8, ink.deep)
        }
    }
#endif
