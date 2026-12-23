#if os(iOS)
    import SwiftUI

    enum NativeWallisFutunaScene {
        private static let rim = Path(ellipseIn: CGRect(x: 78, y: 59, width: 168, height: 62))
        private static let lake = Path(ellipseIn: CGRect(x: 100, y: 82, width: 128, height: 40))

        static let upland: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [78, 96], [112, 40, 166, 42], [198, 42, 222, 50], [222, 96])
            context.oceania(ink.slope, [62, 104], [96, 62, 142, 54], [186, 50, 222, 56], [222, 104])
            context.oceaniaCanopy(
                (0..<14).map { index in
                    let left = 92 + Double(index) * 10
                    return [left, 62 - 9 * sin((left - 84) / 150 * .pi), [9.0, 11, 8, 12, 10][index % 5]]
                }, ink)
            for (left, height) in [(116.0, 24.0), (127.0, 19.0), (186.0, 23.0)] {
                context.oceaniaPalm(CGPoint(x: left, y: 62), height: height, lean: 3, ink)
            }
        }

        static let crater: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.leaf, [22, 132], [48, 108, 76, 86], [96, 60, 160, 59], [198, 59, 222, 66], [222, 132])
            context.fill(rim, with: .color(ink.oceaniaStraw))
            var pit = context
            pit.clip(to: rim)
            cliffs(pit, ink)
            context.fill(Path(ellipseIn: CGRect(x: 98.6, y: 80.8, width: 130.8, height: 42)), with: .color(ink.pale))
            context.fill(lake, with: .color(ink.mid))
            var water = context
            water.clip(to: lake)
            water.oceania(
                ink.ridge, [96, 80], [164, 78, 234, 80], [234, 100], [214, 86, 164, 85.6], [116, 86, 100, 104])
            water.oceania(
                ink.slope, [110, 112], [140, 104, 176, 106], [206, 108, 216, 116], [180, 126], [130, 126])
            context.oceaniaWaves(
                ink.pale, [124, 93, 20], [158, 90, 22], [192, 95, 18], [112, 101, 16], [146, 100, 26], [184, 103, 20],
                [134, 109, 22], [168, 111, 20])
            context.oceaniaCanopy(
                [
                    [86, 76, 13], [94, 69, 12], [103, 65, 11], [112, 62, 11], [122, 60, 10], [131, 59, 11],
                    [141, 58, 10], [151, 58, 11], [161, 57, 10], [171, 58, 11], [181, 58, 10], [191, 59, 11],
                    [201, 61, 11], [211, 62, 12], [220, 65, 12],
                ], ink)
        }

        private static func wall(_ angle: Double, _ depth: Double) -> [Double] {
            let top = [162 + 86 * cos(angle), 90 + 32 * sin(angle)],
                low = [164 + 63 * cos(angle), 102 + 19 * sin(angle)]
            return [top[0] + (low[0] - top[0]) * depth, top[1] + (low[1] - top[1]) * depth]
        }

        private static func cliffs(_ pit: GraphicsContext, _ ink: NativeCountryInk) {
            let shades = [ink.oceaniaThatch, ink.oceaniaStraw, ink.oceaniaReed, ink.oceaniaThatch, ink.oceaniaStraw]
            for index in 0..<34 {
                let from = 2.7 + Double(index) * 0.115, wide = [0.09, 0.115, 0.05, 0.075, 0.115][index % 5]
                let shaded = from < 3.7
                pit.oceania(
                    shaded && index % 5 != 2 ? ink.oceaniaReed : shades[index % 5], wall(from, 0),
                    wall(from + wide, 0), wall(from + wide * 0.8, 0.5), wall(from + wide * 1.1, 1.1), wall(from, 1.1),
                    wall(from + wide * 0.2, 0.55))
            }
            for (angle, depth, wide) in [
                (3.5, 0.5, 0.16), (3.95, 0.66, 0.2), (4.3, 0.42, 0.18), (4.62, 0.7, 0.22), (4.95, 0.46, 0.2),
                (5.3, 0.68, 0.18), (5.62, 0.44, 0.16),
            ] {
                pit.oceania(
                    ink.oceaniaSand, wall(angle, depth), wall(angle + wide, depth - 0.04),
                    wall(angle + wide * 0.9, depth + 0.08), wall(angle + 0.02, depth + 0.1))
            }
            for (angle, depth) in [
                (3.3, 0.5), (3.72, 0.66), (4.06, 0.4), (4.4, 0.62), (4.72, 0.44), (5.1, 0.7), (5.46, 0.5), (5.8, 0.6),
            ] {
                pit.oceania(
                    ink.oceaniaForest, wall(angle - 0.07, 0), wall(angle + 0.07, 0), wall(angle + 0.04, depth * 0.6),
                    wall(angle, depth), wall(angle - 0.03, depth * 0.5))
            }
        }

        static let forest: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.oceaniaForest, [30, 132], [56, 112, 88, 112], [122, 120, 160, 120], [200, 119, 222, 106],
                [222, 132])
            context.oceaniaCanopy(
                [
                    [78, 104, 19], [66, 112, 18], [94, 110, 20], [206, 114, 20], [218, 106, 22], [109, 117, 20],
                    [190, 119, 20], [125, 120, 19], [174, 122, 19], [142, 122, 20], [158, 123, 19], [54, 121, 17],
                    [82, 119, 18], [98, 124, 16],
                ], ink)
            context.oceaniaPandanus(CGPoint(x: 206, y: 129), height: 36, ink)
            for (center, height) in [(118.0, 12.0), (152.0, 10.0), (180.0, 13.0), (72.0, 10.0)] {
                context.oceaniaBlades(
                    CGPoint(x: center, y: 129), height: height, spread: 9, count: 7, ink.oceaniaMeadow)
            }
            context.oceaniaThicket(36...224, base: 130, height: 5, ink)
            context.ground(ink)
        }

        static func pigeons(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rise = travel.oceaniaRise
            pigeon(
                context.oceaniaPlaced(
                    CGPoint(x: 97 + 18 * rise, y: 55 - 33 * rise), turn: -0.2, scale: 0.74), ink,
                -cos(travel * 5 * .pi + 0.9))
            pigeon(
                context.oceaniaPlaced(
                    CGPoint(x: 64 + 13 * rise, y: 94 - 45 * rise), turn: -0.26 + 0.1 * travel, scale: 1.5), ink,
                -cos(travel * 5 * .pi))
        }

        private static func pigeon(_ bird: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let lift = 0.2 + 0.8 * beat
            let blade = [
                [4.6, -1.6], [10.4, -12], [2.4, -21.6], [-2.6, -21], [-6.4, -18], [-8.4, -13.6], [-8.6, -8.6],
                [-6.4, 0.4],
            ]
            bird.oceaniaWing(ink.ridge, blade.map { [$0[0] + 3, $0[1] * 0.92] }, lift: lift, notch: 0.09)
            bird.oceania(ink.deep, [-7, -1.6], [-17.6, -1.4], [-18.6, 1.4], [-16.6, 3.4], [-6, 2.6])
            bird.oceania(ink.oceaniaHusk, [-9.6, 2], [-3.4, 1], [-3, 4.2], [-7, 4.2, -9.6, 2])
            bird.oceania(
                ink.stone, [-7, 1.8], [-2, -4, 5, -4], [8, -6.4, 10.4, -6.4], [13.6, -6.4, 13.4, -3.6],
                [12.6, -1, 9, 0.8], [5, 4.6, -1, 4.6], [-5, 4.4, -7, 1.8])
            bird.oceania(ink.haze, [2, 0.6], [8, -2], [12.4, -2.2], [10, 1.4, 5, 3.4], [2, 4, 2, 0.6])
            bird.oceania(ink.oceaniaForest, [-8, 0.6], [-3, -4.4, 4.6, -4.2], [4, -1, -1, 0.6], [-8, 0.6])
            bird.oceaniaWing(ink.oceaniaForest, blade, lift: lift, notch: 0.09)
            bird.oceaniaWing(
                ink.leaf,
                [[4, -1.6], [8.4, -9], [0.8, -13.6], [-3, -11.8], [-5, -8], [-4.6, 0]], lift: lift, notch: 0.1)
            bird.oceania(ink.deep, [13, -5.2], [14.2, -5.8], [15, -4.6], [16.6, -3.2], [13.2, -3.4])
            bird.disc(CGPoint(x: 13.8, y: -5.6), 0.8, ink.deep)
            bird.disc(CGPoint(x: 11.4, y: -4.7), 0.9, ink.roof)
        }
    }
#endif
