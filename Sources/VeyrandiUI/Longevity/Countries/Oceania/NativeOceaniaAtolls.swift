#if os(iOS)
    import SwiftUI

    enum NativeWallisFutunaScene {
        static let grove: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [70, 132], [110, 98, 150, 96], [190, 88, 220, 92], [220, 132])
            context.palm(114, base: 116, height: 50, lean: -7, ink)
            context.palm(212, base: 114, height: 66, lean: 3, ink)
            context.oceaniaBush(92...224, base: 114, size: 13, ink.oceaniaForest)
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            context.oceania(ink.leaf, [70, 132], [92, 116, 122, 114], [220, 112], [220, 132])
            context.fill(.box(152, 62, 30, 52), with: .color(ink.slope))
            context.oceania(ink.slope, [150, 63], [167, 48], [184, 63])
            context.oceaniaLine(ink.pale, 1.6, [151, 62], [167, 48], [183, 62])
            context.fill(.box(166.2, 38, 1.6, 11), with: .color(ink.ridge))
            context.fill(.box(163.4, 41, 7.2, 1.6), with: .color(ink.ridge))
            context.disc(CGPoint(x: 167, y: 72), 8, ink.pale)
            context.disc(CGPoint(x: 167, y: 72), 6.6, ink.haze)
            for angle in 0..<4 {
                let petal = context.oceaniaPlaced(CGPoint(x: 167, y: 72), turn: Double(angle) * .pi / 2)
                petal.oceania(ink.ridge, [0, 0], [2.6, -5.8], [-2.6, -5.8])
            }
            tower(context, ink, left: 128)
            tower(context, ink, left: 182)
            context.fill(.box(150, 86, 34, 2), with: .color(ink.pale))
            context.arches(CGRect(x: 151, y: 91, width: 32, height: 23), count: 3, ink.pale)
            context.arches(CGRect(x: 152.6, y: 93.4, width: 28.8, height: 20.6), count: 3, ink.deep)
            for step in 0..<3 {
                context.fill(
                    .box(150 - Double(step) * 4, 113 + Double(step) * 2, 34 + Double(step) * 8, 2.2),
                    with: .color(step == 1 ? ink.stone : ink.pale))
            }
        }

        private static func tower(_ context: GraphicsContext, _ ink: NativeCountryInk, left: Double) {
            context.fill(.box(left, 34, 24, 81), with: .color(ink.slope))
            context.fill(.box(left + 15, 34, 9, 81), with: .color(ink.mid))
            for row in 0..<10 {
                for (offset, width) in [(0.0, row % 2 == 0 ? 4.0 : 2.6), (24.0, row % 2 == 0 ? -4.0 : -2.6)] {
                    context.fill(
                        .box(left + min(offset, offset + width), 37 + Double(row) * 7.8, abs(width), 3.4),
                        with: .color(ink.pale))
                }
            }
            for level in [32.0, 58.0, 86.0] {
                context.fill(.box(left - 1.4, level, 26.8, 2.4), with: .color(ink.pale))
            }
            for step in 0..<4 {
                context.fill(.box(left - 1 + Double(step) * 7, 28, 4.8, 4.2), with: .color(ink.pale))
            }
            context.arches(CGRect(x: left + 4, y: 39, width: 16, height: 17), count: 2, ink.deep)
            context.arches(CGRect(x: left + 7, y: 64, width: 10, height: 18), count: 1, ink.deep)
            context.arches(CGRect(x: left + 6, y: 94, width: 12, height: 21), count: 1, ink.deep)
        }

        static let quay: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [18, 132], [28, 120, 46, 118.6], [220, 118.6], [220, 132])
            context.fill(.box(112, 117, 108, 4), with: .color(ink.stone))
            context.fill(.box(110, 115.6, 110, 1.8), with: .color(ink.pale))
            context.oceaniaWaves(ink, [52, 122, 16], [92, 125, 18], [146, 123.6, 20], [192, 126, 14])
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 34 + 46 * travel, y: 127))
        }
    }

    enum NativeTokelauScene {
        static let sky: NativeCountryDrawing = { context, ink in
            for (left, top, size) in [
                (112.0, 40.0, 26.0), (128.0, 24.0, 34.0), (150.0, 12.0, 40.0), (176.0, 26.0, 34.0), (196.0, 40.0, 26.0),
            ] {
                context.oceaniaOval(ink.haze, left, top, (size, size))
            }
            for (left, top, size) in [(140.0, 38.0, 24.0), (160.0, 32.0, 28.0), (184.0, 42.0, 22.0)] {
                context.oceaniaOval(ink.stone, left, top, (size, size * 0.9))
            }
            context.fill(
                Capsule().path(in: CGRect(x: 100, y: 52, width: 132, height: 14)), with: .color(ink.stone))
            context.oceania(ink.mid, [14, 132], [30, 84, 76, 78], [220, 74], [220, 132])
            context.oceaniaWaves(ink, [70, 86, 16], [48, 104, 14], [52, 116, 16])
        }

        static let atoll: NativeCountryDrawing = { context, ink in
            context.oceaniaOval(ink.pale, 74, 80, (156, 42))
            context.oceaniaOval(ink.slope, 77, 81.6, (150, 38))
            context.oceaniaOval(ink.stone, 92, 86, (122, 27))
            context.oceaniaOval(ink.haze, 112, 90, (76, 14))
            for (left, top, width) in [(108.0, 81.0, 26.0), (142.0, 79.4, 34.0), (184.0, 81.6, 22.0)] {
                context.oceaniaOval(ink.pale, left - 2, top, (width + 4, 6))
                context.oceaniaBush(left...(left + width), base: top + 3.4, size: 4.6, ink.oceaniaForest)
            }
            context.oceaniaOval(ink.pale, 74, 93, (20, 14))
            context.oceaniaBush(77...91, base: 101, size: 7, ink.oceaniaForest)
            context.palm(82, base: 99, height: 17, lean: -3, ink)
            context.palm(88, base: 100, height: 13, lean: 2, ink)
            for (center, height) in [(150.0, 11.0), (160.0, 13.0), (120.0, 10.0), (194.0, 11.0)] {
                context.palm(center, base: 82, height: height, lean: 1.4, ink)
            }
        }

        static let village: NativeCountryDrawing = { context, ink in
            context.oceaniaOval(ink.pale, 122, 108, (104, 17))
            context.oceaniaOval(ink.oceaniaStraw, 127, 109, (96, 13))
            for (center, height, lean) in [(138.0, 30.0, -5.0), (172.0, 38.0, -3.0), (208.0, 34.0, 4.0)] {
                context.palm(center, base: 115, height: height, lean: lean, ink)
            }
            context.oceaniaBush(130...222, base: 112, size: 7, ink.oceaniaForest)
            for (left, top, width) in [(142.0, 105.0, 14.0), (180.0, 106.0, 13.0), (196.0, 104.0, 15.0)] {
                let house = CGRect(x: left, y: top, width: width, height: 11)
                context.wall(house, ink)
                context.hip(house, height: 5, ink.roof)
                context.windows(
                    CGRect(x: left + 1, y: top + 2.4, width: width - 2, height: 6), columns: 2, rows: 1, ink.deep)
            }
            for index in 0..<3 {
                let left = 159 + Double(index) * 7
                context.oceania(ink.ridge, [left, 117], [left + 2, 111], [left + 8, 111], [left + 6, 117])
                context.oceaniaLine(ink.slope, 0.7, [left + 1, 114], [left + 7, 114])
            }
            context.oceaniaWaves(ink, [100, 124, 16], [150, 126.4, 18], [196, 125.6, 14])
            context.ground(ink)
        }

        static func ship(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let left = 28 + 42 * travel
            context.oceania(
                ink.accent, [left, 116], [left + 14, 116], [left + 15, 118], [left + 44, 118], [left + 53, 114.4],
                [left + 48, 127], [left + 3, 127])
            context.oceania(ink.deep, [left + 2.4, 124.6], [left + 49, 124.6], [left + 48, 127], [left + 3, 127])
            context.fill(.box(left + 2, 108, 14, 8), with: .color(ink.pale))
            context.fill(.box(left + 4, 102, 11, 6), with: .color(ink.pale))
            context.fill(.box(left + 3, 101, 13, 1.6), with: .color(ink.deep))
            context.windows(CGRect(x: left + 5, y: 103, width: 10, height: 4.4), columns: 3, rows: 1, ink.deep)
            context.windows(CGRect(x: left + 3, y: 109.6, width: 12, height: 4.6), columns: 4, rows: 1, ink.deep)
            context.fill(.box(left + 5, 96, 4, 5), with: .color(ink.roof))
            for (start, color) in [(20.0, ink.roof), (28.0, ink.leaf), (36.0, ink.stone)] {
                context.fill(.box(left + start, 112, 7.2, 6), with: .color(color))
            }
            context.oceaniaLine(ink.deep, 1.2, [left + 27.6, 117], [left + 27.6, 100], [left + 40, 105])
        }
    }

    enum NativeTuvaluScene {
        static let palms: NativeCountryDrawing = { context, ink in
            context.oceania(ink.slope, [30, 132], [44, 112, 72, 109], [220, 107], [220, 132])
            for (center, height, lean) in [
                (78.0, 18.0, -4.0), (90.0, 27.0, -5.0), (101.0, 22.0, 3.0), (113.0, 36.0, -6.0), (126.0, 44.0, -5.0),
                (137.0, 34.0, 4.0), (208.0, 58.0, 5.0),
            ] {
                context.palm(center, base: 116, height: height, lean: lean, ink)
            }
            context.oceaniaBush(72...224, base: 115, size: 7, ink.oceaniaForest)
        }

        static let church: NativeCountryDrawing = { context, ink in
            context.oceania(ink.pale, [56, 122], [70, 114.6, 92, 114], [220, 113], [220, 124])
            context.wall(CGRect(x: 176, y: 88, width: 40, height: 28), ink)
            context.oceania(ink.roof, [174, 89], [178, 72], [214, 72], [220, 89])
            context.arches(CGRect(x: 180, y: 94, width: 36, height: 15), count: 4, ink.ridge)
            for left in [178.4, 187.4, 196.4, 205.4, 214.0] {
                context.fill(.box(left, 91, 2, 25), with: .color(ink.haze))
            }
            context.wall(CGRect(x: 144, y: 96, width: 14, height: 20), ink)
            context.oceania(ink.roof, [142, 97], [157, 84], [157, 97])
            context.wall(CGRect(x: 155, y: 58, width: 22, height: 58), ink)
            for left in [153.4, 175.0] {
                context.fill(.box(left, 66, 3.6, 50), with: .color(left < 160 ? ink.haze : ink.stone))
                context.oceania(ink.pale, [left - 0.4, 66], [left + 1.8, 57], [left + 4, 66])
            }
            context.oceania(ink.roof, [154, 58], [166, 8], [178, 58])
            context.oceania(ink.roof.mix(with: ink.deep, by: 0.3), [168, 58], [166, 8], [178, 58])
            for left in [152.6, 175.4] {
                context.oceania(ink.pale, [left, 58], [left + 2, 44], [left + 4, 58])
            }
            context.fill(.box(152.6, 56.6, 26.8, 2.4), with: .color(ink.haze))
            context.fill(.box(155, 82, 22, 1.8), with: .color(ink.haze))
            context.arches(CGRect(x: 158, y: 62, width: 16, height: 17), count: 2, ink.ridge)
            context.disc(CGPoint(x: 166, y: 90), 4, ink.haze)
            context.disc(CGPoint(x: 166, y: 90), 2.8, ink.ridge)
            context.arches(CGRect(x: 159, y: 98, width: 14, height: 18), count: 1, ink.deep)
        }

        static let lagoon: NativeCountryDrawing = { context, ink in
            context.oceania(ink.mid, [18, 132], [30, 119, 52, 118], [220, 117.6], [220, 132])
            context.oceaniaWaves(ink, [54, 121, 16], [96, 124, 20], [150, 121.4, 22], [186, 125.6, 18])
            context.ground(ink)
        }

        static func boat(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.boat(&context, ink, CGPoint(x: 30 + 74 * travel, y: 127))
        }
    }
#endif
