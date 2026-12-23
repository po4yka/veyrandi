#if os(iOS)
    import SwiftUI

    enum NativeSolomonIslandsScene {
        static let island: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [62, 132], [92, 104, 116, 84], [130, 66, 138, 50], [146, 44, 160, 45], [172, 48, 178, 60],
                [194, 86, 220, 94], [220, 132])
            context.oceania(
                ink.mid, [160, 45], [172, 48, 178, 60], [194, 86, 220, 94], [220, 132], [148, 132], [160, 104],
                [152, 84], [162, 64])
            context.oceania(ink.slope, [178, 78], [186, 92], [184, 110], [174, 110], [180, 94])
            context.cloud(128, 38, width: 50, ink)
            context.oceaniaBush(78...222, base: 110, size: 11, ink.oceaniaForest)
            context.oceania(ink.mid, [6, 132], [16, 111, 38, 108], [220, 108], [220, 132])
        }

        static let houses: NativeCountryDrawing = { context, ink in
            for left in stride(from: 150.0, through: 170, by: 6) {
                context.fill(.box(left, 101, 1.4, 22), with: .color(ink.oceaniaHusk))
            }
            context.fill(.box(142, 99.6, 34, 2.4), with: .color(ink.oceaniaThatch))
            house(context, ink, CGRect(x: 108, y: 82, width: 34, height: 18))
            house(context, ink, CGRect(x: 174, y: 78, width: 40, height: 22))
        }

        private static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let left = frame.minX, right = frame.maxX, base = frame.maxY, lift = frame.width * 0.62
            for index in 0..<5 {
                let post = left + 1 + Double(index) * (frame.width - 3.6) / 4
                context.fill(.box(post, base, 1.6, 126 - base), with: .color(ink.oceaniaHusk))
            }
            context.oceaniaLine(ink.oceaniaHusk, 1, [left + 1, base + 12], [left + frame.width / 4, base + 2])
            context.oceaniaLine(ink.oceaniaHusk, 1, [right - 2, base + 12], [right - frame.width / 4, base + 2])
            context.fill(Path(frame), with: .color(ink.oceaniaStraw))
            for index in 0..<Int(frame.width / 4) {
                let start = left + Double(index) * 4
                context.oceaniaLine(ink.oceaniaThatch, 0.8, [start, base], [start + 4, frame.minY])
            }
            context.fill(.box(left + 5, frame.minY + 6, 6, 6), with: .color(ink.deep))
            context.fill(.box(right - 12, frame.minY + 5, 7, frame.height - 5), with: .color(ink.deep))
            context.fill(.box(left - 3, base, frame.width + 6, 2.4), with: .color(ink.oceaniaThatch))
            context.oceania(
                ink.oceaniaThatch, [left - 6, frame.minY + 3], [left + 4, frame.minY - lift + 1],
                [frame.midX, frame.minY - lift + 4, right - 4, frame.minY - lift + 1], [right + 6, frame.minY + 3])
            context.oceania(
                ink.oceaniaHusk, [right - 11, frame.minY - lift + 1.6], [right - 4, frame.minY - lift + 1],
                [right + 6, frame.minY + 3], [right - 8, frame.minY + 3])
            for row in 1..<4 {
                let part = Double(row) / 4, level = frame.minY + 3 - part * lift
                context.oceaniaLine(
                    ink.oceaniaHusk, 0.8, [left - 6 + part * 10, level], [right - 9 - part * 2, level])
            }
            for step in 0..<3 {
                context.fill(.box(right - 12, base + 5 + Double(step) * 5, 7, 1), with: .color(ink.oceaniaThatch))
            }
            for side in [right - 12.6, right - 5.4] {
                context.fill(.box(side, base, 1, 20), with: .color(ink.oceaniaThatch))
            }
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [100, 132], [104, 121], [220, 121], [220, 132])
            context.oceaniaWaves(ink, [108, 122, 18], [148, 125, 20], [190, 122.6, 16], [50, 125, 16])
            context.oceania(ink.oceaniaHusk, [140, 121], [158, 125, 178, 120.4], [170, 129, 146, 127])
            context.ground(ink)
        }

        static func dolphins(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (start, delay) in [(60.0, 0.0), (29.0, 0.13)] {
                let time = (travel - delay) * 2.5 * .pi
                let place = CGPoint(x: start + 26 * travel, y: 118 - 24 * abs(sin(time)))
                let rise = cos(time) * (sin(time) < 0 ? -1 : 1)
                var sea = context
                sea.clip(to: .box(0, 0, 220, 109.4))
                dolphin(sea.oceaniaPlaced(place, turn: -0.85 * rise, scale: 1.15), ink)
            }
        }

        private static func dolphin(_ local: GraphicsContext, _ ink: NativeCountryInk) {
            local.oceania(ink.ridge, [-10, 1], [-13, -2.6, -17, -3], [-14.6, 1], [-16.4, 5], [-12.6, 4.4, -10, 2])
            local.oceania(ink.ridge, [-3, -4], [-4, -8, -7, -9.4], [0, -9, 3, -4])
            local.oceania(
                ink.ridge, [-12, 1.4], [-6, -6, 3, -5.2], [7, -4.6, 9, -1.4], [12, -1, 13.6, 0.8], [11, 2, 8.4, 2],
                [3, 5, -4, 3.6], [-8, 3, -12, 1.4])
            local.oceania(ink.pale, [-6, 3], [2, 2.6, 8.4, 2], [3, 5, -4, 3.6])
            local.oceania(ink.ridge, [3, 2.6], [1, 6, -1.4, 7.4], [5, 6.6, 6.4, 2.4])
        }
    }

    enum NativeVanuatuScene {
        static let volcano: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [140, 132], [176, 88, 194, 78], [204, 72, 220, 74], [220, 132])
            context.oceania(
                ink.mid, [52, 132], [88, 108, 106, 86], [120, 68, 128, 46], [132, 42], [166, 42], [170, 46],
                [180, 72, 196, 90], [208, 104, 220, 108], [220, 132])
            context.oceania(
                ink.ridge, [150, 44], [166, 42], [170, 46], [180, 72, 196, 90], [208, 104, 220, 108], [220, 132],
                [136, 132], [150, 104], [142, 80], [154, 62])
            for (top, bottom, foot) in [(126.0, 98.0, 100.0), (132.0, 114.0, 112.0), (138.0, 124.0, 92.0)] {
                context.oceania(
                    ink.slope, [top, 52], [top + 2.4, 52], [top - 2, 76, bottom + 5, foot], [bottom, foot + 2],
                    [top - 7, 76, top, 52])
            }
            context.oceaniaOval(ink.deep, 130, 37.6, (38, 9.4))
            context.oceaniaOval(ink.roof, 135, 40, (28, 6))
            context.oceaniaOval(ink.accent, 139, 41.4, (20, 3.6))
            context.oceania(ink.mid, [130, 42.2], [139, 47, 150, 46.8], [152, 54], [128, 54])
            context.oceania(ink.ridge, [150, 46.8], [161, 46.6, 168, 42.2], [172, 54], [148, 54])
        }

        static let plain: NativeCountryDrawing = { context, ink in
            context.oceaniaBush(66...116, base: 112, size: 6, ink.oceaniaForest)
            context.oceania(ink.slope, [22, 132], [44, 114, 84, 112], [150, 108, 220, 112], [220, 132])
            for (left, top, width) in [(62.0, 118.0, 34.0), (104.0, 115.0, 40.0), (84.0, 124.0, 44.0)] {
                context.oceaniaLine(
                    ink.stone, 1.3, [left, top], [left + width * 0.25, top - 2.6, left + width / 2, top],
                    [left + width * 0.75, top + 2.6, left + width, top])
            }
            context.oceania(ink.mid, [120, 132], [150, 120, 184, 120], [206, 120, 220, 122], [220, 132])
        }

        static let banyan: NativeCountryDrawing = { context, ink in
            for (top, foot, width) in [
                (178.0, 174.0, 1.4), (183.0, 182.0, 1.8), (189.0, 188.0, 3.2), (194.0, 193.0, 4.4), (199.0, 200.0, 3.4),
                (205.0, 207.0, 1.8), (211.0, 213.0, 1.4), (217.0, 218.0, 1.6),
            ] {
                context.oceaniaLine(ink.deep, width, [foot, 130], [top, 112, top, 92])
            }
            context.oceaniaLine(ink.deep, 2, [194, 108], [186, 98, 174, 94])
            context.oceaniaLine(ink.deep, 2, [198, 108], [206, 98, 216, 95])
            for (left, top, width) in [(160.0, 82.0, 30.0), (184.0, 84.0, 40.0), (200.0, 78.0, 32.0)] {
                context.oceaniaOval(ink.oceaniaForest, left, top, (width, 19))
            }
            for (left, top, width) in [(164.0, 74.0, 28.0), (178.0, 66.0, 34.0), (198.0, 70.0, 30.0)] {
                context.oceaniaOval(ink.leaf, left, top, (width, 20))
            }
            context.oceaniaPandanus(142, base: 130, height: 26, ink)
            context.oceaniaBush(150...172, base: 131, size: 5, ink.oceaniaForest)
            context.ground(ink)
        }

        static func plume(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            for (index, reach) in [-15.0, 9.0, -7.0, 16.0, 2.0, -11.0].enumerated() {
                let age = (travel * 2 + Double(index) * 0.17).truncatingRemainder(dividingBy: 1)
                let place = CGPoint(x: 149 + reach * age, y: 40 - 62 * age * (1.12 - age))
                context.disc(place, 1.5, index % 2 == 0 ? ink.accent : ink.roof)
            }
            for index in (0..<6).reversed() {
                let age = travel * Double(index) / 5
                let place = CGPoint(x: 149 + 10 * age + 26 * age * age, y: 37 - 19 * age)
                context.disc(place, 4.6 + 6.6 * age, index % 2 == 0 ? ink.haze : ink.stone)
            }
        }
    }

    enum NativeNewCaledoniaScene {
        static let pines: NativeCountryDrawing = { context, ink in
            context.oceania(
                ink.slope, [56, 132], [84, 100, 104, 92], [130, 76, 150, 82], [184, 58, 220, 66], [220, 132])
            context.oceania(ink.stone, [150, 82], [184, 58, 220, 66], [220, 96], [184, 88, 150, 82])
            for (center, base, height) in [
                (92.0, 118.0, 62.0), (107.0, 116.0, 80.0), (199.0, 116.0, 96.0), (213.0, 118.0, 80.0),
            ] {
                pine(context, ink, center: center, base: base, height: height)
            }
        }

        private static func pine(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double, height: Double
        ) {
            context.oceaniaLine(ink.deep, 1.8, [center, base], [center + 1, base - height * 0.9])
            let tiers = Int(height / 5.4)
            for tier in 0..<tiers {
                let part = Double(tier) / Double(tiers), half = 5.4 * (1 - part * part * 0.72)
                let level = base - height * 0.1 - part * height * 0.86, middle = center + part
                context.oceania(
                    ink.leaf, [middle - half, level + 0.6], [middle - half * 0.5, level - 5, middle, level - 6.4],
                    [middle + half * 0.5, level - 5, middle + half, level + 0.6],
                    [middle, level + 2.4, middle - half, level + 0.6])
                context.oceania(
                    ink.oceaniaForest, [middle + half * 0.1, level - 5.6],
                    [middle + half * 0.5, level - 5, middle + half, level + 0.6],
                    [middle + half * 0.4, level + 1.8, middle + half * 0.1, level + 1.4])
            }
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [34, 132], [66, 119, 110, 117], [160, 112, 220, 116], [220, 132])
            context.oceania(ink.oceaniaForest, [112, 126], [120, 113, 132, 113], [180, 113], [194, 113, 202, 126])
            context.fill(.box(130, 92, 54, 25), with: .color(ink.oceaniaStraw))
            context.fill(.box(166, 92, 18, 25), with: .color(ink.oceaniaThatch))
            for index in 0..<13 {
                context.fill(.box(131 + Double(index) * 4.2, 92, 0.9, 25), with: .color(ink.oceaniaHusk))
            }
            context.fill(.box(148, 96, 18, 21), with: .color(ink.pale))
            context.fill(.box(152.4, 98, 9.2, 19), with: .color(ink.deep))
            for left in [148.0, 161.6] {
                for step in 0..<3 {
                    context.fill(.box(left + 0.8, 99 + Double(step) * 6, 2.8, 3), with: .color(ink.roof))
                }
            }
            context.oceania(ink.oceaniaThatch, [118, 98], [138, 72, 155, 25], [159, 25], [176, 72, 196, 98])
            context.oceania(
                ink.oceaniaHusk, [157, 25], [159, 25], [176, 72, 196, 98], [172, 98], [164, 68, 157, 25])
            for (level, half) in [(48.0, 9.6), (64.0, 16.4), (80.0, 25.0)] {
                context.oceaniaLine(ink.oceaniaHusk, 0.9, [157 - half, level], [157, level + 5, 157 + half, level])
            }
            context.oceania(
                ink.oceaniaStraw, [116, 99.6], [119, 95], [157, 103, 195, 95], [198, 99.6], [157, 108, 116, 99.6])
            context.fill(.box(156.2, 6, 1.6, 22), with: .color(ink.ridge))
            context.oceania(ink.ridge, [157, 12], [161, 16], [157, 20], [153, 16])
            context.oceaniaOval(ink.ridge, 154, 21, (6, 4.4))
        }

        static let lawn: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaStraw, [146, 132], [152, 117], [162, 117], [170, 132])
            context.oceaniaBush(180...222, base: 131, size: 8, ink.oceaniaForest)
            context.oceaniaBush(40...62, base: 131, size: 6, ink.oceaniaForest)
            context.ground(ink)
        }

        static func kagu(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let step = sin(travel * 34), local = context.oceaniaPlaced(CGPoint(x: 60 + 32 * travel, y: 128), scale: 1.2)
            for (hip, swing) in [(-1.0, step), (2.4, -step)] {
                local.oceaniaLine(
                    ink.accent, 1.3, [hip, -9], [hip + 1 + swing, -4.6], [hip + swing * 3.4, 0],
                    [hip + 2.4 + swing * 3.4, 0])
            }
            local.oceania(ink.slope, [-15, -9], [-8, -17, 0, -17], [2, -9], [-6, -7, -15, -9])
            local.oceania(
                ink.haze, [-9, -10], [-4, -19, 5, -18], [6, -21], [12, -21], [12, -14, 8, -9], [2, -5.6, -9, -10])
            local.oceania(ink.stone, [-13, -9.6], [-6, -17, 3, -15.4], [2, -9, -13, -9.6])
            for (rise, reach) in [(-35.0, -3.0), (-31.0, -8.0), (-26.0, -9.0)] {
                local.oceania(ink.stone, [10, -25], [4, rise + 1, reach, rise], [2, rise + 4, 6, -20])
            }
            local.disc(CGPoint(x: 9, y: -22), 4, ink.haze)
            local.oceania(ink.accent, [12, -24], [19, -20.4], [12, -20])
            local.disc(CGPoint(x: 10, y: -22.8), 0.9, ink.deep)
        }
    }
#endif
