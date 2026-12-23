#if os(iOS)
    import SwiftUI

    enum NativeGuamScene {
        static let bay: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [74, 132], [94, 92, 112, 84], [128, 62, 142, 58], [160, 56, 172, 66], [196, 50, 220, 48],
                [220, 132])
            context.oceania(
                ink.slope, [60, 132], [84, 100, 104, 96], [126, 84, 146, 86], [190, 76, 220, 80], [220, 132])
            for (top, foot) in [(118.0, 108.0), (134.0, 126.0), (150.0, 146.0)] {
                context.oceania(ink.stone, [top, 90], [top + 3, 90], [foot + 7, 114], [foot, 114])
            }
            context.oceania(ink.mid, [18, 132], [30, 111, 52, 108], [150, 108], [150, 132])
            context.oceaniaWaves(ink, [50, 112, 14], [88, 111, 18], [70, 117, 14])
            context.oceaniaBush(100...150, base: 109, size: 7, ink.oceaniaForest)
        }

        static let fort: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [84, 132], [108, 116, 126, 108], [140, 102, 220, 100], [220, 132])
            context.oceania(ink.pale, [132, 112], [137, 78], [220, 78], [220, 112])
            context.oceania(ink.stone, [132, 112], [137, 78], [148, 78], [144, 112])
            for (left, top, width) in [
                (152.0, 84.0, 12.0), (170.0, 90.0, 14.0), (192.0, 84.0, 11.0), (158.0, 98.0, 13.0),
                (184.0, 102.0, 15.0),
                (206.0, 95.0, 12.0), (150.0, 106.0, 9.0),
            ] {
                context.oceaniaPill(ink.stone, left, top, (width, 3.6))
            }
            context.fill(.box(133, 74, 87, 5), with: .color(ink.haze))
            context.fill(.box(133, 78, 87, 1.4), with: .color(ink.slope))
            for left in [170.0, 192.0, 214.0] {
                context.fill(.box(left, 68, 13, 7), with: .color(ink.pale))
            }
            garita(context, ink, center: 146)
        }

        private static func garita(_ context: GraphicsContext, _ ink: NativeCountryInk, center: Double) {
            context.oceania(
                ink.stone, [center - 12, 74], [center + 12, 74], [center + 8, 82], [center + 3, 92], [center - 3, 92],
                [center - 8, 82])
            context.fill(.box(center - 13, 72, 26, 3.4), with: .color(ink.pale))
            context.fill(.box(center - 10, 44, 20, 28), with: .color(ink.pale))
            context.fill(.box(center + 2.4, 44, 7.6, 28), with: .color(ink.stone))
            context.fill(.box(center - 12, 41, 24, 3.6), with: .color(ink.haze))
            context.dome(center, base: 41.4, width: 21, height: 13, ink.roof)
            context.oceania(
                ink.roof.mix(with: ink.deep, by: 0.3), [center, 28.4], [center + 9, 31, center + 10.4, 41.4],
                [center + 3, 41.4], [center + 4, 33, center, 28.4])
            context.fill(.box(center - 1, 23, 2, 6), with: .color(ink.pale))
            context.disc(CGPoint(x: center, y: 22), 2.6, ink.pale)
            context.arches(CGRect(x: center - 8, y: 50, width: 9, height: 13), count: 1, ink.deep)
            context.fill(.box(center + 5, 52, 2.4, 9), with: .color(ink.ridge))
        }

        static let road: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaForest, [140, 132], [160, 116, 186, 115], [220, 112], [220, 132])
            context.palm(204, base: 124, height: 78, lean: 5, ink)
            context.oceaniaBush(164...224, base: 129, size: 8, ink.leaf)
            context.oceania(ink.oceaniaStraw, [14, 132], [30, 127, 54, 127], [170, 127], [184, 132])
            context.ground(ink)
        }

        static func carabao(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let step = 2.6 * sin(travel * 26)
            let local = context.oceaniaPlaced(CGPoint(x: 78 + 34 * travel, y: 128.4), scale: 1.05)
            local.fill(.box(-44, -14, 25, 3), with: .color(ink.oceaniaThatch))
            local.oceaniaLine(ink.oceaniaHusk, 1.6, [-22, -12.6], [6, -12])
            for left in stride(from: -44.0, through: -21, by: 5.6) {
                local.fill(.box(left, -21, 1.6, 8), with: .color(ink.oceaniaHusk))
            }
            local.fill(.box(-44, -21.6, 25, 1.6), with: .color(ink.accent))
            for (left, top) in [(-41.0, -20.0), (-35.0, -20.6), (-29.0, -20.0)] {
                local.oceaniaOval(ink.leaf, left, top, (7.4, 6.4))
            }
            local.disc(CGPoint(x: -32, y: -7.4), 7.4, ink.oceaniaHusk)
            local.disc(CGPoint(x: -32, y: -7.4), 5.4, ink.oceaniaStraw)
            for spoke in 0..<4 {
                let turn = Double(spoke) * .pi / 4 + travel * 5, reach = 5.8
                local.oceaniaLine(
                    ink.oceaniaHusk, 1.1, [-32 - cos(turn) * reach, -7.4 - sin(turn) * reach],
                    [-32 + cos(turn) * reach, -7.4 + sin(turn) * reach])
            }
            for (hip, swing) in [(-11.0, -step), (7.0, step), (-7.6, step), (10.4, -step)] {
                local.oceaniaLine(ink.ridge, 2.8, [hip, -9], [hip + swing, -1.4])
            }
            local.oceaniaLine(ink.ridge, 1.2, [-15, -16], [-18, -12, -17, -7])
            local.oceania(
                ink.ridge, [-15.6, -8], [-17.6, -18, -9, -19], [0, -20.4, 9, -20], [16, -19, 16, -12],
                [14, -6.6, 6, -7],
                [-6, -4.6, -15.6, -8])
            local.oceania(
                ink.ridge, [11, -20], [18, -21, 21, -17], [24.6, -10.6], [22.6, -7.6], [18.6, -8.4], [12, -12])
            local.oceania(ink.slope, [22.6, -13.4], [24.6, -10.6], [22.6, -7.6], [19.8, -8.4])
            local.oceania(ink.pale, [17.6, -19], [12, -27, 3, -25], [11, -23.4, 14.4, -18])
            local.disc(CGPoint(x: 18.6, y: -15.4), 0.9, ink.pale)
        }
    }

    enum NativeNorthernMarianasScene {
        static let shore: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [66, 132], [76, 100], [84, 97], [118, 96], [128, 100], [136, 132])
            context.oceania(ink.mid, [18, 132], [30, 113, 52, 110], [220, 110], [220, 132])
            context.oceaniaWaves(ink, [52, 114, 16], [84, 116, 18], [60, 121, 14])
            context.oceaniaLine(ink.deep, 3.6, [196, 122], [196, 100], [190, 78])
            context.oceaniaLine(ink.deep, 2.4, [196, 104], [206, 88], [214, 74])
            context.oceaniaLine(ink.deep, 2, [194, 92], [180, 78], [172, 70])
            for (left, top, width) in [
                (152.0, 60.0, 40.0), (176.0, 52.0, 44.0), (196.0, 60.0, 38.0),
            ] {
                context.oceaniaOval(ink.leaf, left, top + 6, (width, 15))
            }
            context.oceaniaOval(ink.leaf, 170, 62, (44, 18))
            for (left, top, width) in [
                (150.0, 54.0, 34.0), (168.0, 44.0, 38.0), (194.0, 48.0, 34.0), (182.0, 56.0, 34.0),
            ] {
                context.oceaniaOval(ink.roof, left, top, (width, 15))
            }
            for (center, level) in [
                (160.0, 58.0), (174.0, 50.0), (188.0, 48.0), (202.0, 53.0), (212.0, 56.0), (194.0, 61.0),
            ] {
                context.oceaniaOval(ink.accent, center, level, (8, 3.4))
            }
        }

        static let stones: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [84, 132], [104, 118, 132, 116], [220, 113], [220, 132])
            latte(context, ink, center: 206, base: 119, height: 46)
            latte(context, ink, center: 178, base: 121, height: 58)
            latte(context, ink, center: 140, base: 125, height: 90)
        }

        private static func latte(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double, height: Double
        ) {
            let top = base - height, neck = top + height * 0.27, half = height * 0.115
            context.oceania(
                ink.pale, [center - half * 1.35, base], [center - half * 0.86, neck], [center + half * 0.86, neck],
                [center + half * 1.35, base])
            context.oceania(
                ink.slope, [center + half * 0.4, base], [center + half * 0.22, neck], [center + half * 0.86, neck],
                [center + half * 1.35, base])
            let cup = height * 0.235
            context.oceania(
                ink.pale, [center - cup, top + 1], [center - cup * 0.94, neck, center - half * 0.7, neck + 2],
                [center + half * 0.7, neck + 2], [center + cup * 0.94, neck, center + cup, top + 1],
                [center, top - 2.6, center - cup, top + 1])
            context.oceania(
                ink.stone, [center + cup * 0.26, top - 0.6],
                [center + cup * 0.4, neck * 0.5 + top * 0.5, center + cup * 0.1, neck + 2],
                [center + half * 0.7, neck + 2], [center + cup * 0.94, neck, center + cup, top + 1],
                [center + cup * 0.7, top - 0.4, center + cup * 0.26, top - 0.6])
            for (across, down, width) in [(-0.7, 0.44, 0.7), (-0.2, 0.62, 0.6), (-0.9, 0.8, 0.8)] {
                context.oceaniaOval(
                    ink.stone, center + half * across, top + height * down, (half * width, height * 0.024))
            }
            context.oceaniaOval(ink.stone, center - cup * 0.6, top + height * 0.08, (cup * 0.44, height * 0.026))
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [152, 128], [156, 121], [168, 120], [176, 124], [178, 129])
            context.oceania(ink.stone, [152, 128], [156, 121], [168, 120], [164, 129])
            context.oceaniaBush(96...124, base: 131, size: 6, ink.oceaniaForest)
            context.oceaniaBush(186...224, base: 131, size: 7, ink.oceaniaForest)
            for center in [190.0, 199.0, 211.0] { context.disc(CGPoint(x: center, y: 122.6), 1.6, ink.roof) }
            context.ground(ink)
        }

        static func plane(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 64 + 28 * travel, y: 90 - 72 * travel + 10 * travel * travel)
            let local = context.oceaniaPlaced(place, turn: -0.36 + 0.2 * travel, scale: 1.05)
            local.oceania(ink.stone, [2, -1], [-6, -8], [-10, -8], [-6, -1])
            local.oceania(ink.accent, [-19, -3], [-22, -11], [-17, -11], [-11, -3.4])
            local.oceania(
                ink.accent, [-20, -3], [-8, -5], [-4, -8.4], [4, -8.4], [8, -4.4], [15, -3.4], [17, -0.6], [15, 2.6],
                [-4, 3], [-20, -0.6])
            local.oceania(ink.deep, [-5, -4.6], [-3, -7.4], [0, -7.4], [0, -4.4])
            local.oceania(ink.deep, [1.2, -4.4], [1.2, -7.4], [3.6, -7.4], [6.4, -4.4])
            local.oceania(ink.pale, [-19, -1.8], [15.6, -1.4], [16.6, -0.2], [-19, -0.6])
            local.oceania(ink.ridge, [6, 1], [-6, 9], [-11, 9], [-4, 1])
            local.oceania(ink.ridge, [-15, -2], [-21, 2], [-24, 2], [-20, -2])
            for wheel in [-2.0, 10.0] {
                local.oceaniaLine(ink.ridge, 0.9, [wheel, 2.4], [wheel, 5])
                local.disc(CGPoint(x: wheel, y: 5.6), 1.4, ink.deep)
            }
            local.fill(.box(17, -7, 1.1, 13), with: .color(ink.slope))
        }
    }
#endif
