#if os(iOS)
    import SwiftUI

    enum NativeAustriaScene {
        static let church: NativeCountryDrawing = { context, ink in
            body(context, ink)
            dome(context, ink)
            for left in [70.0, 106.0] { column(context, ink, at: left) }
            portico(context, ink)
        }

        static func dome(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(CGRect(x: 74, y: 70, width: 28, height: 20), light: ink.pale, shade: ink.stone)
            context.westernEuropeArches(
                ink.ridge, [[77, 74, 3.2, 11], [83, 74, 3.2, 11], [89.4, 74, 3.2, 11], [95.8, 74, 3.2, 11]])
            context.westernEuropeBars(
                ink.westernEuropeSand, [[81, 72, 1.2, 16], [87.2, 72, 1.2, 16], [93.6, 72, 1.2, 16]])
            context.westernEuropeBars(ink.pale, [[72.6, 68.4, 30.8, 2.2], [72.6, 87.4, 30.8, 1.8]])
            context.westernEuropeDome(
                CGRect(x: 74, y: 46, width: 28, height: 22.6), light: ink.westernEuropeCopper, shade: ink.leaf, ribs: 5)
            for left in [79.6, 86.6, 93.6] {
                context.westernEuropeArches(ink.pale, [[left, 60, 3, 4.4]])
                context.westernEuropeBars(ink.deep, [[left + 0.8, 61.4, 1.4, 3]])
            }
            context.westernEuropeBars(ink.pale, [[84.6, 38.6, 6.8, 8]])
            context.westernEuropeBars(ink.ridge, [[85.8, 40, 1.4, 6], [88.8, 40, 1.4, 6]])
            context.westernEuropeDome(
                CGRect(x: 84, y: 34, width: 8, height: 4.8), light: ink.westernEuropeCopper, shade: ink.leaf)
            context.westernEuropeBars(ink.accent, [[87.5, 28.4, 1, 6], [86.2, 30, 3.6, 0.9]])
        }

        static func column(_ context: GraphicsContext, _ ink: NativeCountryInk, at center: Double) {
            let stone = ink.westernEuropeSand, dark = stone.mix(with: ink.mid, by: 0.5)
            context.westernEuropeBars(stone, [[center - 4, 62, 8, 56]])
            context.westernEuropeBars(dark, [[center + 2, 62, 2, 56]])
            for index in 0..<7 {
                let top = 66 + Double(index) * 7
                context.westernEuropeLine(dark, 1.1, [(center - 4, top + 4), (center + 4, top)])
            }
            context.westernEuropeBars(ink.pale, [[center - 5.4, 59, 10.8, 3], [center - 5.4, 114, 10.8, 5]])
            context.westernEuropeBars(ink.pale, [[center - 2.8, 53, 5.6, 6.4]])
            context.westernEuropeBars(ink.ridge, [[center - 1, 54.4, 2, 5]])
            context.westernEuropeDome(
                CGRect(x: center - 3.4, y: 47.6, width: 6.8, height: 5.6), light: ink.westernEuropeCopper,
                shade: ink.leaf)
            context.disc(CGPoint(x: center, y: 46.8), 1, ink.accent)
        }

        static func body(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.haze, [[56, 92, 64, 27], [66, 87, 44, 6]])
            context.westernEuropeBars(ink.stone, [[104, 92, 16, 27]])
            for left in [50.0, 113.0] {
                context.westernEuropeTower(
                    CGRect(x: left, y: 88, width: 13, height: 31), light: ink.pale, shade: ink.stone)
                context.westernEuropeShape(
                    ink.leaf, [(left - 1.4, 88.4), (left + 2, 81), (left + 11, 81), (left + 14.4, 88.4)])
                context.westernEuropeBars(ink.pale, [[left - 1, 87.6, 15, 1.8], [left + 4, 77.4, 5, 4]])
                context.westernEuropeArches(ink.ridge, [[left + 4.2, 105, 4.6, 14], [left + 4.8, 93, 3.4, 7]])
            }
        }
    }
#endif
