#if os(iOS)
    import SwiftUI

    enum NativeMicronesiaScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [56, 132], [78, 104], [90, 96], [96, 62], [102, 50], [118, 46], [130, 52], [138, 70],
                [160, 82], [190, 74, 220, 80], [220, 132])
            context.oceania(
                ink.mid, [118, 46], [130, 52], [138, 70], [160, 82], [166, 112], [120, 112], [126, 84], [116, 66])
            context.oceaniaBush(72...224, base: 104, size: 14, ink.oceaniaForest)
            context.palm(150, base: 90, height: 52, lean: -6, ink)
            context.palm(196, base: 80, height: 60, lean: 5, ink)
            context.oceaniaCanopy(172, base: 82, height: 44, ink)
        }

        static let ruins: NativeCountryDrawing = { context, ink in
            context.fill(.box(150, 62, 70, 30), with: .color(ink.ridge))
            courses(context, ink, CGRect(x: 150, y: 60, width: 76, height: 28))
            context.oceania(ink.ridge, [109, 88], [107, 62], [136, 62], [136, 88])
            courses(context, ink, CGRect(x: 109, y: 62, width: 26, height: 21))
            context.oceaniaLine(ink.pale, 4, [104, 61], [120, 61.6, 137, 59])
            context.fill(.box(112, 82, 108, 38), with: .color(ink.ridge))
            courses(context, ink, CGRect(x: 112, y: 82, width: 114, height: 36))
            context.fill(.box(160, 90, 24, 30), with: .color(ink.pale))
            context.fill(.box(163.4, 94, 17.2, 26), with: .color(ink.deep))
            context.oceaniaPill(ink.haze, 154, 86, (36, 5))
        }

        private static func courses(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let rows = Int(frame.height / 5)
            for row in 0..<rows {
                let level = frame.minY + Double(row) * 5.1
                if row % 2 == 0 {
                    var left = frame.minX - 4 + Double(row % 4) * 1.5, index = row
                    while left < frame.maxX {
                        let width = min(18 + Double((index * 7) % 13), frame.maxX + 3 - left)
                        context.oceaniaPill([ink.stone, ink.slope, ink.pale][index % 3], left, level, (width, 4.4))
                        left += width + 0.8
                        index += 1
                    }
                } else {
                    for index in 0..<Int(frame.width / 5.4) {
                        let left = frame.minX + Double(index) * 5.4
                        context.oceania(
                            index % 4 == 1 ? ink.stone : ink.slope, [left, level + 2.2], [left + 1.3, level],
                            [left + 3.4, level], [left + 4.7, level + 2.2], [left + 3.4, level + 4.4],
                            [left + 1.3, level + 4.4])
                    }
                }
            }
        }

        static let canal: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [18, 132], [30, 119, 50, 117], [220, 117], [220, 132])
            context.oceaniaWaves(ink, [54, 120, 14], [110, 121, 18], [150, 125, 20], [66, 126, 14])
            for center in [202.0, 214.0] {
                for foot in [-8.0, -4.0, 0.0, 4.0, 8.0] {
                    context.oceaniaLine(
                        ink.deep, 1.3, [center, 108], [center + foot * 0.9, 112, center + foot, 130])
                }
            }
            context.oceaniaBush(190...224, base: 111, size: 12, ink.leaf)
            context.oceaniaBush(196...224, base: 104, size: 11, ink.leaf)
            context.ground(ink)
        }

        static func canoe(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 36 + 64 * travel
            for (offset, lift) in [
                (14.0, 0.0), (19.0, 0.0), (24.0, 0.0), (29.0, 0.0), (16.6, 4.0), (21.6, 4.0), (26.6, 4.0),
            ] {
                context.disc(
                    CGPoint(x: left + offset, y: 116.4 - lift), 2.8, lift > 0 ? ink.leaf : ink.oceaniaForest)
            }
            context.oceania(
                ink.accent, [left - 1, 113.4], [left + 8, 117.4], [left + 36, 117.4], [left + 46, 112.6],
                [left + 40, 124], [left + 5, 124])
            context.fill(.box(left + 5, 119, 36, 1.2), with: .color(ink.pale))
            for beam in [12.0, 31.0] {
                context.oceaniaLine(ink.oceaniaHusk, 1.3, [left + beam, 118], [left + beam + 1, 126])
            }
            context.oceania(
                ink.deep, [left + 6, 125], [left + 22, 126.4, left + 39, 124.6], [left + 36, 128], [left + 9, 128])
        }
    }

    enum NativePalauScene {
        static let islands: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [70, 92], [74, 80, 86, 78], [100, 76, 104, 92])
            context.oceania(ink.stone, [128, 92], [132, 66, 146, 64], [160, 66, 164, 92])
            context.cloud(92, 40, width: 34, ink)
            context.oceania(ink.mid, [14, 132], [22, 96, 48, 90], [220, 90], [220, 132])
            context.oceania(ink.slope, [28, 105], [34, 92, 50, 90], [220, 90], [220, 97], [60, 97, 28, 105])
        }

        static let rocks: NativeCountryDrawing = { context, ink in
            rock(context, ink, center: 122, half: 19, top: 58)
            rock(context, ink, center: 188, half: 36, top: 24)
            context.palm(176, base: 34, height: 18, lean: -3, ink)
            context.palm(201, base: 36, height: 20, lean: 3, ink)
        }

        private static func rock(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, half: Double, top: Double
        ) {
            context.oceania(
                ink.ridge, [center - half * 0.6, 90], [center - half * 0.7, 110, center - half * 1.1, 132],
                [center + half * 1.1, 132], [center + half * 0.7, 110, center + half * 0.6, 90])
            context.oceania(
                ink.pale, [center - half * 0.94, 80], [center - half * 0.6, 86, center - half * 0.6, 93],
                [center + half * 0.6, 93], [center + half * 0.6, 86, center + half * 0.94, 80])
            context.oceania(
                ink.stone, [center + half * 0.1, 80], [center + half * 0.16, 93], [center + half * 0.6, 93],
                [center + half * 0.6, 86, center + half * 0.94, 80])
            let tall = 82 - top
            context.oceania(
                ink.leaf, [center - half, 82],
                [center - half * 1.08, top + tall * 0.4, center - half * 0.6, top + tall * 0.24],
                [center - half * 0.3, top - tall * 0.02, center + half * 0.1, top],
                [center + half * 0.5, top, center + half * 0.72, top + tall * 0.26],
                [center + half * 1.08, top + tall * 0.44, center + half, 82])
            context.oceania(
                ink.oceaniaForest, [center + half * 0.1, top],
                [center + half * 0.5, top, center + half * 0.72, top + tall * 0.26],
                [center + half * 1.08, top + tall * 0.44, center + half, 82], [center + half * 0.2, 82],
                [center + half * 0.5, top + tall * 0.6, center + half * 0.1, top])
            context.oceaniaBush((center - half)...(center + half * 0.3), base: 82, size: half * 0.24, ink.leaf)
            context.oceaniaBush((center + half * 0.3)...(center + half), base: 82, size: half * 0.24, ink.oceaniaForest)
            for (across, down) in [(-0.6, 0.62), (-0.24, 0.36), (-0.2, 0.74)] {
                context.oceaniaOval(
                    ink.oceaniaForest, center + half * across, top + tall * down, (half * 0.34, half * 0.13))
            }
        }

        static let reef: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.ridge, [22, 132], [56, 121, 90, 124], [130, 118, 160, 122], [190, 116, 220, 119], [220, 132])
            for (center, base, height) in [(64.0, 125.0, 11.0), (148.0, 122.0, 15.0), (206.0, 120.0, 17.0)] {
                for side in [-1.0, -0.4, 0.4, 1.0] {
                    context.oceaniaLine(
                        center == 148 ? ink.accent : ink.roof, 2, [center, base],
                        [
                            center + side * height * 0.5, base - height * 0.4, center + side * height * 0.6,
                            base - height * (1.1 - abs(side) * 0.3),
                        ])
                }
            }
            for (center, base, width, color) in [
                (94.0, 126.0, 17.0, ink.leaf), (166.0, 124.0, 20.0, ink.stone), (118.0, 124.0, 11.0, ink.slope),
                (188.0, 122.0, 13.0, ink.oceaniaMeadow),
            ] {
                context.dome(center, base: base + 3, width: width, height: width * 0.58, color)
            }
            for (left, top) in [(158.0, 101.0), (168.0, 105.0), (156.0, 107.0)] {
                context.oceania(
                    ink.pale, [left, top], [left + 4, top - 3, left + 8, top], [left + 11, top - 2.2],
                    [left + 11, top + 2.2], [left + 8, top], [left + 4, top + 3, left, top])
            }
            context.ground(ink)
        }

        static func turtle(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 52 + 62 * travel, y: 109 - 3 * sin(travel * 7))
            let local = context.oceaniaPlaced(place, turn: -0.14, scale: 1.1), stroke = 3 * sin(travel * 22)
            local.oceania(ink.oceaniaStraw, [-10, 1], [-17, 3, -18, 6.4 - stroke * 0.4], [-12, 6, -8, 3])
            local.oceania(ink.oceaniaThatch, [6, 1], [4, 9 + stroke, -4, 13 + stroke], [-3, 7 + stroke * 0.5, 1, 2])
            local.oceaniaOval(ink.oceaniaStraw, 10.6, -4, (8.6, 6))
            local.oceania(ink.accent, [-13, 2], [-10, -8, 0, -8.4], [9, -8, 13, 0.6], [6, 4, -13, 2])
            for left in [-7.6, -1.2, 5.0] {
                local.oceania(
                    ink.roof, [left, -1.6], [left + 1.2, -5], [left + 3.8, -5], [left + 5, -1.6], [left + 2.5, 0.8])
            }
            local.oceania(ink.oceaniaStraw, [-12, 2.4], [0, 6.6, 12, 1.4], [0, 3.4, -12, 2.4])
            local.oceania(ink.oceaniaStraw, [8, 1], [11, 8 + stroke, 6, 13 + stroke], [4, 7 + stroke * 0.5, 4, 2])
            local.disc(CGPoint(x: 16, y: -1.8), 0.9, ink.deep)
        }
    }
#endif
