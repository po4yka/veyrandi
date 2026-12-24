#if os(iOS)
    import SwiftUI

    enum NativeMicronesiaScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [48, 124], [66, 98, 84, 88], [94, 74, 104, 70], [116, 74], [130, 56], [142, 48], [150, 56],
                [170, 44], [222, 40], [222, 124])
            context.oceania(
                ink.slope, [84, 88], [94, 74, 104, 70], [100, 84, 108, 96], [96, 104, 100, 124], [80, 124],
                [88, 104, 84, 88])
            context.oceaniaThicket(62...104, base: 116, height: 11, ink)
            context.oceaniaPalm(CGPoint(x: 134, y: 64), height: 44, lean: -6, ink)
            context.oceaniaPalm(CGPoint(x: 206, y: 64), height: 52, lean: 4, ink)
            context.oceaniaTree(CGPoint(x: 170, y: 66), CGSize(width: 50, height: 52), ink)
            context.oceaniaTree(CGPoint(x: 212, y: 68), CGSize(width: 36, height: 40), ink)
            context.oceaniaThicket(116...224, base: 66, height: 13, ink)
        }

        private static func sweep(_ left: Double, _ level: Double) -> Double {
            let reach = max(150 - left, 0) / 52
            return -reach * reach * 15 * (1 - level * 0.86)
        }

        static let ruins: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [0, 132], [28, 114, 74, 112], [222, 111], [222, 132])
            context.oceania(ink.ridge, [98, 43], [124, 54, 150, 57], [222, 57], [222, 114], [102, 114])
            let rows = 9, tall = 6.3
            for row in 0..<rows {
                let top = 57 + Double(row) * tall, level = Double(row) / Double(rows - 1)
                if row % 2 == 0 { logs(context, ink, top, level, row) } else { ends(context, ink, top, level, row) }
            }
            portal(context, ink)
            context.oceaniaCanopy([[126, 53, 8], [152, 56, 7], [199, 55, 8], [215, 56, 7]], ink)
            context.oceaniaLine(ink.leaf, 1.2, [150, 57], [147, 66, 151, 74])
            context.oceaniaLine(ink.leaf, 1.2, [214, 57], [217, 68, 213, 80])
        }

        private static func logs(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ top: Double, _ level: Double, _ row: Int
        ) {
            var left = 97 + level * 5 - Double(row % 4) * 3, index = row
            while left < 222 {
                let right = min(left + [31.0, 24, 37, 27][index % 4], 226), from = max(left, 97 + level * 5)
                let start = top + sweep(from, level), end = top + sweep(right, level)
                let bend = top + sweep((from + right) / 2, level), middle = (from + right) / 2
                let color = [ink.stone, ink.slope, ink.haze, ink.stone][index % 4]
                context.oceania(
                    color, [from, start + 0.6], [middle, bend, right - 1, end + 0.4], [right - 0.6, end + 5.2],
                    [middle, bend + 5.4, from, start + 5.4])
                context.oceania(
                    index % 4 == 1 ? ink.mid : ink.slope, [from, start + 3.6],
                    [middle, bend + 3.4, right - 0.8, end + 3.4],
                    [right - 0.6, end + 5.2], [middle, bend + 5.4, from, start + 5.4])
                left = right
                index += 1
            }
        }

        private static func ends(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ top: Double, _ level: Double, _ row: Int
        ) {
            for index in 0..<21 {
                let left = 100 + level * 5 + Double(index) * 6.2, middle = top + 2.8 + sweep(left, level)
                guard left < 222 else { return }
                let color = [ink.pale, ink.stone, ink.haze, ink.slope, ink.pale][(index + row) % 5]
                context.oceania(
                    color, [left - 2.9, middle], [left - 1.4, middle - 2.6], [left + 1.4, middle - 2.6],
                    [left + 2.9, middle],
                    [left + 1.4, middle + 2.6], [left - 1.4, middle + 2.6])
                context.oceania(
                    ink.slope, [left + 1.4, middle - 2.6], [left + 2.9, middle], [left + 1.4, middle + 2.6],
                    [left + 0.4, middle])
            }
        }

        private static func portal(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.fill(.box(170, 78, 26, 36), with: .color(ink.deep))
            context.oceania(ink.ridge, [174, 114], [176, 88], [190, 88], [192, 114])
            context.oceania(ink.leaf, [177, 114], [179, 98, 184, 96], [189, 98, 190, 114])
            for (left, top) in [(164.0, 74.0), (163.0, 79.4)] {
                context.oceaniaPill(ink.pale, left, top, (39, 5))
                context.oceaniaPill(ink.slope, left + 1, top + 3, (37, 2))
            }
            for step in 0..<3 {
                let top = 103 + Double(step) * 4, inset = Double(2 - step) * 3
                context.fill(.box(166 + inset, top, 34 - inset * 2, 4), with: .color(ink.stone))
                context.fill(.box(166 + inset, top, 34 - inset * 2, 1.2), with: .color(ink.pale))
            }
        }

        static let canal: NativeCountryDrawing = { context, ink in
            context.oceaniaStones(
                CGRect(x: 100, y: 110, width: 124, height: 9), course: 4.6, [ink.slope, ink.mid, ink.stone, ink.slope])
            context.oceania(ink.mid, [0, 132], [24, 118.6, 80, 118], [222, 117], [222, 132])
            context.oceania(
                ink.ridge, [110, 118], [222, 117.4], [222, 122], [196, 121], [176, 123.4], [150, 120.6], [128, 122])
            context.oceaniaWaves(
                ink.pale, [26, 123, 15], [64, 121.4, 14], [106, 124.6, 17], [142, 126.4, 19], [184, 125, 18],
                [78, 127.4, 15])
            for (left, wide, tall) in [(94.0, 12.0, 7.0), (82.0, 8.0, 4.4)] {
                context.oceaniaRock(CGPoint(x: left, y: 120), CGSize(width: wide, height: tall), ink)
            }
            mangrove(context, ink)
            context.ground(ink)
        }

        private static func mangrove(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (root, reach) in [(214.0, -10.0), (214.0, -5.0), (214.0, 4.0), (214.0, 9.0), (208.0, -9.0)] {
                context.oceaniaLine(ink.oceaniaHusk, 1.2, [root, 108], [root + reach, 112, root + reach, 126])
            }
            context.oceaniaLine(ink.oceaniaHusk, 2.2, [213, 111], [214, 96])
            context.oceaniaCanopy([[204, 100, 14], [220, 98, 16], [212, 92, 18]], ink)
        }

        static func heron(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rise = travel.oceaniaRise
            let bird = context.oceaniaPlaced(
                CGPoint(x: 50 + 28 * rise, y: 100 - 64 * rise), turn: -0.24 + 0.1 * travel, scale: 1.12)
            let lift = 0.16 - 0.84 * cos(travel * 5 * .pi)
            let blade = [
                [4.0, -1.4], [12.4, -12], [6, -24], [1.6, -25.4], [-2.6, -24], [-6.2, -20.6], [-8.6, -16], [-9.6, -11],
                [-9.4, -6],
                [-7, 0.8],
            ]
            bird.oceaniaWing(ink.slope, blade.map { [$0[0] + 3.4, $0[1] * 0.92] }, lift: lift, notch: 0.1)
            for drop in [1.6, 2.8] {
                bird.oceaniaLine(ink.accent, 1.1, [-7, drop], [-21, drop + 0.8 + 0.5 * sin(travel * 15)])
                bird.oceaniaLine(ink.accent, 0.9, [-21, drop + 0.8 + 0.5 * sin(travel * 15)], [-24, drop + 2])
            }
            bird.oceania(ink.ridge, [-7, -1], [-13.6, -1], [-13, 2.6], [-6, 3])
            bird.oceania(
                ink.mid, [-10, 0.8], [-4, -4, 4, -3.6], [9, -3, 9.6, 0.4], [6, 4, -1, 4], [-6, 3.8, -10, 0.8])
            bird.oceania(
                ink.mid, [5, -3], [9, -4, 8.6, -7], [8.4, -11.4, 13, -11], [16.4, -10.6, 16, -8.4],
                [12.6, -8.6, 12.6, -5.4], [13, 0, 7, 2.6])
            bird.oceania(
                ink.slope, [8, 1.4], [11.4, -1.6, 10.8, -5.4], [10.6, -8, 12.6, -8.8], [12.4, -6, 12.6, -5.4],
                [13, 0, 8, 1.4])
            bird.oceania(ink.accent, [15.4, -10.4], [25, -8.6], [15.4, -7.8])
            bird.oceania(ink.ridge, [13, -11], [8.4, -12.6, 5, -10.6], [9, -10, 11.6, -9])
            bird.disc(CGPoint(x: 13.8, y: -9.6), 0.8, ink.pale)
            bird.oceaniaWing(ink.ridge, blade, lift: lift, notch: 0.1)
            bird.oceaniaWing(
                ink.mid, [[3.4, -1.4], [9.6, -9], [4.4, -16], [0, -16.4], [-3.8, -13.6], [-5.8, -9], [-5, 0.4]],
                lift: lift, notch: 0.1)
        }
    }
#endif
