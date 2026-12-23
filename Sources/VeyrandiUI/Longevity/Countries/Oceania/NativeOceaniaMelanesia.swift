#if os(iOS)
    import SwiftUI

    enum NativePapuaNewGuineaScene {
        static let forest: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [70, 132], [96, 92, 116, 84], [128, 62, 152, 66], [184, 40, 220, 52], [220, 132])
            context.oceania(ink.slope, [54, 132], [84, 104, 112, 100], [160, 78, 220, 84], [220, 132])
            context.oceaniaBush(62...118, base: 122, size: 15, ink.oceaniaForest)
            context.oceaniaBush(176...226, base: 116, size: 22, ink.oceaniaForest)
            context.palm(98, base: 122, height: 31, lean: -4, ink)
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaHusk, [141, 8], [168, 54, 216, 72], [220, 120], [172, 120])
            for (start, end) in [(24.0, 82.0), (40.0, 94.0), (58.0, 107.0)] {
                context.oceaniaLine(
                    ink.oceaniaThatch, 0.9, [143 + (start - 8) * 0.31, start], [176, (start + end) / 2 + 2, 219, end])
            }
            context.oceania(ink.oceaniaThatch, [141, 6], [110, 120], [178, 120])
            context.oceania(ink.pale, [141.6, 24], [118, 120], [170, 120])
            facade(context, ink)
            context.oceaniaLine(ink.deep, 1.6, [141, 12], [139, 4])
            context.fill(.box(110, 118, 110, 4), with: .color(ink.ridge))
        }

        private static func facade(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            func edges(_ level: Double) -> (Double, Double) {
                (141.6 - (level - 24) * 0.246, 141.6 + (level - 24) * 0.296)
            }
            for (top, height, color) in [
                (46.0, 3.0, ink.roof), (64.0, 3.0, ink.ridge), (83.0, 4.0, ink.roof), (87.0, 33.0, ink.oceaniaStraw),
            ] {
                let high = edges(top), low = edges(top + height)
                context.oceania(color, [high.0, top], [high.1, top], [low.1, top + height], [low.0, top + height])
            }
            for (level, count, size) in [(39.0, 1, 4.0), (56.5, 2, 5.4), (75.0, 3, 6.4)] {
                let span = edges(level), step = (span.1 - span.0) / Double(count)
                for index in 0..<count {
                    let center = span.0 + step * (Double(index) + 0.5)
                    for (scale, color) in [(1.0, ink.ridge), (0.66, ink.accent), (0.34, ink.pale)] {
                        context.oceania(
                            color, [center, level - size * scale], [center + size * 0.62 * scale, level],
                            [center, level + size * scale], [center - size * 0.62 * scale, level])
                    }
                }
            }
            for index in 0..<6 {
                let span = edges(94), left = span.0 + 1 + Double(index) * 6
                context.oceaniaLine(ink.oceaniaHusk, 1, [left, 98], [left + 3, 92], [left + 6, 98])
            }
            for left in stride(from: 122.0, through: 166, by: 5.4) {
                context.fill(.box(left, 101, 0.9, 18), with: .color(ink.oceaniaHusk))
            }
            context.oceania(ink.deep, [138, 120], [138, 108], [144, 100, 150, 108], [150, 120])
        }

        static let river: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [26, 132], [34, 122, 50, 121], [220, 121], [220, 132])
            context.oceaniaWaves(ink, [56, 124.4, 18], [104, 126, 14], [184, 124.6, 16])
            context.oceania(ink.oceaniaHusk, [120, 121], [146, 126, 172, 121], [178, 119.6], [170, 128, 126, 128])
            for center in [206.0, 214.0, 92.0] {
                for blade in [-4.0, -1.0, 2.0, 5.0] {
                    context.oceaniaLine(
                        ink.leaf, 1.4, [center, 130], [center + blade * 0.3, 114, center + blade * 1.6, 110])
                }
            }
            context.ground(ink)
        }

        static func bird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 72 + 30 * travel, y: 82 - 44 * travel)
            let local = context.oceaniaPlaced(place, turn: -0.42), lift = 9 + 5 * sin(travel * 30 + 0.6)
            for (drop, reach) in [(7.0, 29.0), (3.0, 33.0), (-1.0, 32.0), (-4.0, 27.0)] {
                local.oceania(
                    drop > 2 ? ink.roof : ink.accent, [-3, -1.6], [-reach * 0.5, drop * 0.2 - 3, -reach, drop],
                    [-reach * 0.5, drop * 0.6 + 2.4, -3, 2])
            }
            let brown = ink.roof.mix(with: ink.deep, by: 0.45)
            local.oceania(brown, [1, -1], [-4, -lift * 1.1, -11, -lift - 2], [-9, -lift * 0.4, -5, 1])
            local.oceaniaOval(brown, -7, -3, (15, 6.4))
            local.oceania(ink.oceaniaHusk, [4, -1], [2, -lift, -5, -lift - 5], [-5, -lift * 0.5, -2, 1])
            local.disc(CGPoint(x: 8, y: -1.4), 3, ink.accent.mix(with: ink.pale, by: 0.35))
            local.oceania(ink.leaf, [6.2, 0], [10.4, 0.4], [8, 2.6], [5.6, 2.2])
            local.oceania(ink.slope, [10.4, -2.4], [15, -0.4], [10.4, -0.2])
            local.disc(CGPoint(x: 9, y: -2), 0.7, ink.deep)
        }
    }

    enum NativeFijiScene {
        static let hills: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.stone, [66, 132], [86, 100, 102, 90], [110, 76], [118, 80], [130, 62], [140, 56], [150, 66],
                [172, 60, 188, 50], [200, 44], [220, 58], [220, 132])
            context.oceania(ink.slope, [88, 132], [120, 90, 150, 92], [190, 70, 220, 78], [220, 132])
            context.oceania(ink.mid, [22, 132], [30, 112, 50, 109], [150, 109], [150, 132])
            context.oceaniaWaves(ink, [50, 114, 16], [92, 112, 18], [70, 122, 14], [108, 119, 12])
            context.oceaniaBush(116...220, base: 114, size: 14, ink.oceaniaForest)
        }

        static let bure: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [104, 132], [122, 120, 140, 117], [220, 112], [220, 132])
            context.oceania(ink.mid, [128, 130], [137, 107], [205, 107], [214, 130])
            for row in 0..<3 {
                for column in 0..<(7 + row) {
                    let left = 138 - Double(row) * 3.2 + Double(column) * 9.6
                    context.oceaniaOval(
                        (row + column) % 3 == 0 ? ink.pale : ink.stone, left, 108.4 + Double(row) * 7, (8.6, 6))
                }
            }
            context.wall(CGRect(x: 147, y: 90, width: 48, height: 18), ink)
            for index in 0..<12 {
                context.fill(.box(148 + Double(index) * 4, 90, 0.9, 18), with: .color(ink.slope))
            }
            context.fill(.box(164, 92, 13, 16), with: .color(ink.oceaniaHusk))
            context.fill(.box(166, 94, 9, 14), with: .color(ink.deep))
            context.oceania(ink.oceaniaThatch, [138, 95], [148, 62, 159, 22], [183, 22], [194, 62, 204, 95])
            context.oceania(
                ink.oceaniaHusk, [174, 22], [183, 22], [194, 62, 204, 95], [184, 95], [180, 60, 174, 22])
            for (top, half) in [(42.0, 17.0), (60.0, 21.6), (78.0, 26.6)] {
                context.oceaniaLine(ink.oceaniaHusk, 0.9, [171 - half, top], [171, top + 3, 171 + half, top])
            }
            context.oceania(ink.oceaniaStraw, [136, 97], [138, 91], [204, 91], [206, 97])
            context.fill(Capsule().path(in: CGRect(x: 155, y: 17, width: 32, height: 7)), with: .color(ink.oceaniaHusk))
            context.fill(.box(144, 18, 54, 2.4), with: .color(ink.ridge))
            for center in [144.0, 149.0, 193.0, 198.0] {
                context.disc(CGPoint(x: center, y: 19.2), 2.1, ink.pale)
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.oceaniaStraw, [163, 131], [166, 107], [175, 107], [180, 131])
            for index in 0..<4 {
                context.fill(.box(164, 111 + Double(index) * 5, 14, 1), with: .color(ink.oceaniaHusk))
            }
            context.palm(208, base: 130, height: 52, lean: 5, ink)
            context.oceaniaBush(118...138, base: 131, size: 6, ink.oceaniaForest)
            context.oceaniaBush(196...220, base: 131, size: 7, ink.oceaniaForest)
            context.ground(ink)
        }

        static func drua(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 40 + 36 * travel
            context.oceaniaLine(ink.deep, 1.3, [left + 24, 114], [left + 27, 86])
            context.oceania(
                ink.pale, [left + 43, 112], [left + 32, 86, left + 17, 68], [left + 16, 86, left + 6, 101],
                [left + 26, 104, left + 43, 112])
            context.oceania(
                ink.oceaniaThatch, [left + 43, 112], [left + 32, 86, left + 17, 68], [left + 16.6, 74],
                [left + 30, 90, left + 43, 112])
            context.oceaniaLine(ink.deep, 1.1, [left + 43, 112], [left + 26, 103, left + 5, 101])
            context.fill(.box(left + 10, 113.4, 28, 2.2), with: .color(ink.oceaniaHusk))
            context.oceania(
                ink.oceaniaThatch, [left + 13, 113.6], [left + 14, 107], [left + 23, 107], [left + 24, 113.6])
            context.oceania(
                ink.deep, [left + 5, 115], [left + 26, 121, left + 47, 115], [left + 26, 128, left + 5, 115])
            context.oceania(
                ink.accent, [left, 116], [left + 24, 123, left + 48, 116], [left + 24, 134, left, 116])
        }
    }
#endif
