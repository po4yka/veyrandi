#if os(iOS)
    import SwiftUI

    enum NativeMaltaScene {
        static func shade(_ ink: NativeCountryInk) -> Color { ink.westernEuropeSand.mix(with: ink.mid, by: 0.4) }

        static let church: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 92, y: 42), radius: 11, ink)
            carmelite(context.westernEuropeScaled(0.945, about: CGPoint(x: 154, y: 92)), ink)
            steeple(context, ink)
        }

        static func carmelite(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand, dark = shade(ink), axis = 154.0
            context.westernEuropeTower(CGRect(x: 118, y: 52, width: 9, height: 40), light: wall, shade: dark)
            context.westernEuropeArches(ink.deep, [[120.8, 56, 3.4, 8]])
            context.westernEuropeBars(ink.pale, [[117, 50.4, 11, 2], [117.6, 67, 9.8, 1.2]])
            context.westernEuropeTower(CGRect(x: axis - 21, y: 50, width: 42, height: 40), light: wall, shade: dark)
            for index in 0..<6 {
                let left = axis - 18.6 + Double(index) * 6.7
                context.westernEuropeArches(ink.deep, [[left, 54, 3, 9]])
                context.westernEuropeBars(ink.pale, [[left + 4.1, 52, 1.4, 14]])
            }
            context.westernEuropeBars(ink.pale, [[axis - 23, 48.4, 46, 2.6], [axis - 23, 65.6, 46, 1.8]])
            context.westernEuropeBars(ink.stone, [[axis + 9, 48.4, 14, 2.6]])
            context.westernEuropeDome(
                CGRect(x: axis - 20.4, y: 18, width: 40.8, height: 30.6), light: ink.haze, shade: ink.slope, ribs: 7)
            context.westernEuropeTower(CGRect(x: axis - 3.6, y: 10.4, width: 7.2, height: 9), light: wall, shade: dark)
            context.westernEuropeBars(ink.deep, [[axis - 2, 12, 1.3, 6], [axis + 0.6, 12, 1.3, 6]])
            context.westernEuropeDome(
                CGRect(x: axis - 3.8, y: 6.8, width: 7.6, height: 4), light: ink.haze, shade: ink.slope)
            context.westernEuropeBars(ink.accent, [[axis - 0.5, 1.4, 1, 6], [axis - 1.8, 2.8, 3.6, 0.9]])
        }

        static func steeple(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let wall = ink.westernEuropeSand, dark = shade(ink), axis = 188.0
            context.westernEuropeTower(CGRect(x: axis - 7, y: 44, width: 14, height: 50), light: wall, shade: dark)
            context.westernEuropeArches(ink.deep, [[axis - 3.6, 50, 2.8, 10], [axis + 1, 50, 2.8, 10]])
            context.westernEuropeBars(ink.pale, [[axis - 8, 42.6, 16, 2], [axis - 8, 63, 16, 1.4]])
            context.westernEuropeTower(CGRect(x: axis - 5, y: 33, width: 10, height: 10), light: wall, shade: dark)
            context.westernEuropeArches(ink.deep, [[axis - 1.4, 35, 2.8, 7]])
            for left in [-6.4, 6.4] {
                context.westernEuropeShape(
                    dark, [(axis + left - 1.4, 43), (axis + left, 36.6), (axis + left + 1.4, 43)])
            }
            context.westernEuropeShapes([
                (wall, [(axis - 5.6, 33.4), (axis, 7), (axis + 0.8, 33.4)]),
                (dark, [(axis + 0.8, 33.4), (axis, 7), (axis + 5.6, 33.4)]),
            ])
            context.westernEuropeBars(ink.pale, [[axis - 6, 32.4, 12, 1.4]])
        }
    }
#endif
