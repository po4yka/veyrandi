#if os(iOS)
    import SwiftUI

    enum NativeKiribatiScene {
        static let palms: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [24, 132], [38, 112, 66, 109], [220, 107], [220, 132])
            for (center, height, lean) in [
                (104.0, 30.0, -5.0), (146.0, 92.0, -3.0), (186.0, 98.0, 5.0), (204.0, 84.0, 6.0),
            ] {
                context.palm(center, base: 118, height: height, lean: lean, ink)
            }
            context.oceaniaBush(82...224, base: 117, size: 9, ink.oceaniaForest)
        }

        static let maneaba: NativeCountryDrawing = { context, ink in
            context.oceania(ink.pale, [36, 132], [64, 119, 100, 118], [220, 117], [220, 132])
            context.fill(.box(108, 100, 112, 21), with: .color(ink.deep))
            for index in 0..<7 {
                let left = 106 + Double(index) * 17
                context.oceania(
                    ink.haze, [left, 122], [left + 1.4, 102], [left + 6.6, 102], [left + 8, 122])
                context.oceania(ink.stone, [left + 5, 122], [left + 4.6, 102], [left + 6.6, 102], [left + 8, 122])
            }
            context.oceania(ink.oceaniaHusk, [98, 111], [126, 58], [146, 50], [146, 111])
            context.oceania(ink.oceaniaStraw, [96, 109], [128, 54], [134, 46], [220, 46], [220, 109])
            context.oceania(ink.oceaniaThatch, [96, 109], [128, 54], [134, 46], [138, 64], [126, 109])
            for row in 1..<7 {
                let level = 46 + Double(row) * 9
                let start = 134 - Double(row) * 1.1
                context.fill(.box(start + 2, level, 220 - start, 1.1), with: .color(ink.oceaniaThatch))
                context.oceaniaLine(
                    ink.oceaniaHusk, 0.8, [133 - Double(row) * 5.2, level], [start + 2, level + 0.6])
            }
            context.fill(
                Capsule().path(in: CGRect(x: 130, y: 42, width: 98, height: 6)), with: .color(ink.oceaniaHusk))
            context.oceaniaLine(ink.oceaniaHusk, 2, [96, 109.6], [126, 110], [220, 110])
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [18, 132], [34, 124, 58, 123], [130, 123, 156, 132])
            context.oceaniaWaves(ink, [46, 126.4, 16], [84, 125.4, 18])
            context.oceania(
                ink.ridge, [150, 121], [176, 128, 204, 120], [200, 130, 156, 130], [150, 121])
            context.oceaniaLine(ink.oceaniaHusk, 1.4, [160, 124], [156, 130])
            context.oceaniaLine(ink.oceaniaHusk, 1.4, [190, 124], [194, 130])
            context.oceaniaPandanus(212, base: 131, height: 30, ink)
            context.ground(ink)
        }

        static func frigatebird(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let place = CGPoint(x: 72 + 14 * travel, y: 92 - 56 * travel)
            let local = context.oceaniaPlaced(place, turn: -0.62 + 0.1 * sin(travel * 9), scale: 0.95)
            for side in [-1.0, 1.0] {
                var wing = local
                wing.scaleBy(x: 1, y: side)
                wing.oceania(
                    side < 0 ? ink.ridge : ink.mid, [6, 1], [5, 9], [9, 15], [2, 25, -9, 31], [-4, 20, -3, 14],
                    [-7, 7, -7, 1])
                wing.oceania(ink.ridge, [-10, 0], [-17, 2, -26, 6.4], [-18, 0.4, -14, -0.6])
            }
            local.oceania(ink.ridge, [-14, 0], [-4, -4, 6, -3], [12, -3, 13, 0], [8, 4, -4, 3], [-10, 2, -14, 0])
            local.disc(CGPoint(x: 9, y: 2.8), 2.4, ink.accent)
            local.disc(CGPoint(x: 12, y: -0.6), 2.7, ink.ridge)
            local.oceaniaLine(ink.slope, 1.3, [14.4, 0], [20, 0.4], [20.6, 2])
        }
    }

    enum NativeMarshallIslandsScene {
        static let islets: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 128, y: 34), radius: 15, ink)
            context.oceania(ink.slope, [28, 132], [44, 107, 74, 104], [220, 104], [220, 132])
            context.oceania(ink.mid, [20, 132], [32, 114, 54, 111], [220, 111], [220, 132])
            for (left, width) in [(92.0, 20.0), (118.0, 12.0)] {
                context.oceaniaOval(ink.pale, left - 2, 102.4, (width + 4, 3.4))
                context.oceaniaBush(left...(left + width), base: 103.6, size: 4, ink.oceaniaForest)
                for index in 0..<Int(width / 9) {
                    context.palm(left + 5 + Double(index) * 9, base: 102, height: 16, lean: -1.4, ink)
                }
            }
            context.oceaniaCanopy(154, base: 118, height: 62, ink)
            context.oceaniaCanopy(204, base: 118, height: 74, ink)
        }

        static let house: NativeCountryDrawing = { context, ink in
            context.oceania(ink.pale, [118, 132], [132, 119, 152, 118], [220, 117], [220, 132])
            for index in 0..<7 {
                context.fill(.box(146 + Double(index) * 11.6, 112, 2.4, 9), with: .color(ink.ridge))
            }
            context.fill(.box(152, 88, 64, 24), with: .color(ink.haze))
            for row in 0..<5 {
                context.fill(.box(152, 91 + Double(row) * 4.4, 64, 0.8), with: .color(ink.stone))
            }
            for (left, width) in [(156.0, 7.0), (168.0, 7.0), (180.0, 9.0), (194.0, 7.0), (206.0, 7.0)] {
                let tall = width > 8 ? 20.0 : 12.0
                context.fill(.box(left - 1.4, 92, width + 2.8, tall), with: .color(ink.pale))
                context.fill(.box(left, 93, width, tall - 1), with: .color(ink.ridge))
            }
            context.oceania(ink.roof, [140, 90], [160, 66], [208, 66], [228, 90])
            context.oceania(ink.roof.mix(with: ink.deep, by: 0.3), [200, 66], [208, 66], [228, 90], [212, 90])
            for index in 0..<8 {
                let top = 163 + Double(index) * 5
                context.oceaniaLine(ink.pale.mix(with: ink.roof, by: 0.65), 0.7, [top, 67], [top * 1.36 - 74, 89])
            }
            context.fill(.box(158, 64.6, 52, 2), with: .color(ink.pale))
            context.fill(.box(140, 89.4, 80, 1.8), with: .color(ink.pale))
            for index in 0..<7 {
                context.fill(.box(144 + Double(index) * 12, 91, 1.8, 21), with: .color(ink.pale))
            }
            context.fill(.box(142, 111, 78, 2.6), with: .color(ink.pale))
            context.fill(.box(143, 103, 77, 1.2), with: .color(ink.pale))
            for index in 0..<25 {
                context.fill(.box(144 + Double(index) * 3.2, 103, 0.8, 8), with: .color(ink.pale))
            }
        }

        static let beach: NativeCountryDrawing = { context, ink in
            context.oceania(ink.oceaniaStraw, [130, 132], [146, 123, 166, 122.6], [220, 121], [220, 132])
            for step in 0..<3 {
                context.fill(
                    .box(177 - Double(step) * 1.4, 114 + Double(step) * 3, 15 + Double(step) * 2.8, 2.2),
                    with: .color(step == 1 ? ink.stone : ink.haze))
            }
            context.oceaniaPandanus(130, base: 129, height: 30, ink)
            context.oceaniaBush(198...224, base: 130, size: 7, ink.oceaniaForest)
            context.oceaniaWaves(ink, [50, 122, 18], [98, 118, 16], [92, 126, 20])
            context.ground(ink)
        }

        static func walap(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 44 + 26 * travel
            context.oceaniaLine(ink.deep, 1.4, [left + 26, 113], [left + 32, 72])
            context.oceania(ink.pale, [left + 49, 111], [left + 23, 44], [left + 2, 92])
            for (start, end) in [(0.22, 0.34), (0.56, 0.68)] {
                func along(_ part: Double, _ tip: (Double, Double)) -> [Double] {
                    [left + 49 + (tip.0 - 49) * part, 111 + (tip.1 - 111) * part]
                }
                let peak = (23.0, 44.0), foot = (2.0, 92.0)
                context.oceania(ink.roof, along(start, peak), along(end, peak), along(end, foot), along(start, foot))
            }
            context.oceaniaLine(ink.oceaniaHusk, 1.5, [left + 50, 113], [left + 23, 43])
            context.oceaniaLine(ink.oceaniaHusk, 1.5, [left + 50, 113], [left + 1, 91.6])
            context.fill(.box(left + 14, 111.6, 24, 2), with: .color(ink.oceaniaHusk))
            context.oceania(
                ink.oceaniaThatch, [left + 14, 112], [left + 16, 105], [left + 25, 105], [left + 27, 112])
            for beam in [16.0, 34.0] {
                context.oceaniaLine(ink.oceaniaHusk, 1.3, [left + beam, 113], [left + beam - 2, 125])
            }
            context.oceania(
                ink.accent, [left - 2, 110], [left + 6, 115.6], [left + 45, 115.6], [left + 55, 109],
                [left + 49, 122], [left + 4, 122])
            context.fill(.box(left + 5, 117.4, 44, 1.2), with: .color(ink.deep))
            context.oceania(
                ink.deep, [left + 5, 124], [left + 24, 126, left + 43, 124], [left + 39, 127], [left + 9, 127])
        }
    }

    enum NativeNauruScene {
        static let coast: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [116, 132], [146, 88, 186, 82], [208, 80, 220, 82], [220, 132])
            context.oceaniaBush(138...224, base: 104, size: 13, ink.oceaniaForest)
            context.oceania(ink.mid, [18, 132], [32, 108, 58, 105], [220, 105], [220, 132])
            context.oceaniaWaves(ink, [56, 109, 16], [112, 108, 18], [150, 113, 16])
            for (center, height, half) in [
                (70.0, 20.0, 5.0), (83.0, 34.0, 7.0), (98.0, 24.0, 6.0), (122.0, 30.0, 7.0), (134.0, 18.0, 5.0),
            ] {
                pinnacle(context, ink, center: center, height: height, half: half)
            }
        }

        private static func pinnacle(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, height: Double, half: Double
        ) {
            let base = 118.0, top = base - height
            context.oceania(
                ink.pale, [center - half, base], [center - half * 0.7, top + height * 0.6],
                [center - half * 0.9, top + height * 0.34], [center - half * 0.3, top + height * 0.16],
                [center - half * 0.1, top], [center + half * 0.4, top + height * 0.12],
                [center + half * 0.8, top + height * 0.4], [center + half * 0.6, top + height * 0.62],
                [center + half, base])
            context.oceania(
                ink.slope, [center + half * 0.1, base], [center, top + height * 0.5],
                [center + half * 0.24, top + height * 0.26], [center - half * 0.1, top],
                [center + half * 0.4, top + height * 0.12], [center + half * 0.8, top + height * 0.4],
                [center + half * 0.6, top + height * 0.62], [center + half, base])
        }

        static let cantilever: NativeCountryDrawing = { context, ink in
            context.oceania(ink.stone, [166, 124], [169, 92], [195, 92], [198, 124])
            context.oceania(ink.slope, [186, 124], [186, 92], [195, 92], [198, 124])
            context.fill(.box(166, 89, 32, 4), with: .color(ink.pale))
            let shade = ink.roof.mix(with: ink.deep, by: 0.3)
            for (start, end) in [(172.0, 180.0), (192.0, 184.0)] {
                context.oceaniaLine(start < 180 ? ink.roof : shade, 2.6, [start, 90], [end, 20])
            }
            for row in 0..<6 {
                let level = 84 - Double(row) * 11, inset = Double(row) * 1.25
                context.oceaniaLine(shade, 1.1, [173 + inset, level], [191 - inset, level - 9])
                context.oceaniaLine(shade, 1.1, [191 - inset, level], [173 + inset, level - 9])
            }
            context.fill(.box(177, 16, 10, 5), with: .color(ink.roof))
            for end in [88.0, 112.0, 140.0] {
                context.oceaniaLine(ink.ridge, 0.9, [180, 20], [end, 60])
            }
            for end in [206.0, 224.0] { context.oceaniaLine(ink.ridge, 0.9, [184, 20], [end, 60]) }
            for index in 0..<17 {
                let left = 84 + Double(index) * 8
                context.oceaniaLine(shade, 1, [left, 69], [left + 4, 61], [left + 8, 69])
            }
            context.fill(.box(82, 59, 138, 2.4), with: .color(ink.roof))
            context.fill(.box(84, 68, 136, 2.8), with: .color(ink.roof))
            context.fill(.box(146, 51, 16, 9), with: .color(ink.pale))
            context.fill(.box(146, 49.6, 16, 1.8), with: .color(ink.ridge))
            context.windows(CGRect(x: 147, y: 52, width: 14, height: 6), columns: 3, rows: 1, ink.ridge)
            context.oceania(ink.ridge, [85, 70], [94, 70], [91, 80], [91, 92], [88, 92], [88, 80])
        }

        static let wall: NativeCountryDrawing = { context, ink in
            context.oceania(ink.ridge, [22, 132], [36, 121], [220, 121], [220, 132])
            context.fill(.box(35, 119.6, 185, 2.2), with: .color(ink.pale))
            for index in 0..<13 {
                context.fill(.box(44 + Double(index) * 14, 124.4, 9, 1), with: .color(ink.mid))
            }
            context.ground(ink)
        }

        static func train(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 34 + 72 * travel
            for wagon in 0..<3 {
                let start = left + Double(wagon) * 16
                context.oceania(ink.pale, [start + 1.4, 109], [start + 7, 103.6, start + 12.6, 109])
                context.oceania(
                    ink.roof, [start, 108.6], [start + 14, 108.6], [start + 11.6, 116.4], [start + 2.4, 116.4])
                context.fill(.box(start + 1.2, 111, 11.6, 1), with: .color(ink.pale))
                context.fill(.box(start + 1, 116, 15, 1.4), with: .color(ink.deep))
                for wheel in [4.0, 10.0] { context.disc(CGPoint(x: start + wheel, y: 118), 1.7, ink.deep) }
            }
            let cab = left + 48
            context.fill(.box(cab, 117, 23, 1.6), with: .color(ink.deep))
            context.fill(.box(cab + 1, 104, 9, 13), with: .color(ink.accent))
            context.fill(.box(cab, 102.4, 11, 1.9), with: .color(ink.deep))
            context.fill(.box(cab + 3, 106, 5, 4.6), with: .color(ink.pale))
            context.fill(.box(cab + 10, 109, 12, 8), with: .color(ink.accent))
            context.fill(.box(cab + 16, 105, 2.2, 4), with: .color(ink.deep))
            context.fill(.box(cab + 11, 112, 11, 1.2), with: .color(ink.pale))
            for wheel in [5.0, 11.5, 18.0] { context.disc(CGPoint(x: cab + wheel, y: 118), 1.9, ink.deep) }
        }
    }
#endif
