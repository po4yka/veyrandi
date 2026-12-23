#if os(iOS)
    import SwiftUI

    extension NativeNetherlandsScene {
        static func body(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let thatch = ink.westernEuropeBrown, dark = ink.westernEuropeTar, board = ink.westernEuropeForest
            context.westernEuropeShapes([
                (board, [(146, 118), (147.4, 84), (172.6, 84), (174, 118)]),
                (board.mix(with: ink.deep, by: 0.4), [(166, 84), (172.6, 84), (174, 118), (167, 118)]),
                (thatch.mix(with: ink.pale, by: 0.12), [(148, 86), (152, 48), (156, 48), (154.6, 86)]),
                (thatch, [(154.6, 86), (156, 48), (164, 48), (165.4, 86)]),
                (dark, [(165.4, 86), (164, 48), (168, 48), (172, 86)]),
            ])
            for top in [96.0, 104.0, 112.0] { context.westernEuropeBars(ink.leaf, [[147, top, 19.4, 0.8]]) }
            for (top, half) in [(56.0, 8.4), (66.0, 9.6)] {
                context.westernEuropeBars(ink.pale, [[158 - 0.4, top, 4.8, 6]])
                context.westernEuropeBars(ink.deep, [[158.4, top + 0.8, 1.3, 4.4], [160.4, top + 0.8, 1.3, 4.4]])
                context.westernEuropeBars(dark, [[160 - half, top + 8, 3, 0.8], [160 + half - 5, top + 8, 2, 0.8]])
            }
            context.westernEuropeArches(ink.pale, [[155.4, 100.4, 9.2, 18]])
            context.westernEuropeArches(ink.roof, [[156.6, 101.6, 6.8, 17]])
            context.westernEuropeBars(ink.pale, [[159.6, 102, 0.9, 16]])
        }

        static func gallery(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (foot, reach) in [(148.0, 137.0), (152.0, 144.6), (168.0, 175.4), (172.0, 183.0)] {
                context.westernEuropeLine(ink.leaf, 1.2, [(foot, 95), (reach, 85)])
            }
            context.westernEuropeBars(ink.westernEuropeSand, [[134, 83, 52, 1.8]])
            context.westernEuropeBars(ink.pale, [[134, 77.4, 52, 0.9]])
            for index in 0..<11 { context.westernEuropeBars(ink.pale, [[134 + Double(index) * 5.1, 77.4, 1, 6]]) }
        }

        static func cap(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            for (start, end) in [(176.0, 181.0), (171.0, 176.0)] {
                context.westernEuropeLine(ink.leaf, 1.1, [(start - 6, 40), (end, 77)])
            }
            context.westernEuropeCurve(
                ink.westernEuropeBrown,
                [(150, 48), (150.4, 40), (155, 33.4), (163, 32.4), (170, 37), (172.6, 45), (172, 48.4), (160, 49)])
            context.westernEuropeCurve(
                ink.westernEuropeTar, [(162, 48.6), (164, 40), (163, 32.6), (170, 37), (172.6, 45), (172, 48.4)])
            context.westernEuropeBars(ink.pale, [[149.6, 47.4, 23, 1.6]])
            context.westernEuropeBars(ink.leaf, [[151, 49, 20, 1.2]])
        }

        static let tulips: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (ink.leaf, [(14, 132), (36, 121), (66, 116), (220, 116), (220, 132)]),
                (ink.mid, [(122, 124), (146, 119), (220, 118.4), (220, 124.6), (134, 126)]),
                (ink.slope, [(150, 121), (184, 120), (212, 121), (180, 122)]),
            ])
            let colors = [ink.roof, ink.accent, ink.pale, ink.roof]
            for (row, color) in colors.enumerated() {
                let top = 118.4 + Double(row) * 2.9, start = 60 - Double(row) * 9.6, end = 122 - Double(row) * 1.4
                for index in 0..<Int((end - start) / 4.2) {
                    let left = start + Double(index) * 4.2
                    context.westernEuropeShape(
                        color,
                        [
                            (left, top + 2), (left - 0.3, top), (left + 1.2, top + 0.7), (left + 2.7, top),
                            (left + 2.4, top + 2),
                        ])
                }
            }
            for left in [128.0, 132.0, 170.0, 174.0, 206.0, 210.0] {
                context.westernEuropeLine(ink.westernEuropeForest, 1, [(left, 129), (left + 0.8, 117.6)])
                context.westernEuropeLine(ink.westernEuropeBrown, 1.9, [(left + 0.8, 118), (left + 1, 114.6)])
            }
            context.ground(ink)
        }

        static func sails(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            local.translateBy(x: 160, y: 43)
            local.rotate(by: .degrees(45 - 320 * (travel - 1)))
            for quarter in 0..<4 {
                var arm = local
                arm.rotate(by: .degrees(Double(quarter) * 90))
                arm.westernEuropeBars(ink.westernEuropeSand, [[1, -36, 7, 28]])
                arm.westernEuropeBars(ink.roof, [[1.4, -35.4, 6, 11]])
                for bar in 0..<8 {
                    arm.westernEuropeBars(ink.westernEuropeTar, [[-1.4, -36.4 + Double(bar) * 4, 9.6, 0.8]])
                }
                arm.westernEuropeBars(ink.westernEuropeTar, [[-0.9, -37, 1.9, 37], [7.4, -36.4, 0.9, 28.8]])
            }
            local.disc(.zero, 2.6, ink.westernEuropeTar)
            local.disc(.zero, 1.3, ink.accent)
        }
    }
#endif
