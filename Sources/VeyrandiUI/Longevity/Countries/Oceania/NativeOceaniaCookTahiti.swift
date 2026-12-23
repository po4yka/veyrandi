#if os(iOS)
    import SwiftUI

    enum NativeCookIslandsScene {
        static let needle: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [54, 132], [78, 106], [90, 88], [102, 92], [112, 68], [121, 62], [125, 32], [129, 20],
                [136, 18], [142, 26], [143, 44], [150, 64], [160, 70], [172, 46], [180, 56], [194, 36], [204, 50],
                [220, 62], [220, 132])
            context.oceania(
                ink.mid, [136, 18], [142, 26], [143, 44], [150, 64], [160, 70], [156, 92], [166, 132], [128, 132],
                [138, 100], [128, 78], [138, 56], [133, 36])
            context.oceania(ink.mid, [172, 46], [180, 56], [190, 132], [168, 132], [172, 88], [166, 70])
            context.oceania(
                ink.mid, [194, 36], [204, 50], [220, 62], [220, 132], [200, 132], [206, 90], [196, 64])
            context.oceania(ink.mid, [102, 92], [108, 78], [106, 100], [114, 132], [98, 132])
            context.oceaniaBush(74...224, base: 112, size: 13, ink.oceaniaForest)
            context.oceaniaBush(150...224, base: 98, size: 11, ink.oceaniaForest)
        }

        static let church: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [22, 132], [30, 114, 48, 111], [150, 111], [150, 132])
            context.oceaniaWaves(ink, [50, 116, 16], [84, 114, 18], [66, 124, 14], [100, 122, 12])
            context.oceania(ink.leaf, [104, 132], [118, 120, 134, 118], [220, 116], [220, 132])
            context.fill(.box(148, 94, 66, 27), with: .color(ink.stone))
            for index in 0..<5 {
                let left = 151 + Double(index) * 12.6
                context.arches(CGRect(x: left + 1.6, y: 99, width: 10, height: 13), count: 1, ink.ridge)
            }
            for index in 0..<6 {
                let left = 147.6 + Double(index) * 12.6
                context.oceania(ink.pale, [left, 121], [left + 0.8, 97], [left + 3, 95], [left + 3.6, 121])
            }
            context.oceania(ink.roof, [143, 95], [150, 78], [212, 78], [219, 95])
            context.fill(.box(149, 77, 64, 1.8), with: .color(ink.pale))
            context.wall(CGRect(x: 131, y: 68, width: 18, height: 53), ink)
            for step in 0..<3 {
                context.fill(.box(130 + Double(step) * 7.4, 63, 4.6, 6), with: .color(step == 2 ? ink.stone : ink.pale))
            }
            context.fill(.box(129.6, 67.4, 20.8, 2.2), with: .color(ink.haze))
            context.fill(.box(130, 88, 20, 1.6), with: .color(ink.haze))
            context.arches(CGRect(x: 133, y: 73, width: 12, height: 12), count: 1, ink.ridge)
            context.arches(CGRect(x: 132, y: 100, width: 14, height: 21), count: 1, ink.deep)
        }

        static let shore: NativeCountryDrawing = { context, ink in
            context.fill(.box(154, 120, 66, 6), with: .color(ink.haze))
            context.fill(.box(153, 118.6, 67, 1.8), with: .color(ink.pale))
            context.oceania(ink.oceaniaStraw, [92, 132], [108, 125, 126, 126], [150, 126], [158, 132])
            context.palm(210, base: 130, height: 58, lean: 4, ink)
            context.oceaniaBush(160...222, base: 131, size: 5, ink.oceaniaForest)
            for center in [166.0, 178.0, 191.0] { context.disc(CGPoint(x: center, y: 126.6), 1.6, ink.roof) }
            context.ground(ink)
        }

        static func vaka(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 42 + 34 * travel
            for (tack, color) in [(left + 13, ink.roof), (left + 31, ink.pale)] {
                context.oceaniaLine(ink.deep, 1.2, [tack, 114], [tack + 1, 90])
                context.oceania(
                    color, [tack, 111], [tack - 9, 92, tack - 4, 74], [tack + 3, 91, tack + 14, 82],
                    [tack + 12, 100, tack, 111])
                context.oceaniaLine(ink.oceaniaHusk, 1.1, [tack, 111], [tack - 9, 92, tack - 4, 74])
                context.oceaniaLine(ink.oceaniaHusk, 1.1, [tack, 111], [tack + 12, 100, tack + 14, 82])
            }
            context.oceania(
                ink.oceaniaThatch, [left + 17, 115], [left + 18, 109], [left + 27, 109], [left + 28, 115])
            context.oceania(
                ink.deep, [left + 4, 114], [left + 25, 119, left + 45, 114], [left + 24, 127, left + 4, 114])
            context.oceania(
                ink.accent, [left - 1, 113], [left + 4, 118], [left + 40, 118], [left + 47, 112], [left + 42, 125],
                [left + 5, 125])
            context.fill(.box(left + 4, 119.4, 38, 1.2), with: .color(ink.pale))
        }
    }

    enum NativeFrenchPolynesiaScene {
        static let mountain: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [62, 96], [84, 84], [98, 78], [110, 58], [117, 50], [121, 30], [128, 20], [139, 14],
                [150, 17], [157, 14], [166, 24], [169, 44], [178, 58], [190, 62], [202, 50], [210, 58], [220, 74],
                [220, 96])
            context.oceania(
                ink.mid, [150, 17], [157, 14], [166, 24], [169, 44], [178, 58], [190, 62], [184, 96], [132, 96],
                [142, 74], [136, 58], [148, 40])
            context.oceania(ink.mid, [202, 50], [210, 58], [220, 74], [220, 96], [200, 96], [206, 76])
            context.oceania(
                ink.ridge, [157, 14], [166, 24], [169, 44], [178, 58], [176, 74], [162, 56], [160, 34])
            context.oceania(ink.stone, [128, 20], [139, 14], [136, 32], [127, 48], [122, 44], [121, 30])
            context.oceaniaBush(80...222, base: 92, size: 12, ink.oceaniaForest)
            context.oceaniaBush(66...222, base: 96, size: 7, ink.leaf)
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [18, 132], [32, 100, 62, 95], [220, 95], [220, 132])
            context.oceania(
                ink.mid.mix(with: ink.ridge, by: 0.5), [96, 95], [110, 99], [118, 106], [124, 116], [134, 122],
                [148, 124], [160, 121], [168, 111], [178, 102], [192, 101], [204, 106], [220, 99], [220, 95])
            for (left, top, width) in [
                (92.0, 101.0, 34.0), (124.0, 106.0, 46.0), (108.0, 111.0, 30.0), (150.0, 115.0, 26.0),
            ] {
                context.fill(.box(left, top, width, 1.5), with: .color(ink.mid))
            }
            context.oceaniaWaves(ink, [56, 104, 16], [82, 112, 14], [58, 121, 18], [108, 124, 16])
        }

        static let motu: NativeCountryDrawing = { context, ink in
            context.oceania(ink.pale, [138, 132], [156, 119, 184, 118], [220, 115], [220, 132])
            context.oceania(ink.oceaniaStraw, [146, 132], [162, 122, 188, 121], [220, 118], [220, 132])
            context.palm(184, base: 124, height: 40, lean: -15, ink)
            context.palm(196, base: 124, height: 60, lean: -10, ink)
            context.palm(211, base: 124, height: 48, lean: 2, ink)
            context.oceaniaBush(178...222, base: 130, size: 7, ink.leaf)
            context.ground(ink)
        }

        static func canoe(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 40 + 58 * travel
            context.oceaniaLine(ink.deep, 1.3, [left + 13, 118], [left + 14, 80])
            context.oceania(
                ink.pale, [left + 14, 114], [left + 15, 80], [left + 25, 68, left + 27, 78],
                [left + 35, 96, left + 28, 112])
            context.oceania(
                ink.stone, [left + 21, 113], [left + 22, 73.6], [left + 26, 71, left + 27, 78],
                [left + 35, 96, left + 28, 112])
            context.oceaniaLine(ink.oceaniaHusk, 1.2, [left + 14, 115], [left + 38, 100, left + 26, 73])
            for beam in [9.0, 27.0] {
                context.oceaniaLine(ink.oceaniaHusk, 1.2, [left + beam, 118], [left + beam + 2, 125])
            }
            context.oceania(
                ink.accent, [left - 1, 116], [left + 20, 119, left + 43, 115], [left + 38, 123], [left + 5, 123])
            context.oceania(
                ink.deep, [left + 3, 124.6], [left + 20, 126, left + 38, 124], [left + 35, 126.8], [left + 6, 126.8])
        }
    }

    enum NativeNiueScene {
        static let horizon: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 141, y: 97), radius: 11, ink)
            context.oceania(ink.slope, [30, 132], [44, 108, 70, 105], [190, 105], [190, 132])
            context.oceania(ink.mid, [20, 132], [30, 114, 50, 111], [220, 111], [220, 132])
            context.oceaniaWaves(ink, [128, 108, 14], [138, 114, 16], [52, 118, 12], [84, 121, 16])
        }

        static let arch: NativeCountryDrawing = { context, ink in
            context.oceaniaBush(105...224, base: 52, size: 9, ink.leaf)
            context.oceania(
                ink.stone, [98, 122], [102, 108], [97, 94], [100, 78], [96, 68], [104, 53], [126, 51], [160, 50],
                [220, 48], [220, 132], [164, 132], [168, 112], [162, 96], [152, 82], [140, 78], [128, 82], [121, 94],
                [122, 108], [126, 122])
            context.oceania(
                ink.slope, [112, 122], [114, 100], [110, 86], [122, 70], [140, 64], [158, 70], [170, 84], [178, 104],
                [176, 132], [164, 132], [168, 112], [162, 96], [152, 82], [140, 78], [128, 82], [121, 94], [122, 108],
                [126, 122])
            context.oceania(
                ink.ridge, [128, 82], [140, 78], [152, 82], [162, 96], [159, 99], [154, 91], [151, 95], [147, 86],
                [143, 91], [139, 85], [135, 92], [131, 87], [126, 96], [121, 94])
            context.oceania(ink.ridge, [186, 132], [184, 106], [190, 88, 202, 84], [214, 88, 214, 104], [218, 132])
            context.oceania(ink.deep, [192, 132], [191, 110], [195, 95, 203, 93], [210, 97, 210, 110], [212, 132])
            for (left, top, width) in [
                (101.0, 72.0, 12.0), (164.0, 60.0, 22.0), (172.0, 72.0, 16.0), (198.0, 62.0, 18.0), (103.0, 100.0, 7.0),
            ] {
                context.oceaniaLine(ink.slope, 1.3, [left, top], [left + width * 0.5, top + 2.4, left + width, top])
            }
            context.oceaniaPandanus(176, base: 46, height: 28, ink)
            context.palm(204, base: 44, height: 32, lean: 4, ink)
        }

        static let reef: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.ridge, [92, 132], [100, 121], [130, 119], [158, 122], [190, 120], [220, 121], [220, 132])
            for (left, top, width) in [(110.0, 122.6, 18.0), (142.0, 124.4, 22.0), (180.0, 123.4, 24.0)] {
                context.oceaniaOval(ink.slope, left, top, (width, 3.6))
            }
            context.oceaniaOval(ink.pale, 94, 118.4, (16, 4))
            context.ground(ink)
        }

        static func whale(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let rise = sin(min(travel * 1.25, 1) * .pi / 2)
            var sea = context
            sea.clip(to: .box(0, 0, 220, 117))
            let local = sea.oceaniaPlaced(CGPoint(x: 56 + 10 * travel, y: 141 - 38 * rise), turn: -1.02)
            local.oceania(
                ink.ridge, [-30, 2], [-14, -10, 6, -10], [22, -10, 30, -3], [26, 6, 14, 9], [0, 12, -30, 2])
            local.oceania(ink.ridge, [-9, -7], [-12, -12, -17, -12], [-15, -8, -17, -4])
            local.oceania(ink.pale, [30, -2.6], [26, 6, 14, 9], [0, 12, -12, 7], [8, 4, 30, -2.6])
            for (start, end) in [(24.0, 3.0), (20.0, 5.4), (14.0, 7.6)] {
                local.oceaniaLine(ink.slope, 0.8, [start, end], [6, end + 2.4, -6, end + 0.6])
            }
            local.oceania(ink.mid, [8, 3], [8, 15, -3, 22], [-4, 12, 0, 3])
            local.disc(CGPoint(x: 15, y: -0.6), 1, ink.deep)
            let splash = 4 + 8 * rise
            for (offset, lift) in [(-1.6, 0.3), (-1.1, 0.9), (0.9, 1.1), (1.5, 0.5), (2.0, 0.2)] {
                context.disc(
                    CGPoint(x: 58 + offset * 10, y: 115 - lift * splash), 1 + lift * 0.7, ink.haze)
            }
            context.oceaniaOval(ink.pale, 40 + 4 * travel, 113.6, (40, 5.4))
        }
    }
#endif
