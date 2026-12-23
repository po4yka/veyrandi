#if os(iOS)
    import SwiftUI

    enum NativeFijiScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [66, 118], [96, 84], [108, 72], [116, 76], [128, 58], [140, 66], [186, 56], [200, 44],
                [212, 52], [222, 48],
                [222, 118])
            context.oceania(
                ink.slope, [108, 72], [116, 76], [128, 58], [140, 66], [186, 56], [200, 44], [204, 66], [222, 72],
                [222, 118], [120, 118])
            context.oceania(ink.oceaniaMeadow, [48, 122], [80, 100, 116, 98], [170, 90, 222, 92], [222, 122])
            context.oceaniaPalm(CGPoint(x: 112, y: 112), height: 48, lean: -6, ink)
            context.oceaniaPalm(CGPoint(x: 214, y: 112), height: 76, lean: -3, ink)
            context.oceaniaThicket(70...224, base: 113, height: 13, ink)
        }

        static let bure: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [34, 132], [72, 115, 112, 113], [222, 112], [222, 132])
            for (inset, top) in [(0.0, 109.0), (7.0, 99.0)] {
                let left = 118 + inset, wide = 96 - inset * 2
                context.fill(.box(left, top, wide, 10), with: .color(ink.mid))
                context.oceaniaStones(
                    CGRect(x: left - 1, y: top, width: wide + 2, height: 10), course: 5,
                    [ink.stone, ink.pale, ink.slope, ink.haze])
                context.oceania(
                    ink.oceaniaMeadow, [left - 1, top + 0.6], [left + 1, top - 1.4], [left + wide - 1, top - 1.4],
                    [left + wide + 1, top + 0.6])
            }
            context.fill(.box(135, 78, 62, 20), with: .color(ink.oceaniaStraw))
            context.fill(.box(183, 78, 14, 20), with: .color(ink.oceaniaReed))
            for index in 0..<8 {
                for row in 0..<3 {
                    let left = 136 + Double(index) * 6, top = 80 + Double(row) * 6
                    context.oceania(
                        ink.oceaniaThatch, [left, top + 3], [left + 3, top], [left + 6, top + 3], [left + 3, top + 6])
                    context.oceania(
                        ink.oceaniaSand, [left + 1.8, top + 3], [left + 3, top + 1.8], [left + 4.2, top + 3],
                        [left + 3, top + 4.2])
                }
            }
            for left in [134.0, 151.0, 170.0, 182.0, 195.0] {
                context.fill(.box(left, 78, 2.6, 20), with: .color(ink.oceaniaHusk))
            }
            context.fill(.box(155, 82, 13, 16), with: .color(ink.deep))
            context.fill(.box(153.6, 80, 15.8, 2.4), with: .color(ink.oceaniaHusk))
            stair(context, ink)
            roof(context, ink)
        }

        private static func stair(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.oceania(ink.oceaniaThatch, [155, 97], [168, 97], [174, 119], [149, 119])
            context.oceania(ink.oceaniaReed, [165, 97], [168, 97], [174, 119], [169, 119])
            for step in 0..<6 {
                let top = 99.6 + Double(step) * 3.4, half = 6.6 + Double(step) * 0.94
                context.oceaniaLine(ink.oceaniaHusk, 1.1, [161.5 - half, top], [161.5 + half, top])
            }
        }

        private static func roof(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let shell = Path.oceania([
                [124, 83], [136, 58, 145, 38], [151, 25, 155, 14], [177, 14], [181, 25, 187, 38], [196, 58, 208, 83],
                [166, 88, 124, 83],
            ])
            let dusk = Path.oceania([
                [173, 14], [177, 14], [181, 25, 187, 38], [196, 58, 208, 83], [198, 85, 188, 86], [184, 50, 173, 14],
            ])
            let rows = Array(stride(from: 21.0, through: 80, by: 7))
            context.fill(shell, with: .color(ink.oceaniaThatch))
            context.fill(dusk, with: .color(ink.oceaniaReed))
            context.oceaniaThatched(shell, rows, across: 120...212, bend: 2.4, ink.oceaniaReed)
            context.oceaniaThatched(dusk, rows, across: 120...212, bend: 2.4, ink.oceaniaHusk)
            context.oceania(ink.oceaniaHusk, [124, 83], [166, 88, 208, 83], [207, 85.4], [166, 90.6, 125, 85.4])
            context.oceaniaPill(ink.oceaniaStraw, 151, 10.6, (30, 5))
            context.oceaniaPill(ink.oceaniaHusk, 139, 8.8, (54, 3.4))
            for (end, way) in [(140.0, -1.0), (192.0, 1.0)] {
                for bead in 0..<3 {
                    context.disc(CGPoint(x: end - way * Double(bead) * 3.4, y: 10.4), 1.6, ink.pale)
                }
                context.oceaniaLine(ink.pale, 0.9, [end - way * 1.6, 11], [end - way * 2.4, 22, end - way * 0.6, 30])
                for drop in [17.0, 23.0, 29.0] {
                    context.disc(CGPoint(x: end - way * 1.6, y: drop), 1.2, ink.pale)
                }
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            for (left, tall) in [(108.0, 15.0), (196.0, 14.0), (212.0, 18.0)] {
                context.oceaniaBlades(CGPoint(x: left, y: 121), height: tall, spread: 9, count: 9, ink.oceaniaForest)
            }
            context.oceania(ink.oceaniaSand, [60, 128], [88, 119.4, 120, 119], [222, 119], [222, 132], [60, 132])
            for (left, wide, tall) in [(134.0, 8.0, 4.4), (186.0, 9.0, 5.0), (204.0, 6.0, 3.4)] {
                context.oceaniaRock(CGPoint(x: left, y: 122), CGSize(width: wide, height: tall), ink)
            }
            context.oceania(
                ink.mid, [0, 132], [22, 119, 72, 119.6], [128, 120, 160, 125], [190, 128, 222, 126], [222, 132])
            context.oceania(
                ink.pale, [84, 118.8], [130, 119.4, 160, 124.4], [190, 127.4, 222, 125.4], [222, 126.6],
                [190, 129, 160, 125.8], [128, 120.8, 84, 120])
            context.oceaniaWaves(ink.pale, [18, 125, 14], [116, 125, 16], [148, 128, 15])
            context.ground(ink)
        }

        static func drua(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 42 + 30 * travel.oceaniaRise
            context.oceaniaWake(ink.pale, (left - 42)...(left - 18), 124.4, travel)
            let boat = context.oceaniaPlaced(
                CGPoint(x: left, y: 121.4 + 0.7 * sin(travel * 12)), turn: 0.035 * sin(travel * 10), scale: 1.02)
            let fill = 2.2 * sin(travel * 8)
            boat.oceania(ink.oceaniaReed, [-24, -8], [-20, -5], [26, -5], [30, -8], [27, 0], [-21, 0])
            boat.oceaniaLine(ink.oceaniaHusk, 1.6, [2, -8], [-1, -40])
            boat.oceaniaLine(ink.ridge, 0.7, [-1, -40], [-29, -6])
            boat.oceaniaSail(
                [ink.accent.mix(with: ink.pale, by: 0.42), ink.oceaniaThatch, ink.oceaniaHusk], [29, -9], [-12, -57],
                [-13 + fill, -32], [-31, -24])
            boat.oceaniaLine(ink.ridge, 0.7, [-1, -40], [31, -7])
            boat.oceania(ink.oceaniaStraw, [-17, -10], [20, -10], [20, -7], [-17, -7])
            for post in stride(from: -15.0, through: 18, by: 5.5) {
                boat.fill(.box(post, -7.4, 1, 4), with: .color(ink.oceaniaHusk))
            }
            boat.oceania(ink.oceaniaThatch, [-10, -10], [-10, -15], [3, -15], [3, -10])
            boat.fill(.box(-6.6, -14, 4, 4), with: .color(ink.deep))
            boat.oceania(ink.oceaniaHusk, [-12, -14.6], [-8, -19], [1, -19], [5, -14.6])
            boat.oceania(
                ink.oceaniaHusk, [-34, -7], [-27, -4.4], [28, -4.4], [35, -8.4], [31, 2, 25, 3.6], [-26, 3.6],
                [-32, 1, -34, -7])
            boat.oceania(
                ink.oceaniaThatch, [-33.6, -6], [-27, -3.2], [28, -3.2], [34.4, -7.2], [32, -2.4], [27, -0.8],
                [-27, -0.8], [-32, -3])
            for bead in 0..<5 {
                boat.disc(CGPoint(x: 21 + Double(bead) * 2.4, y: -1.9 - Double(bead) * 0.42), 0.9, ink.pale)
                boat.disc(CGPoint(x: -21 - Double(bead) * 2.4, y: -1.9 - Double(bead) * 0.3), 0.9, ink.pale)
            }
            boat.oceaniaLine(ink.oceaniaHusk, 1.4, [-21, -12], [-36, 4.4])
            context.oceaniaWaves(ink.pale, [left - 20, 126, 18], [left + 8, 126.4, 24])
        }
    }
#endif
