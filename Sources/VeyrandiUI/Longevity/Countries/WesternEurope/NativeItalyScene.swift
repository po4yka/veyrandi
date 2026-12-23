#if os(iOS)
    import SwiftUI

    enum NativeItalyScene {
        static func shade(_ ink: NativeCountryInk) -> Color { ink.westernEuropeSand.mix(with: ink.mid, by: 0.4) }

        static let salute: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 104, y: 40), radius: 10, ink)
            let wall = ink.haze, dark = ink.stone
            context.westernEuropeBars(ink.slope, [[44, 107, 60, 9]])
            for (left, height) in [(46.0, 9.0), (92.0, 11.0), (99.0, 8.0)] {
                context.westernEuropeTower(
                    CGRect(x: left, y: 116 - height, width: 7, height: height), light: ink.westernEuropeSand,
                    shade: shade(ink))
                context.westernEuropeShape(
                    ink.roof,
                    [(left - 0.8, 116.4 - height), (left + 3.5, 113.6 - height), (left + 7.8, 116.4 - height)])
            }
            for left in [79.6, 86.6] {
                context.westernEuropeBars(dark, [[left, 88, 3.4, 20]])
                context.westernEuropeDome(
                    CGRect(x: left - 0.3, y: 83.6, width: 4, height: 4.6), light: ink.slope, shade: ink.mid)
            }
            context.westernEuropeTower(CGRect(x: 76, y: 96, width: 15, height: 6), light: wall, shade: dark)
            context.westernEuropeDome(CGRect(x: 76, y: 87.4, width: 15, height: 9), light: ink.slope, shade: ink.mid)
            context.westernEuropeTower(CGRect(x: 54, y: 100, width: 36, height: 16), light: wall, shade: dark)
            context.westernEuropeTower(CGRect(x: 59, y: 88, width: 20, height: 13), light: wall, shade: dark)
            context.westernEuropeArches(
                ink.ridge, [[61, 90, 2.4, 6], [65.4, 90, 2.4, 6], [70, 90, 2.4, 6], [74.4, 90, 2.4, 6]])
            for left in [55.4, 60.6, 73.2, 78.4] {
                context.disc(CGPoint(x: left + 2, y: 98.4), 2.4, left < 70 ? ink.pale : ink.stone)
            }
            context.westernEuropeDome(
                CGRect(x: 58, y: 70, width: 22, height: 18), light: ink.slope, shade: ink.mid, ribs: 5)
            context.westernEuropeTower(CGRect(x: 66.6, y: 64.6, width: 4.8, height: 6), light: wall, shade: dark)
            context.westernEuropeDome(
                CGRect(x: 66.4, y: 61.4, width: 5.2, height: 3.6), light: ink.slope, shade: ink.mid)
            context.westernEuropeShapes([(wall, [(61, 103), (69, 98.4), (77, 103)])])
            context.westernEuropeArches(ink.ridge, [[66, 105, 6, 11], [57, 106, 3, 8], [79.4, 106, 3, 8]])
            context.westernEuropeBars(ink.pale, [[62.6, 103, 1.6, 13], [73.8, 103, 1.6, 13]])
        }

        static let piazza: NativeCountryDrawing = { context, ink in
            campanile(context, ink)
            library(context, ink)
            palace(context, ink)
            arcades(context, ink)
        }

        static func campanile(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let brick = ink.roof, dark = ink.westernEuropeBrick
            context.westernEuropeTower(CGRect(x: 122, y: 42, width: 17, height: 74), light: brick, shade: dark)
            context.westernEuropeBars(dark, [[125, 45, 1, 68], [128.6, 45, 1, 68]])
            context.westernEuropeBars(brick, [[132.4, 45, 1, 68], [135.6, 45, 1, 68]])
            context.westernEuropeBars(ink.pale, [[120.8, 40.4, 19.4, 2]])
            context.westernEuropeTower(CGRect(x: 122, y: 31, width: 17, height: 9.6), light: ink.pale, shade: ink.stone)
            context.westernEuropeArches(
                ink.deep,
                [
                    [123.6, 32.6, 2.6, 7.4], [127.3, 32.6, 2.6, 7.4], [131.2, 32.6, 2.6, 7.4], [134.9, 32.6, 2.6, 7.4],
                ])
            context.westernEuropeBars(ink.pale, [[120.8, 29.4, 19.4, 1.8]])
            context.westernEuropeTower(CGRect(x: 123, y: 23, width: 15, height: 6.6), light: brick, shade: dark)
            context.westernEuropeBars(ink.pale, [[122, 21.8, 17, 1.6], [128.6, 24.6, 3.8, 3.6]])
            context.westernEuropeShapes([
                (ink.westernEuropeCopper, [(123, 22), (130.5, 9), (130.5, 22)]),
                (ink.leaf, [(130.5, 9), (138, 22), (130.5, 22)]),
            ])
            context.westernEuropeBars(ink.accent, [[130, 6.2, 1.1, 4]])
            context.disc(CGPoint(x: 130.5, y: 9.4), 1.1, ink.accent)
        }

        static func library(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeTower(CGRect(x: 104, y: 90, width: 30, height: 26), light: ink.pale, shade: ink.stone)
            context.westernEuropeBars(ink.haze, [[103, 88.6, 32, 2.4], [103.6, 102, 31, 1.4]])
            for index in 0..<8 { context.westernEuropeBars(ink.pale, [[104 + Double(index) * 4.2, 86.6, 1, 2.4]]) }
            context.westernEuropeArcade(ink.ridge, CGRect(x: 105, y: 92.4, width: 28, height: 9), count: 5, share: 0.56)
            context.westernEuropeArcade(
                ink.deep, CGRect(x: 105, y: 104.6, width: 28, height: 11.4), count: 5, share: 0.6)
        }
    }
#endif
