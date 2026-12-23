#if os(iOS)
    import SwiftUI

    enum NativeAmericanSamoaScene {
        static let headland: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [142, 112], [158, 92], [172, 80], [182, 66], [194, 60], [206, 48], [222, 42], [222, 112])
            context.oceania(ink.slope, [172, 112], [184, 92], [196, 82], [204, 66], [222, 56], [222, 112])
        }

        static let stacks: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [22, 132], [32, 111, 56, 107], [222, 107], [222, 132])
            pola(context, ink)
            context.oceania(
                ink.stone, [91, 113], [94, 96], [92, 82], [96, 71], [103, 66], [110, 69], [113, 84], [112, 98],
                [116, 113])
            context.oceania(
                ink.mid, [104, 113], [105, 92], [102, 78], [106, 67], [110, 69], [113, 84], [112, 98], [116, 113])
            context.oceania(ink.slope, [96, 113], [98, 92], [97, 78], [100, 78], [101, 94], [100, 113])
            context.oceania(ink.stone, [71, 113], [74, 100], [77, 91], [81, 89], [85, 96], [88, 113])
            context.oceania(ink.mid, [80, 113], [81, 100], [79, 90], [81, 89], [85, 96], [88, 113])
            context.oceania(ink.stone, [58, 113], [61, 104], [64, 102], [68, 113])
            context.oceania(ink.mid, [64, 113], [64, 102], [68, 113])
            context.oceaniaCanopy([[97, 71, 9], [108, 70, 9], [103, 66, 11], [80, 90, 7]], ink)
            surf(context, ink)
        }

        private static func pola(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let cliff = Path.oceania([
                [118, 113], [121, 94], [118, 78], [121, 62], [120, 46], [126, 37], [140, 32], [158, 26], [174, 25],
                [188, 32], [199, 40], [201, 58], [199, 80], [205, 98], [208, 113],
            ])
            context.fill(cliff, with: .color(ink.stone))
            var ribs = context
            ribs.clip(to: cliff)
            ribs.oceania(ink.mid, [176, 20], [182, 60], [176, 84], [184, 113], [212, 113], [212, 20])
            for (left, width) in [(126.0, 4.0), (135.0, 3.0), (142.0, 5.0), (153.0, 3.6), (161.0, 5.4), (171.0, 4.0)] {
                ribs.oceania(
                    ink.slope, [left, 30], [left + width, 30], [left + width + 1.6, 66], [left + width - 0.6, 88],
                    [left + width + 2, 113], [left - 0.6, 113], [left + 1, 84], [left - 0.8, 62])
            }
            for (left, width) in [(180.0, 3.4), (189.0, 3.0), (197.0, 4.0)] {
                ribs.oceania(
                    ink.ridge, [left, 36], [left + width, 40], [left + width + 1.4, 76], [left + width, 113],
                    [left + 0.6, 113], [left + 1, 80])
            }
            for (left, top, width) in [
                (121.0, 82.0, 9.0), (138.0, 70.0, 8.0), (150.0, 92.0, 11.0), (165.0, 62.0, 8.0),
            ] {
                ribs.oceania(
                    ink.pale, [left, top], [left + width, top - 1.4], [left + width - 1.6, top + 1.4],
                    [left + 1, top + 2])
            }
            context.oceaniaCanopy(
                [
                    [124, 40, 11], [200, 42, 13], [131, 36, 13], [193, 36, 14], [140, 33, 12], [149, 30, 13],
                    [185, 31, 14], [158, 27, 13], [176, 27, 14], [167, 25, 14], [145, 27, 8], [172, 21, 9],
                ], ink)
            context.oceaniaCanopy(
                [[139, 58, 7], [147, 60, 5], [170, 50, 6], [186, 66, 7], [129, 74, 6], [158, 78, 6]], ink)
        }

        private static func surf(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (left, width) in [(116.0, 96.0), (88.0, 31.0), (69.0, 21.0), (56.0, 14.0)] {
                context.fill(
                    .oceaniaMound(left...(left + width), base: 115.4, height: 4.4, phase: 1), with: .color(ink.pale))
            }
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [40, 132], [44, 115], [222, 115], [222, 132])
            context.oceania(ink.slope, [92, 132], [118, 121, 150, 121], [178, 121, 196, 132])
            context.oceaniaWaves(
                ink.pale, [46, 117, 15], [78, 120, 18], [120, 118.4, 20], [60, 125, 14], [128, 126, 16])
            context.oceania(ink.oceaniaForest, [156, 132], [180, 114, 222, 104], [222, 132])
            context.oceaniaThicket(166...224, base: 126, height: 9, ink)
            for (center, base, height) in [(182.0, 125.0, 17.0), (200.0, 122.0, 22.0), (214.0, 124.0, 18.0)] {
                context.oceaniaBlades(
                    CGPoint(x: center, y: base + 3), height: height, spread: 9, count: 7, ink.oceaniaMeadow)
                context.oceaniaLine(ink.oceaniaForest, 1.1, [center, base], [center + 1, base - height])
                for tier in 0..<4 {
                    let top = base - height - 5 + Double(tier) * 2.2, half = 1.3 + Double(tier) * 0.6
                    context.oceania(
                        tier % 2 == 0 ? ink.roof : ink.accent, [center + 1 - half, top], [center + 1, top - 2.6],
                        [center + 1 + half, top], [center + 1, top + 2.4])
                }
            }
            context.ground(ink)
        }

        static func tropicbird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bird = context.oceaniaPlaced(
                CGPoint(x: 62 + 24 * travel.oceaniaRise, y: 92 - 48 * travel.oceaniaRise), turn: -0.42 + 0.1 * travel,
                scale: 1.24)
            let beat = -cos(travel * 5 * .pi), lift = 0.3 + 0.7 * beat, sway = 1.4 * sin(travel * 19)
            for drop in [0.4, 2.0] {
                bird.oceaniaLine(ink.slope, 0.9, [-9, drop * 0.6], [-18, drop - 1.6 + sway, -29, drop + 2 - sway])
            }
            wing(bird, ink, lift: lift, back: 1.6, ink.stone)
            bird.oceania(ink.slope, [-8, -0.6], [-14, -1.6], [-12, 0.6], [-14, 3], [-8, 2])
            bird.oceania(
                ink.haze, [-12, 0.8], [-6, -3.6, 4, -3.4], [10, -3.8, 11.4, -1], [7, 3.4, -1, 3], [-7, 3, -12, 0.8])
            bird.oceania(ink.stone, [-11, 1], [-4, 1.8, 6, 1], [2, 3.4, -2, 3], [-7, 3, -11, 1])
            wing(bird, ink, lift: lift * 0.9, back: -1.4, ink.haze)
            bird.oceania(ink.accent, [10.6, -2.2], [13.6, -1.8, 16.4, 0.6], [12.6, 0.6, 10.8, 0.2])
            bird.oceaniaLine(ink.deep, 1, [7.6, -2], [10.4, -1.7])
        }

        private static func wing(
            _ bird: GraphicsContext, _ ink: NativeCountryInk, lift: Double, back: Double, _ color: Color
        ) {
            func spot(_ across: Double, _ climb: Double) -> [Double] {
                [across + back, climb * lift - 1.4 + (1 - lift) * 3]
            }
            bird.oceania(
                color, [5 + back, -1.4], spot(8, -8) + spot(3.6, -13), spot(0, -19) + spot(-8, -22),
                spot(-4, -15) + spot(-3, -10), spot(-3.4, -4) + [-3 + back, 1])
            bird.oceania(
                ink.deep, spot(-0.6, -17.4), spot(-3, -19.6) + spot(-8, -22), spot(-4.6, -17) + spot(-3.8, -14))
            bird.oceaniaLine(ink.ridge, 1.1, spot(2.8, -4), spot(0.6, -8) + spot(-0.4, -12))
        }
    }
#endif
