#if os(iOS)
    import SwiftUI

    enum NativeVaticanScene {
        static let axis = 162.0

        static func shade(_ ink: NativeCountryInk) -> Color { ink.westernEuropeSand.mix(with: ink.mid, by: 0.42) }

        static let dome: NativeCountryDrawing = { context, ink in
            let local = context.westernEuropeScaled(0.934, about: CGPoint(x: axis, y: 76))
            drum(local, ink)
            minor(local, ink, center: axis - 32)
            minor(local, ink, center: axis + 32)
        }

        static func drum(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand
            context.westernEuropeTower(
                CGRect(x: axis - 22, y: 50, width: 44, height: 28), light: wall, shade: shade(ink))
            for index in 0..<5 {
                let left = axis - 17.4 + Double(index) * 7.7
                context.westernEuropeBars(ink.deep, [[left, 55, 3.4, 8]])
                context.westernEuropeShape(ink.pale, [(left - 1, 55), (left + 1.7, 52.8), (left + 4.4, 55)])
            }
            for index in 0..<6 {
                let left = axis - 22.6 + Double(index) * 8.4
                context.westernEuropeBars(ink.pale, [[left, 52, 1.2, 13.4], [left + 2, 52, 1.2, 13.4]])
            }
            context.westernEuropeBars(ink.pale, [[axis - 24, 49, 48, 2.8], [axis - 24, 65, 48, 1.8]])
            context.westernEuropeBars(ink.stone, [[axis + 8, 49, 16, 2.8]])
            context.westernEuropeDome(
                CGRect(x: axis - 21, y: 22, width: 42, height: 27.4), light: ink.slope, shade: ink.mid, ribs: 7)
            for left in [-12.0, -4.6, 3.0, 10.4] {
                context.westernEuropeArches(ink.pale, [[axis + left - 0.6, 41, 2.8, 4]])
                context.westernEuropeBars(ink.deep, [[axis + left + 0.1, 42.4, 1.4, 2.6]])
            }
            context.westernEuropeTower(
                CGRect(x: axis - 4.4, y: 12.6, width: 8.8, height: 10.4), light: ink.pale, shade: ink.stone)
            context.westernEuropeBars(
                ink.deep, [[axis - 2.8, 14.4, 1.4, 6.6], [axis - 0.7, 14.4, 1.4, 6.6], [axis + 1.5, 14.4, 1.4, 6.6]])
            context.westernEuropeShape(ink.slope, [(axis - 4.8, 12.8), (axis, 7.6), (axis + 4.8, 12.8)])
            context.disc(CGPoint(x: axis, y: 7), 1.4, ink.accent)
            context.westernEuropeBars(ink.accent, [[axis - 0.5, 1.6, 1, 5], [axis - 1.8, 2.8, 3.6, 0.9]])
        }

        static func minor(_ context: GraphicsContext, _ ink: NativeCountryInk, center: Double) {
            context.westernEuropeTower(
                CGRect(x: center - 7, y: 66, width: 14, height: 12), light: ink.westernEuropeSand, shade: shade(ink))
            context.westernEuropeArches(
                ink.deep, [[center - 4.6, 68, 2.4, 7], [center - 1.2, 68, 2.4, 7], [center + 2.2, 68, 2.4, 7]])
            context.westernEuropeBars(ink.pale, [[center - 8, 65, 16, 1.6]])
            context.westernEuropeDome(
                CGRect(x: center - 7, y: 56.4, width: 14, height: 9), light: ink.slope, shade: ink.mid, ribs: 3)
            context.westernEuropeBars(ink.pale, [[center - 1.4, 52.4, 2.8, 4.4]])
            context.disc(CGPoint(x: center, y: 51.8), 1.1, ink.accent)
        }

        static let facade: NativeCountryDrawing = { context, ink in
            front(context, ink)
            orders(context, ink)
            wings(context, ink)
        }

        static func front(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand
            context.westernEuropeBars(wall, [[axis - 50, 76, 100, 42]])
            context.westernEuropeBars(shade(ink), [[axis + 38, 76, 12, 42]])
            context.westernEuropeBars(ink.pale, [[axis - 51, 74.4, 102, 2], [axis - 51, 83.4, 102, 2.4]])
            for index in 0..<13 {
                let left = axis - 49 + Double(index) * 8
                context.westernEuropeBars(ink.pale, [[left, 71.4, 2, 3.2]])
            }
            for left in [-34.0, -24.0, -13.0, 10.2, 21.2, 31.2] {
                context.westernEuropeBars(ink.deep, [[axis + left, 78, 2.8, 3.6]])
            }
            for left in [-44.6, 44.6] {
                context.disc(CGPoint(x: axis + left, y: 72), 3.8, ink.pale)
                context.disc(CGPoint(x: axis + left, y: 72), 2.6, ink.ridge)
            }
        }
    }
#endif
