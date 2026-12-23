#if os(iOS)
    import SwiftUI

    enum NativeSamoaScene {
        static let grove: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [54, 132], [74, 96, 100, 84], [116, 78, 130, 66], [156, 44, 184, 50], [206, 56, 222, 52],
                [222, 132])
            context.oceania(
                ink.slope, [40, 132], [66, 110, 98, 102], [120, 98, 134, 90], [152, 84, 170, 92], [198, 100, 222, 94],
                [222, 132])
            context.oceaniaTree(CGPoint(x: 84, y: 119), CGSize(width: 25, height: 34), ink)
            context.oceaniaPalm(CGPoint(x: 103, y: 119), height: 62, lean: -8, ink)
            context.oceaniaThicket(62...224, base: 120, height: 11, ink)
        }

        static let fale: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [30, 132], [66, 117, 116, 116], [222, 115], [222, 132])
            context.oceania(ink.oceaniaForest, [96, 132], [104, 121, 124, 120], [222, 120], [222, 132])
            context.oceania(ink.ridge, [112, 122], [114, 107], [224, 107], [224, 122])
            context.oceaniaStones(
                CGRect(x: 113, y: 109, width: 111, height: 13), course: 4.4, [ink.slope, ink.mid, ink.stone, ink.slope])
            context.oceaniaPill(ink.pale, 111, 105.6, (118, 3.6))
            for (step, width) in [(0.0, 20.0), (1.0, 23.0), (2.0, 26.0)] {
                let top = 109 + step * 4.4
                context.fill(.box(158 - width / 2, top, width, 4.4), with: .color(ink.stone))
                context.fill(.box(158 - width / 2, top, width, 1.3), with: .color(ink.pale))
            }
            room(context, ink)
            roof(context, ink)
        }

        private static func room(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for index in 0..<7 {
                context.fill(.box(125 + Double(index) * 14, 84, 1.8, 21.6), with: .color(ink.oceaniaHusk))
            }
            for left in [152.0, 162.0, 172.0] {
                context.fill(.box(left, 84, 3.2, 21.6), with: .color(ink.oceaniaReed))
            }
            for (left, drop) in [(118.0, 9.0), (139.0, 6.0), (181.0, 12.0), (202.0, 7.0)] {
                context.fill(.box(left, 86, 11, drop), with: .color(ink.oceaniaStraw))
                for fold in stride(from: 88.2, to: 86 + drop, by: 2.4) {
                    context.fill(.box(left, fold, 11, 0.8), with: .color(ink.oceaniaThatch))
                }
            }
            context.oceania(
                ink.oceaniaHusk, [139, 100], [148, 100], [146.6, 104, 143.5, 104], [140.4, 104, 139, 100])
            context.fill(.box(139.8, 103, 1.1, 2.8), with: .color(ink.oceaniaHusk))
            context.fill(.box(146.2, 103, 1.1, 2.8), with: .color(ink.oceaniaHusk))
            for index in 0..<9 {
                let left = 113 + Double(index) * 12.7
                context.fill(.box(left, 84, 3, 22), with: .color(ink.oceaniaThatch))
                context.fill(.box(left + 2, 84, 1.1, 22), with: .color(ink.oceaniaHusk))
            }
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(ink.oceaniaHusk, [110, 88], [166, 99, 224, 88], [224, 82], [110, 82])
            let shell = Path.oceania([
                [106, 88], [110, 62, 124, 36, 146, 27], [184, 27], [206, 36, 221, 62, 226, 88], [166, 99, 106, 88],
            ])
            context.fill(shell, with: .color(ink.oceaniaThatch))
            var shaded = context
            shaded.clip(to: shell)
            shaded.oceania(
                ink.oceaniaReed, [178, 24], [190, 26], [230, 60, 230, 100], [204, 100], [206, 56, 178, 24])
            context.oceaniaThatched(
                shell, [34, 41, 48, 55, 62, 69, 76, 83], across: 100...230, bend: 6, ink.oceaniaReed)
            shaded.oceaniaThatched(
                Path.oceania([[178, 24], [190, 26], [230, 60, 230, 100], [204, 100], [206, 56, 178, 24]]),
                [34, 41, 48, 55, 62, 69, 76, 83], across: 100...230, bend: 6, ink.oceaniaHusk)
            context.oceaniaPill(ink.oceaniaHusk, 140, 24.6, (50, 5.4))
            context.oceaniaPill(ink.oceaniaStraw, 141, 22, (48, 5))
            for index in 0..<7 {
                context.fill(.box(145 + Double(index) * 6.4, 20.6, 1.7, 9.6), with: .color(ink.oceaniaHusk))
            }
        }

        static let road: NativeCountryDrawing = { context, ink in
            for (center, height) in [(181.0, 11.0), (196.0, 14.0), (212.0, 12.0)] {
                context.oceaniaBlades(
                    CGPoint(x: center, y: 128), height: height, spread: 7, count: 7, ink.roof)
                context.oceaniaBlades(
                    CGPoint(x: center + 1, y: 128), height: height * 0.62, spread: 5, count: 4, ink.accent)
            }
            context.oceaniaThicket(170...224, base: 130, height: 6, ink)
            context.oceania(ink.slope, [12, 132], [28, 125.4, 50, 125.4], [158, 125.4], [172, 132])
            for index in 0..<9 {
                context.oceaniaOval(ink.pale, 160 - Double(index) * 11, 123.4, (5, 3.2))
            }
            context.ground(ink)
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let bus = context.oceaniaPlaced(
                CGPoint(x: 32 + 58 * travel, y: 126.6 - 0.4 * abs(sin(travel * 34))))
            bus.fill(.box(3, -7, 44, 3.4), with: .color(ink.deep))
            bus.oceania(ink.ridge, [36, -17], [46, -16], [49.4, -14, 49.4, -11], [49.4, -4.4], [36, -4.4])
            bus.fill(.box(47.6, -11.4, 2.4, 5), with: .color(ink.pale))
            bus.oceania(ink.accent, [0, -26], [36, -26], [38.4, -17.4], [38.4, -4], [0, -4])
            bus.fill(.box(0, -16.6, 38.4, 2.2), with: .color(ink.pale))
            bus.fill(.box(0, -7.6, 38.4, 3.6), with: .color(ink.roof))
            bus.oceaniaPill(ink.roof, -1.6, -29, (40, 4.4))
            bus.oceaniaPill(ink.pale, 3, -30.6, (31, 2.2))
            bus.windows(CGRect(x: 0.6, y: -26, width: 29, height: 11), columns: 6, rows: 1, ink.deep)
            bus.fill(.box(30.4, -24, 4, 19), with: .color(ink.deep))
            bus.oceania(ink.pale, [35.4, -24], [36.2, -24], [38, -17.4], [35.4, -17.4])
            for index in 0..<5 {
                let left = 3 + Double(index) * 5.6
                bus.oceania(ink.pale, [left, -11], [left + 2, -13], [left + 4, -11], [left + 2, -9])
            }
            for wheel in [9.0, 41.0] {
                let hub = bus.oceaniaPlaced(CGPoint(x: wheel, y: -2.6), turn: travel * 13)
                hub.disc(.zero, 4.6, ink.deep)
                hub.disc(.zero, 2.5, ink.stone)
                hub.fill(.box(-2.5, -0.5, 5, 1), with: .color(ink.deep))
                hub.fill(.box(-0.5, -2.5, 1, 5), with: .color(ink.deep))
            }
        }
    }

    enum NativeTongaScene {
        static let grove: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [40, 132], [80, 106, 130, 104], [180, 101, 222, 102], [222, 132])
            context.oceaniaTree(CGPoint(x: 90, y: 119), CGSize(width: 17, height: 21), ink)
            context.oceaniaPalm(CGPoint(x: 156, y: 116), height: 34, lean: 3, ink)
            context.oceaniaTree(CGPoint(x: 212, y: 118), CGSize(width: 40, height: 66), ink)
            context.oceaniaThicket(66...224, base: 119, height: 12, ink)
        }

        static let trilithon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [30, 132], [70, 117, 118, 115], [222, 113], [222, 132])
            context.oceania(ink.oceaniaForest, [118, 122], [212, 122], [224, 127], [224, 130], [136, 130])
            context.oceania(
                ink.haze, [132, 43], [146, 41], [160, 42], [178, 41], [182, 60], [168, 62], [150, 61], [132, 60])
            context.oceania(
                ink.slope, [132, 55], [150, 57], [167, 58], [182, 56], [182, 60], [168, 62], [150, 61], [132, 60])
            pillar(context, ink, left: 112, [35, 38, 36, 39])
            pillar(context, ink, left: 173, [38, 34, 33, 37])
            for (left, top) in [(146.0, 46.0), (154.0, 50.0), (163.0, 46.0), (169.0, 52.0)] {
                pit(context, ink.slope, left, top, 3.4)
            }
            for (left, top, count) in [(115.0, 38.0, 4), (184.0, 36.0, 5)] {
                context.oceaniaCanopy(
                    (0..<count).map { [left + Double($0) * 3.6, top - Double($0 % 2), 5.4] }, ink)
            }
            context.oceaniaLine(ink.leaf, 1.1, [118, 38], [121, 46, 117, 56])
            context.oceaniaLine(ink.leaf, 1.1, [196, 37], [193, 46, 197, 57])
        }

        private static func pillar(
            _ context: GraphicsContext, _ ink: NativeCountryInk, left: Double, _ tops: [Double]
        ) {
            context.oceania(
                ink.pale, [left, 125], [left + 2, 108], [left - 0.6, 92], [left + 2, 72], [left + 0.6, 54],
                [left + 2.4, tops[0] + 4], [left + 7, tops[0]], [left + 14, tops[1]], [left + 21, tops[2]],
                [left + 27, tops[3]], [left + 28, 52], [left + 26, 66], [left + 29.4, 84], [left + 28, 104],
                [left + 32, 125])
            context.oceania(
                ink.stone, [left + 21, 125], [left + 22, 104], [left + 19, 86], [left + 22, 66], [left + 20, 50],
                [left + 21, tops[2]], [left + 27, tops[3]], [left + 28, 52], [left + 26, 66], [left + 29.4, 84],
                [left + 28, 104], [left + 32, 125])
            for (across, top, width) in [
                (4.0, 47.0, 4.0), (11.0, 52.0, 5.0), (5.0, 61.0, 5.4), (13.0, 67.0, 3.6), (6.0, 77.0, 4.4),
                (12.0, 83.0, 5.0), (3.4, 92.0, 5.0), (12.0, 98.0, 4.2), (6.0, 107.0, 5.6), (14.0, 113.0, 4.0),
                (5.0, 118.0, 3.6),
            ] {
                pit(context, ink.slope, left + across, top, width)
            }
            for (across, top, width) in [
                (22.4, 46.0, 2.8), (23.0, 60.0, 2.6), (22.0, 74.0, 3.4), (24.0, 88.0, 3.2), (24.0, 101.0, 2.8),
                (25.0, 114.0, 3.4),
            ] {
                pit(context, ink.mid, left + across, top, width)
            }
        }

        private static func pit(
            _ context: GraphicsContext, _ color: Color, _ left: Double, _ top: Double, _ width: Double
        ) {
            context.oceania(
                color, [left, top + width * 0.3], [left + width * 0.4, top], [left + width, top + width * 0.16],
                [left + width * 0.86, top + width * 0.5], [left + width * 0.3, top + width * 0.6])
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            for (center, height) in [(110.0, 9.0), (144.0, 7.0), (172.0, 8.0), (207.0, 10.0)] {
                context.oceaniaBlades(
                    CGPoint(x: center, y: 128), height: height, spread: 6, count: 6, ink.oceaniaForest)
            }
            context.oceania(ink.oceaniaSand, [120, 132], [140, 125.6, 160, 125.6], [178, 125.6, 190, 132])
            context.oceaniaThicket(56...106, base: 131, height: 5, ink)
            context.oceaniaThicket(196...224, base: 131, height: 7, ink)
            context.ground(ink)
        }

        static func foxes(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rise = sin(travel * .pi / 2), beat = travel * 5 * .pi
            fox(
                context.oceaniaPlaced(
                    CGPoint(x: 97 + 12 * travel, y: 72 - 53 * rise), turn: -0.3, scale: 0.68), ink, -cos(beat + 0.7))
            fox(
                context.oceaniaPlaced(
                    CGPoint(x: 55 + 8 * travel, y: 116 - 32 * rise), turn: -0.18, scale: 0.82), ink, -cos(beat - 0.6))
            fox(
                context.oceaniaPlaced(
                    CGPoint(x: 70 + 14 * travel, y: 92 - 46 * rise), turn: -0.24, scale: 1.36), ink, -cos(beat))
        }

        private static func fox(_ bat: GraphicsContext, _ ink: NativeCountryInk, _ beat: Double) {
            let lift = 0.2 + 0.8 * beat
            for (back, reach, color) in [(0.0, 1.0, ink.mid), (-3.0, 0.84, ink.ridge)] {
                func spot(_ across: Double, _ climb: Double) -> [Double] { [across + back, climb * lift * reach] }
                if back < 0 { torso(bat, ink) }
                bat.oceania(
                    color, [5 + back, -1], spot(8.4, -6) + spot(9, -12), spot(8, -20) + spot(1, -25),
                    spot(1.6, -18) + spot(-3.4, -16), spot(-2.6, -11) + spot(-7, -9.4), spot(-5, -4) + [-8, 1],
                    [0, 1.6])
                for end in [spot(-3.4, -16), spot(-7, -9.4)] {
                    bat.oceaniaLine(ink.slope, 0.7, spot(9, -12), end)
                }
            }
        }

        private static func torso(_ bat: GraphicsContext, _ ink: NativeCountryInk) {
            bat.oceaniaLine(ink.deep, 0.9, [-8, 0.6], [-11.6, 1.8])
            bat.oceania(ink.oceaniaHusk, [-9.4, 0.8], [-2, -3.8, 6, -2.8], [9, 0, 6, 2.4], [-2, 4.6, -9.4, 0.8])
            bat.oceania(
                ink.accent, [3, -3.2], [6.6, -4, 9.4, -2.6], [10, 0, 8.4, 2], [5, 3, 3.6, 2.8], [5, 0, 3, -3.2])
            bat.oceania(
                ink.oceaniaHusk, [8.6, -2.6], [8.2, -5.8], [10, -4.2], [11.4, -6], [12, -3], [15, -0.8], [14.6, 0.6],
                [11, 2, 8.6, 1.4])
            bat.disc(CGPoint(x: 11.9, y: -1.2), 0.65, ink.pale)
        }
    }
#endif
