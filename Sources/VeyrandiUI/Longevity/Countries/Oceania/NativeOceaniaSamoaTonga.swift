#if os(iOS)
    import SwiftUI

    enum NativeSamoaScene {
        static let grove: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [54, 132], [96, 84, 146, 66], [178, 54, 220, 60], [220, 132])
            context.oceania(ink.slope, [40, 132], [80, 106, 130, 98], [190, 88, 220, 92], [220, 132])
            context.palm(98, base: 118, height: 56, lean: -7, ink)
            context.oceaniaBush(66...224, base: 118, size: 12, ink.oceaniaForest)
        }

        static let fale: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [30, 132], [70, 116, 120, 115], [220, 113], [220, 132])
            context.oceaniaPill(ink.mid, 108, 111, (118, 24))
            context.oceaniaPill(ink.stone, 114, 106, (106, 11))
            context.oceaniaPill(ink.pale, 114, 106, (106, 4))
            for index in 0..<6 {
                context.fill(.box(130 + Double(index) * 13, 86, 1.6, 21), with: .color(ink.oceaniaHusk))
            }
            for (left, drop) in [(133.0, 8.0), (161.0, 11.0), (189.0, 6.0)] {
                context.fill(.box(left, 88, 12, drop), with: .color(ink.oceaniaStraw))
                context.fill(.box(left, 88 + drop / 2, 12, 0.8), with: .color(ink.oceaniaThatch))
            }
            for index in 0..<8 {
                let left = 118 + Double(index) * 13.6
                context.fill(.box(left, 86, 2.8, 23), with: .color(ink.oceaniaThatch))
                context.fill(.box(left + 1.8, 86, 1, 23), with: .color(ink.oceaniaHusk))
            }
            roof(context, ink)
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(ink.oceaniaHusk, [110, 86], [166, 98, 222, 86], [222, 82], [110, 82])
            context.oceania(
                ink.oceaniaThatch, [108, 88], [112, 46, 144, 32], [188, 32], [220, 46, 224, 88],
                [166, 97, 108, 88])
            context.oceania(
                ink.oceaniaHusk, [180, 32], [188, 32], [220, 46, 224, 88], [212, 90.6, 200, 91.6], [200, 52, 180, 32])
            for (level, half) in [(46.0, 34.0), (59.0, 43.0), (72.0, 49.0)] {
                context.oceaniaLine(
                    ink.oceaniaHusk, 0.9, [166 - half, level], [166, level + 7, 166 + half * 0.7, level + 2.6])
            }
            context.fill(
                Capsule().path(in: CGRect(x: 139, y: 28, width: 54, height: 6)), with: .color(ink.oceaniaStraw))
            for index in 0..<8 {
                context.fill(.box(143 + Double(index) * 6.4, 27, 1.6, 8), with: .color(ink.oceaniaHusk))
            }
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.oceaniaBush(176...222, base: 131, size: 8, ink.oceaniaForest)
            for (center, top) in [(182.0, 121.0), (194.0, 119.0), (207.0, 120.0)] {
                context.disc(CGPoint(x: center, y: top), 1.7, ink.roof)
            }
            context.oceania(ink.slope, [10, 132], [26, 126, 44, 126], [160, 126], [176, 132])
            context.ground(ink)
        }

        static func bus(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 34 + 60 * travel
            context.fill(.box(left + 1, 121, 45, 4), with: .color(ink.deep))
            context.oceania(
                ink.accent, [left, 101], [left + 35, 101], [left + 36, 111], [left + 45, 112], [left + 47, 116],
                [left + 47, 122], [left, 122])
            context.oceaniaPill(ink.pale, left - 1.5, 98.6, (40, 3.4))
            context.fill(.box(left, 113, 36, 2), with: .color(ink.pale))
            context.fill(.box(left, 116.4, 47, 2), with: .color(ink.roof))
            context.windows(CGRect(x: left + 1, y: 102, width: 28, height: 11), columns: 5, rows: 1, ink.deep)
            context.fill(.box(left + 30.6, 103.6, 4, 7.4), with: .color(ink.pale))
            context.disc(CGPoint(x: left + 45.4, y: 115), 1.3, ink.pale)
            for wheel in [9.0, 38.0] {
                context.disc(CGPoint(x: left + wheel, y: 124.6), 4.2, ink.deep)
                context.disc(CGPoint(x: left + wheel, y: 124.6), 1.7, ink.stone)
            }
        }
    }

    enum NativeTongaScene {
        static let grove: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [40, 132], [80, 106, 130, 104], [220, 100], [220, 132])
            for (center, height, lean) in [
                (92.0, 44.0, -6.0), (150.0, 62.0, -5.0), (166.0, 48.0, 6.0), (210.0, 74.0, 4.0),
            ] {
                context.palm(center, base: 118, height: height, lean: lean, ink)
            }
            context.oceaniaCanopy(108, base: 118, height: 34, ink)
            context.oceaniaBush(70...224, base: 119, size: 9, ink.oceaniaForest)
        }

        static let trilithon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [30, 132], [70, 116, 118, 115], [220, 113], [220, 132])
            context.oceania(
                ink.pale, [118, 124], [119, 88], [117, 60], [120, 40], [139, 40], [141, 62], [139, 92], [142, 124])
            context.oceania(
                ink.stone, [132, 124], [133, 90], [131, 62], [133, 40], [139, 40], [141, 62], [139, 92], [142, 124])
            context.oceania(
                ink.pale, [176, 124], [178, 90], [176, 64], [178, 42], [197, 42], [198, 66], [201, 90], [202, 124])
            context.oceania(
                ink.stone, [191, 124], [192, 92], [189, 66], [191, 42], [197, 42], [198, 66], [201, 90], [202, 124])
            context.oceania(
                ink.haze, [110, 45], [113, 41], [156, 42], [158, 44.6], [160, 42], [205, 44], [208, 48], [207, 58],
                [158, 57], [111, 56])
            context.oceania(ink.slope, [111, 53], [158, 54], [207.4, 55], [207, 58.6], [158, 58], [111, 57])
            for (left, top, width) in [
                (122.0, 68.0, 5.0), (126.0, 84.0, 4.0), (121.0, 99.0, 6.0), (134.0, 76.0, 3.4), (135.0, 108.0, 4.0),
                (181.0, 74.0, 5.0), (184.0, 94.0, 4.4), (180.0, 108.0, 5.0), (193.0, 82.0, 3.6), (195.0, 104.0, 4.0),
                (124.0, 46.0, 5.0), (146.0, 49.0, 6.0), (171.0, 47.0, 5.0), (190.0, 50.0, 6.0),
            ] {
                context.oceaniaOval(ink.slope, left, top, (width, 2.4))
            }
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaStraw, [144, 132], [152, 118], [170, 118], [182, 132])
            context.oceaniaBush(112...146, base: 131, size: 5, ink.oceaniaForest)
            context.oceaniaBush(178...222, base: 131, size: 6, ink.oceaniaForest)
            context.ground(ink)
        }

        static func foxes(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, start) in [(66.0, 74.0), (63.0, 86.0), (88.0, 64.0)].enumerated() {
                let place = CGPoint(x: start.0 + 50 * travel, y: start.1 - 50 * sin(travel * .pi / 2))
                let beat = 0.7 + 0.5 * sin(travel * 30 + Double(index) * 1.9)
                let size = index == 0 ? 1.15 : 0.85
                for side in [-1.0, 1.0] {
                    var wing = context.oceaniaPlaced(place, turn: 0.16, scale: size)
                    wing.scaleBy(x: side, y: 1)
                    wing.oceania(
                        ink.ridge, [0, -1.6], [5, -7 * beat, 11, -6 * beat], [15, -1 * beat, 16, 5 * beat],
                        [12.6, 1, 10, 4], [7.4, 0.6, 5, 4.4], [2.6, 1, 0, 3])
                }
                let body = context.oceaniaPlaced(place, turn: 0.16, scale: size)
                body.oceaniaOval(ink.accent, -2.2, -3, (4.4, 7.4))
                body.oceania(ink.ridge, [-2, -3], [-1.8, -6.4], [0, -5], [1.8, -6.4], [2, -3], [0, -1.6])
            }
        }
    }

    enum NativeAmericanSamoaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [60, 132], [88, 104, 104, 96], [118, 82, 136, 74], [150, 60, 164, 50], [176, 30, 188, 22],
                [198, 20, 204, 28], [212, 40, 220, 44], [220, 132])
            context.oceania(
                ink.mid, [188, 22], [198, 20, 204, 28], [212, 40, 220, 44], [220, 132], [170, 132], [186, 96],
                [178, 70], [190, 44])
            context.oceania(
                ink.mid, [164, 50], [158, 74], [166, 92], [150, 112], [138, 112], [148, 84], [152, 62])
            context.oceania(ink.mid, [118, 83], [116, 98], [122, 112], [106, 112], [110, 92])
            context.oceaniaBush(80...224, base: 114, size: 10, ink.oceaniaForest)
        }

        static let stacks: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [22, 132], [32, 113, 54, 110], [220, 110], [220, 132])
            for (center, height) in [(182.0, 26.0), (196.0, 34.0)] {
                context.palm(center, base: 86, height: height, lean: center < 190 ? -4 : 3, ink)
            }
            for (center, height, lean) in [(126.0, 26.0, -6.0), (137.0, 38.0, -2.0), (147.0, 30.0, 5.0)] {
                context.palm(center, base: 70, height: height, lean: lean, ink)
            }
            rock(context, ink, center: 136, top: 66, half: 24)
            rock(context, ink, center: 190, top: 82, half: 17)
        }

        private static func rock(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, top: Double, half: Double
        ) {
            let tall = 118 - top
            context.oceaniaBush(
                (center - half * 0.86)...(center + half * 0.86), base: top + 3, size: half * 0.36, ink.leaf)
            context.oceania(
                ink.stone, [center - half * 0.7, 119], [center - half * 0.82, top + tall * 0.78],
                [center - half * 0.66, top + tall * 0.62], [center - half * 1.04, top + tall * 0.34],
                [center - half * 0.94, top + tall * 0.1], [center - half * 0.4, top], [center + half * 0.5, top - 1],
                [center + half, top + tall * 0.12], [center + half * 1.02, top + tall * 0.36],
                [center + half * 0.7, top + tall * 0.6], [center + half * 0.84, top + tall * 0.8],
                [center + half * 0.74, 119])
            context.oceania(
                ink.ridge, [center + half * 0.06, 119], [center + half * 0.2, top + tall * 0.66],
                [center - half * 0.08, top + tall * 0.4], [center + half * 0.16, top + tall * 0.16],
                [center + half * 0.5, top - 1], [center + half, top + tall * 0.12],
                [center + half * 1.02, top + tall * 0.36], [center + half * 0.7, top + tall * 0.6],
                [center + half * 0.84, top + tall * 0.8], [center + half * 0.74, 119])
            for (part, width) in [(0.3, 0.5), (0.48, 0.36), (0.74, 0.44)] {
                context.oceaniaLine(
                    ink.slope, 1.1, [center - half * 0.8, top + tall * part],
                    [center - half * (0.8 - width), top + tall * part + 2])
            }
            for (offset, width) in [(-1.05, 0.9), (-0.3, 0.8), (0.3, 0.8)] {
                context.oceaniaOval(ink.pale, center + half * offset, 115.4, (half * width, 4.6))
            }
        }

        static let reef: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [100, 132], [104, 119], [220, 119], [220, 132])
            context.oceaniaWaves(
                ink, [50, 117, 16], [92, 123, 20], [150, 122, 18], [196, 124.6, 14], [70, 126, 12])
            context.ground(ink)
        }

        static func tropicbird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 67 + 25 * travel, y: 92 - 44 * travel)
            let local = context.oceaniaPlaced(place, turn: -0.4, scale: 1.25), beat = sin(travel * 26 + 1)
            for drop in [1.0, 4.0] {
                local.oceaniaLine(ink.roof, 1, [-9, 0.4], [-18, drop - 2, -27, drop + 1])
            }
            local.oceania(ink.slope, [2, -1], [-1, -9 - 3 * beat, -9, -13 - 4 * beat], [-6, -5, -3, 1])
            local.oceania(
                ink.haze, [-12, 1], [-6, -4, 4, -3.4], [10, -3.4, 11, -0.6], [6, 3.6, -2, 3], [-8, 2.6, -12, 1])
            local.oceania(ink.stone, [4, -1.4], [6, -10 - 3 * beat, 0, -16 - 4 * beat], [-2, -7, -2.4, 1])
            local.oceaniaLine(ink.ridge, 1, [3.4, -4 - beat], [1, -13 - 3.4 * beat])
            local.oceania(ink.accent, [10.4, -1.8], [16, 0.4], [10.4, 0.8])
            local.oceaniaLine(ink.deep, 0.9, [7, -1.8], [9.4, -1.6])
        }
    }
#endif
