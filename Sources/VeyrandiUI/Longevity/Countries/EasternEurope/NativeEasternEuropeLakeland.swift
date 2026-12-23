#if os(iOS)
    import SwiftUI

    enum NativeLithuaniaScene {
        static let shore: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.cloud(166, 14, width: 40, ink)
            brush.land(ink.slope, [(40, 131), (64, 104), (110, 92), (170, 90), (220, 84)])
            for index in 0..<10 {
                let center = 60 + Double(index) * 17.4
                if index.isMultiple(of: 3) {
                    context.conifer(center, base: 110, height: 30, ink)
                } else {
                    context.tree(center, base: 110, height: 24 + Double(index % 2) * 6, ink)
                }
            }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            let tile = ink.roof.mix(with: ink.deep, by: 0.42)
            for (left, top, width) in [(134.0, 66.0, 26.0), (180.0, 62.0, 28.0)] {
                brush.block(ink.roof, left, top, width, 46)
                brush.shape(
                    tile,
                    [
                        (left - 2, top + 1), (left + 3, top - 13), (left + width - 3, top - 13),
                        (left + width + 2, top + 1),
                    ])
                context.arches(CGRect(x: left + 1, y: top + 5, width: width - 2, height: 9), count: 4, ink.deep)
            }
            brush.block(ink.roof, 156, 40, 28, 72)
            brush.shape(tile, [(153, 41), (162, 17), (178, 17), (187, 41)])
            for top in [46.0, 62.0] {
                context.arches(CGRect(x: 158, y: top, width: 24, height: 10), count: 3, ink.deep)
            }
            brush.box(ink.pale, 156, 58, 28, 1.6)
            brush.box(ink.stone, 104, 90, 108, 22)
            brush.box(ink.roof, 104, 86, 108, 6)
            brush.merlons(ink.roof, 118, 86, 78, count: 9)
            brush.box(brush.shade(ink.stone), 104, 104, 108, 8)
            for (left, top) in [(98.0, 66.0), (196.0, 70.0)] {
                brush.block(ink.stone, left, top + 18, 18, 28)
                brush.block(ink.roof, left, top, 18, 20)
                brush.cone(tile, left + 9, top + 1, 23, 24)
                for part in [4.0, 11.0] { brush.box(ink.deep, left + part, top + 6, 2.4, 6) }
            }
            brush.block(ink.roof, 126, 78, 18, 20)
            brush.block(ink.stone, 126, 96, 18, 16)
            brush.shape(tile, [(124, 79), (129, 68), (141, 68), (146, 79)])
            context.arches(CGRect(x: 127, y: 98, width: 16, height: 14), count: 1, ink.deep)
        }

        static let lake: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            context.water(top: 110, from: 18, ink)
            brush.blob(
                ink.leaf,
                [(78, 116), (90, 110), (110, 109), (150, 109), (210, 109), (224, 110), (224, 118), (150, 118)])
            for index in 0..<7 {
                brush.box(ink.deep, 40 + Double(index) * 14, 113, 1.8, 10 - Double(index) * 0.4)
            }
            brush.shape(ink.ridge, [(34, 113.6), (36, 110.6), (134, 109), (138, 112)])
            brush.box(ink.pale, 38, 107.4, 90, 0.9)
            for index in 0..<9 { brush.box(ink.pale, 40 + Double(index) * 10.6, 107.4, 0.9, 4) }
            for index in 0..<8 {
                let left = 186 + Double(index) * 4.4
                brush.line(ink.leaf, 1.1, [(left, 130), (left + 1, 120 - Double(index % 3) * 2)])
            }
            context.ground(ink)
        }

        static func balloon(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            NativeCountryTraffic.balloon(&context, ink, CGPoint(x: 62 + 26 * travel, y: 70 - 40 * travel))
        }
    }

    enum NativeBelarusScene {
        static let park: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.slope, [(34, 131), (62, 108), (120, 98), (220, 94)])
            for (center, height) in [
                (66.0, 28.0), (78.0, 36.0), (116.0, 34.0), (174.0, 38.0), (184.0, 30.0), (216.0, 46.0),
            ] {
                context.tree(center, base: 114, height: height, ink)
            }
        }

        static let castle: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.block(ink.roof, 96, 84, 108, 34)
            brush.shape(brush.shade(ink.roof), [(96, 85), (100, 78), (204, 78), (204, 85)])
            context.arches(CGRect(x: 104, y: 89, width: 32, height: 9), count: 5, ink.pale)
            context.arches(CGRect(x: 162, y: 89, width: 32, height: 9), count: 5, ink.pale)
            brush.box(ink.pale, 96, 101, 108, 1.6)
            tower(brush, center: 94, top: 56, width: 22)
            tower(brush, center: 204, top: 54, width: 24)
            tower(brush, center: 149, top: 44, width: 28)
            brush.block(ink.roof, 139, 100, 20, 18)
            context.gable(CGRect(x: 139, y: 100, width: 20, height: 18), height: 6, ink.pale)
            context.arches(CGRect(x: 139, y: 103, width: 20, height: 15), count: 1, ink.deep)
        }

        private static func tower(_ brush: NativeEasternEuropeBrush, center: Double, top: Double, width: Double) {
            let ink = brush.ink, left = center - width / 2, middle = top + (118 - top) * 0.36
            brush.block(ink.roof, left, middle, width, 118 - middle)
            brush.block(ink.roof, left + 3, top, width - 6, middle - top + 1)
            brush.cone(brush.shade(ink.roof), center, top + 1, width, width * 1.16)
            brush.box(ink.pale, left + 1.6, middle - 1, width - 3.2, 1.8)
            brush.box(ink.pale, left + 2, top + 0.6, width - 4, 1.6)
            for index in 0..<3 {
                let step = (width - 7) / 3
                brush.box(ink.pale, left + 4 + Double(index) * step, top + 5, step * 0.62, middle - top - 9)
            }
            for row in 0..<2 {
                for index in 0..<3 {
                    let step = (width - 3) / 3, place = left + 2.4 + Double(index) * step
                    brush.box(ink.pale, place, middle + 5 + Double(row) * 15, step * 0.66, 9)
                    if index == 1 { brush.box(ink.deep, place + 1.3, middle + 7 + Double(row) * 15, step * 0.3, 6) }
                }
            }
        }

        static let pond: NativeCountryDrawing = { context, ink in
            let brush = NativeEasternEuropeBrush(context, ink)
            brush.land(ink.leaf, [(30, 131), (56, 118), (100, 115), (220, 114)])
            context.water(top: 121, from: 18, ink)
            for (center, lean) in [(58.0, 2.0), (70.0, -1.6)] {
                brush.line(ink.pale, 2.2, [(center, 121), (center + lean, 92)])
                for (drop, side) in [(96.0, 0.6), (103.0, -0.4), (110.0, 0.4)] {
                    brush.box(ink.deep, center + lean * 0.5 + side - 0.6, drop, 1.4, 1)
                }
                brush.blob(
                    ink.leaf,
                    [
                        (center + lean, 80), (center + lean + 8, 90), (center + lean + 9, 106),
                        (center + lean + 3, 102),
                        (center + lean - 4, 107), (center + lean - 9, 104), (center + lean - 7, 90),
                    ])
            }
            context.ground(ink)
        }

        static func stork(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            let beat = sin(travel * 18.5)
            let brush = NativeEasternEuropeBrush(context, ink).moved(24 + 52 * travel, 74 - 47 * travel)
            brush.line(ink.accent, 1.2, [(-8, 1), (-22, 4)])
            brush.line(ink.accent, 1.2, [(-8, 0), (-21, 2)])
            brush.blob(ink.stone, [(-2, 0), (4, 0), (0, -14 * beat), (-9, -20 * beat), (-12, -16 * beat)])
            brush.blob(ink.pale, [(-11, 0), (-6, -3), (4, -3), (9, 0), (4, 3), (-6, 3)])
            brush.thread(ink.pale, 2.2, [(6, 0), (12, -2), (18, -1.4)])
            brush.oval(ink.pale, 16, -3.4, 5, 4)
            brush.shape(ink.accent, [(20.4, -2.6), (29, -0.4), (20.4, 0.2)])
            brush.blob(ink.pale, [(-4, -1), (6, -1), (6, -12 - 6 * beat), (1, -20 - 7 * beat), (-4, -12 - 6 * beat)])
            brush.shape(
                ink.deep,
                [(-5, -1), (-3.4, -10 - 5 * beat), (1.6, -20 - 8 * beat), (-6, -19 - 7 * beat), (-11, -9 - 4 * beat)])
        }
    }
#endif
