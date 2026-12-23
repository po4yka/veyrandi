#if os(iOS)
    import SwiftUI

    enum NativePalauScene {
        private static let sea = Path.oceania([
            [6, 132], [16, 100, 44, 88], [66, 76, 92, 73.6], [222, 71], [222, 132],
        ])

        static let islands: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [82, 76], [86, 66], [94, 62], [104, 64], [110, 76])
            context.oceaniaCanopy([[88, 65, 8], [95, 61, 10], [103, 63, 9]], ink)
            context.fill(sea, with: .color(ink.mid))
            context.oceania(ink.slope, [60, 82], [84, 74, 120, 73.4], [222, 71], [222, 77], [150, 80, 60, 82])
            rock(context, ink, [92, 124, 74, 45])
            context.oceania(ink.oceaniaForest, [94, 58], [98, 46, 108, 42], [118, 46, 122, 58], [108, 60, 94, 58])
            context.oceaniaCanopy(
                [
                    [94, 57, 11], [122, 57, 11], [99, 50, 13], [117, 49, 14], [108, 44, 15], [106, 55, 13],
                    [115, 58, 10],
                ], ink)
        }

        private static func rock(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: [Double]) {
            let left = frame[0], right = frame[1], base = frame[2], top = frame[3], wide = right - left
            context.oceania(
                ink.stone, [left + wide * 0.02, base - 9], [left - wide * 0.03, base - 15],
                [left + wide * 0.06, top + 12],
                [left + wide * 0.4, top], [right - wide * 0.1, top + 10], [right + wide * 0.03, base - 16],
                [right, base - 9],
                [right - wide * 0.14, base - 6], [right - wide * 0.16, base + 1], [left + wide * 0.18, base + 1],
                [left + wide * 0.15, base - 6])
            context.oceania(
                ink.ridge, [left + wide * 0.02, base - 9], [left + wide * 0.5, base - 7], [right, base - 9],
                [right - wide * 0.14, base - 5],
                [right - wide * 0.16, base + 1], [left + wide * 0.18, base + 1], [left + wide * 0.15, base - 5])
            context.oceania(
                ink.slope, [right - wide * 0.24, base - 8], [right - wide * 0.3, top + 8],
                [right - wide * 0.1, top + 10], [right + wide * 0.03, base - 16],
                [right, base - 9])
            for part in stride(from: 0.1, to: 0.94, by: 0.12) {
                let spot = left + wide * part
                context.oceania(
                    ink.mid, [spot, base - 14], [spot + 1.8, base - 13], [spot + 1.2, base - 8.4],
                    [spot - 0.4, base - 8.6])
            }
        }

        static let rocks: NativeCountryDrawing = { context, ink in
            rock(context, ink, [134, 216, 75, 26])
            context.oceania(
                ink.oceaniaForest, [136, 58], [142, 36, 160, 28], [176, 18, 194, 26], [212, 38, 216, 58],
                [196, 54, 176, 59], [156, 55, 136, 58])
            context.oceaniaCanopy(
                [
                    [134, 57, 12], [216, 57, 13], [139, 48, 16], [213, 47, 17], [146, 38, 18], [208, 36, 19],
                    [156, 30, 19],
                    [198, 28, 20], [167, 24, 20], [186, 23, 21], [176, 21, 19], [150, 50, 17], [164, 42, 20],
                    [182, 38, 22],
                    [199, 45, 20], [172, 54, 18], [190, 56, 18], [157, 58, 14], [205, 58, 14],
                ], ink)
            for (left, top) in [
                (160.0, 27.0), (178.0, 18.0), (146.0, 37.0), (194.0, 26.0), (182.0, 36.0), (206.0, 40.0), (164.0, 42.0),
            ] {
                context.fill(
                    .oceaniaCrown(CGPoint(x: left, y: top), CGSize(width: 8.4, height: 4), lobes: 6),
                    with: .color(ink.oceaniaMeadow))
            }
            var under = context
            under.clip(to: sea)
            under.oceania(
                ink.ridge, [146, 75], [204, 75], [210, 88], [222, 98], [222, 132], [126, 132], [136, 108], [142, 92])
            under.oceania(
                ink.deep, [178, 75], [204, 75], [210, 88], [222, 98], [222, 132], [184, 132], [190, 104])
            under.oceania(ink.ridge, [103, 74], [115, 74], [120, 92], [130, 130], [92, 130], [101, 92])
            for shaft in [[60.0, 80.0, 50.0], [76, 88, 66], [128, 138, 118]] {
                under.oceania(ink.slope, [shaft[0], 74], [shaft[0] + 9, 73], [shaft[2] + 24, 128], [shaft[2], 128])
            }
            context.oceaniaWaves(
                ink.pale, [62, 79.4, 12], [120, 75.4, 13], [140, 76.6, 20], [184, 76, 20], [96, 76.4, 12])
        }

        static let reef: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.oceaniaSand, [0, 132], [30, 121, 66, 122], [100, 124, 128, 121], [170, 117, 222, 119], [222, 132])
            for (left, base, tall, color) in [
                (134.0, 126.0, 17.0, ink.roof), (186.0, 124.0, 22.0, ink.accent), (212.0, 125.0, 18.0, ink.roof),
                (112.0, 127.0, 11.0, ink.accent),
            ] {
                staghorn(context, color, CGPoint(x: left, y: base), tall)
            }
            for (left, base, wide) in [(152.0, 127.0, 18.0), (192.0, 129.0, 18.0), (96.0, 129.0, 14.0)] {
                brain(context, ink, left, base, wide)
            }
            context.oceania(
                ink.oceaniaThatch, [158, 112], [168, 109, 180, 112], [174, 115, 171, 115], [170, 124], [167, 124],
                [166.6, 115, 158, 112])
            context.oceania(ink.oceaniaStraw, [158, 112], [168, 109, 180, 112], [169, 113.6, 158, 112])
            for (left, tall) in [(86.0, 12.0), (124.0, 10.0), (184.0, 14.0), (218.0, 13.0)] {
                context.oceaniaBlades(CGPoint(x: left, y: 129), height: tall, spread: 4, count: 5, ink.oceaniaMeadow)
            }
            for (left, top) in [
                (122.0, 92.0), (131.0, 97.0), (118.0, 100.0), (128.0, 105.0), (139.0, 91.0), (141.0, 102.0),
            ] {
                context.oceania(
                    ink.accent, [left, top], [left + 3, top - 2.4, left + 6.4, top], [left + 3, top + 2.4, left, top])
                context.oceania(ink.accent, [left + 0.8, top], [left - 2, top - 1.8], [left - 2, top + 1.8])
                context.fill(.box(left + 3.6, top - 1.3, 0.9, 2.6), with: .color(ink.pale))
            }
            context.ground(ink)
        }

        private static func staghorn(_ context: GraphicsContext, _ color: Color, _ foot: CGPoint, _ tall: Double) {
            for (lean, climb, fork) in [
                (-0.5, 0.8, 0.5), (0.0, 1.0, 0.55), (0.52, 0.84, 0.45), (-0.24, 0.66, 0.3), (0.28, 0.7, 0.3),
            ] {
                context.oceaniaLine(
                    color, 2, [foot.x, foot.y], [foot.x + lean * tall * 0.3, foot.y - tall * fork],
                    [foot.x + lean * tall, foot.y - tall * climb])
                context.oceaniaLine(
                    color, 1.5, [foot.x + lean * tall * 0.54, foot.y - tall * climb * 0.62],
                    [foot.x + lean * tall * 0.5 + 3, foot.y - tall * climb * 0.88])
            }
        }

        private static func brain(
            _ context: GraphicsContext, _ ink: NativeCountryInk, _ left: Double, _ base: Double, _ wide: Double
        ) {
            let half = wide / 2
            context.oceania(
                ink.stone, [left, base], [left, base - half * 1.1, left + half, base - half * 1.1],
                [left + wide, base - half * 1.1, left + wide, base])
            for part in [0.3, 0.55, 0.8] {
                context.oceaniaLine(
                    ink.slope, 0.9, [left + half * (1 - part), base - 1.4],
                    [left + half, base - half * 1.7 * part, left + half * (1 + part), base - 1.4])
            }
        }

        static func turtle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let stroke = cos(travel * 5 * .pi)
            let shell = context.oceaniaPlaced(
                CGPoint(x: 46 + 36 * travel, y: 103 - 6 * sin(travel * .pi / 2) + 0.8 * stroke),
                turn: -0.14 + 0.06 * stroke, scale: 1.3)
            flipper(
                shell.oceaniaPlaced(CGPoint(x: 9, y: -4), turn: 0.3 + 0.46 * stroke, scale: 0.86), ink, ink.oceaniaReed)
            shell.oceania(ink.oceaniaReed, [-11, 1], [-17, -1, -20.4, 2 - stroke], [-17, 4.4, -11, 4.4])
            shell.oceania(ink.oceaniaStraw, [-14, 3], [-4, 8, 8, 6.4], [14, 4.4, 14, 1], [-14, 1])
            shell.oceania(
                ink.oceaniaReed, [10, -2.6], [15, -7, 20, -4.6], [24, -3, 24, -0.6], [21, 2, 17, 1.8], [13, 3, 10, 3])
            shell.oceania(ink.oceaniaStraw, [12, 2.4], [17, -0.4, 23.6, -0.4], [21, 2, 17, 1.8], [14, 3, 12, 2.4])
            shell.oceania(
                ink.oceaniaHusk, [-16, 3.4], [-13, -9, 1, -9.6], [12, -9, 15, 1.4], [8, 5, -4, 5.4],
                [-11, 5.4, -16, 3.4])
            for plate in [
                [[-11.0, -1.4], [-8, -5.8], [-3.6, -6.2], [-3, -1.4], [-6, 1.4]],
                [[-2.4, -6.6], [3.6, -6.8], [4.6, -2], [1, 0.6], [-1.8, -1.8]],
                [[4.8, -6.4], [9.4, -4], [11, -0.8], [7.4, 1], [5.8, -2]],
                [[-13.4, 1.8], [-11, -0.2], [-6.8, 2.4], [-8, 4]],
                [[-5.4, 2.4], [-2, -0.4], [0.4, 1.6], [-1, 4]], [[1.8, 1.6], [5, -1], [6.8, 2], [4, 3.6]],
            ] {
                shell.fill(.oceania(plate), with: .color(ink.oceaniaThatch))
            }
            shell.disc(CGPoint(x: 19.6, y: -2.4), 1, ink.deep)
            shell.disc(CGPoint(x: 19.9, y: -2.6), 0.4, ink.pale)
            shell.oceania(ink.oceaniaReed, [-9, 3.6], [-13, 5, -17, 9 - 1.6 * stroke], [-12, 9, -6, 5])
            flipper(shell.oceaniaPlaced(CGPoint(x: 8, y: 2.6), turn: 0.74 + 0.4 * stroke), ink, ink.oceaniaReed)
        }

        private static func flipper(_ fin: GraphicsContext, _ ink: NativeCountryInk, _ color: Color) {
            fin.oceania(color, [3, -1.4], [6, 5, 0, 12], [-5, 17.4, -11, 19], [-9, 12, -5.4, 7], [-3, 3, -3, 0.6])
            fin.oceania(ink.oceaniaStraw, [-3, 0.6], [-3, 3, -5.4, 7], [-9, 12, -11, 19], [-10, 11, -6.6, 6])
            for (left, top, wide) in [(-1.6, 3.4, 3.0), (-2.6, 7.4, 2.8), (-5.6, 11.4, 2.6)] {
                fin.oceania(
                    ink.oceaniaStraw, [left, top], [left + wide, top - 0.8], [left + wide * 0.8, top + 1.8],
                    [left - 0.4, top + 2])
            }
        }
    }
#endif
