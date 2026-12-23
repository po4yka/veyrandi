#if os(iOS)
    import SwiftUI

    enum NativeFinlandScene {
        static let square: NativeCountryDrawing = { context, ink in
            context.cloud(74, 36, width: 26, ink)
            let wall = ink.westernEuropeSand, shade = wall.mix(with: ink.mid, by: 0.36)
            context.westernEuropeTree(CGPoint(x: 52, y: 129), height: 25, ink)
            context.westernEuropeTower(CGRect(x: 58, y: 86, width: 46, height: 43), light: wall, shade: shade)
            context.westernEuropeShapes([
                (ink.ridge, [(55, 85), (61, 79), (101, 79), (107, 85)]),
                (ink.pale, [(56, 85), (106, 85), (105, 87.6), (57, 87.6)]),
                (ink.pale, [(68, 87), (81, 79.6), (94, 87)]),
                (wall, [(72, 86), (81, 81.4), (90, 86)]),
            ])
            context.westernEuropeBars(
                ink.pale,
                [
                    [58, 106, 46, 1.4], [69, 88, 1.6, 18], [75.4, 88, 1.6, 18], [85, 88, 1.6, 18], [91.4, 88, 1.6, 18],
                ])
            for row in [90.4, 98.6, 110.0] {
                for left in [61.0, 71.4, 79.6, 87.4, 96.6] {
                    context.westernEuropeBars(ink.pale, [[left - 0.6, row - 0.6, 4.2, 6.4]])
                }
                for left in [61.0, 71.4, 79.6, 87.4, 96.6] {
                    context.westernEuropeBars(ink.ridge, [[left, row, 3, 5.2]])
                }
            }
        }

        static let cathedral: NativeCountryDrawing = { context, ink in
            context.westernEuropeBars(ink.haze, [[134, 62, 13, 14], [171, 62, 13, 14]])
            minor(context, ink, center: 141, base: 64, width: 11)
            minor(context, ink, center: 177, base: 64, width: 11)
            drum(context, ink)
            block(context, ink)
            minor(context, ink, center: 128, base: 76, width: 14)
            minor(context, ink, center: 190, base: 76, width: 14)
            portico(context, ink)
            pavilion(context, ink, CGRect(x: 104, y: 94, width: 13, height: 12))
            pavilion(context, ink, CGRect(x: 202, y: 94, width: 13, height: 12))
        }

        static func drum(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.pale, [[143, 60, 32, 16]])
            context.westernEuropeTower(CGRect(x: 146, y: 44, width: 26, height: 17), light: ink.haze, shade: ink.stone)
            context.westernEuropeArches(
                ink.ridge, [[149.4, 47, 2.6, 11], [155.2, 47, 2.6, 11], [160.8, 47, 2.6, 11], [166.4, 47, 2.6, 11]])
            context.westernEuropeBars(
                ink.pale,
                [
                    [146, 45, 1.6, 15], [152.8, 45, 1.6, 15], [158.4, 45, 1.6, 15], [164, 45, 1.6, 15],
                    [170, 45, 1.6, 15],
                ])
            context.westernEuropeBars(ink.pale, [[144.4, 42, 29.2, 2.6], [144.4, 59, 29.2, 1.8]])
            context.westernEuropeBars(ink.stone, [[163, 42, 10.6, 2.6]])
            context.westernEuropeDome(
                CGRect(x: 146, y: 22, width: 26, height: 20), light: ink.westernEuropeCopper, shade: ink.leaf, ribs: 5)
            context.westernEuropeBars(ink.pale, [[156, 16, 6, 7]])
            context.westernEuropeBars(ink.ridge, [[157.4, 17, 1.2, 5], [159.6, 17, 1.2, 5]])
            context.westernEuropeDome(
                CGRect(x: 155.4, y: 11.4, width: 7.2, height: 5), light: ink.westernEuropeCopper, shade: ink.leaf)
            context.disc(CGPoint(x: 159, y: 10), 1.5, ink.accent)
            context.westernEuropeBars(ink.accent, [[158.5, 6.2, 1, 4], [157.2, 7.2, 3.6, 0.9]])
        }

        static func minor(
            _ context: GraphicsContext, _ ink: NativeCountryInk, center: Double, base: Double, width: Double
        ) {
            let half = width / 2
            context.westernEuropeTower(
                CGRect(x: center - half, y: base - width * 0.86, width: width, height: width), light: ink.pale,
                shade: ink.stone)
            context.westernEuropeArches(
                ink.ridge,
                [
                    [center - half * 0.56, base - width * 0.7, width * 0.2, width * 0.56],
                    [center + half * 0.16, base - width * 0.7, width * 0.2, width * 0.56],
                ])
            context.westernEuropeBars(ink.haze, [[center - half - 0.8, base - width * 0.95, width + 1.6, 1.4]])
            context.westernEuropeDome(
                CGRect(x: center - half, y: base - width * 1.7, width: width, height: width * 0.76),
                light: ink.westernEuropeCopper, shade: ink.leaf)
            context.disc(CGPoint(x: center, y: base - width * 1.78), 1.2, ink.accent)
        }

        static func block(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.pale, [[118, 76, 82, 32]])
            context.westernEuropeBars(ink.stone, [[182, 76, 18, 32]])
            context.westernEuropeBars(ink.haze, [[116.4, 74, 85.2, 2.8]])
            context.westernEuropeBars(ink.stone, [[118, 79, 82, 1], [116.4, 105, 85.2, 1.6]])
            for left in [122.0, 131.0, 184.0, 193.0] {
                context.westernEuropeArches(ink.ridge, [[left, 94, 3.6, 9]])
                context.westernEuropeBars(ink.ridge, [[left, 83, 3.6, 6]])
            }
            for left in [118.4, 127.2, 180.2, 189.0, 198.0] {
                context.westernEuropeBars(ink.haze, [[left, 80, 1.6, 25]])
            }
        }

        static func portico(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            context.westernEuropeBars(ink.slope, [[139, 79, 40, 27]])
            context.westernEuropeBars(ink.deep, [[144.8, 90, 4, 16], [157, 88, 4, 18], [169.2, 90, 4, 16]])
            for index in 0..<6 {
                let left = 139.4 + Double(index) * 7.16
                context.westernEuropeBars(
                    ink.pale, [[left, 80, 3.2, 26], [left - 0.7, 79, 4.6, 2], [left - 0.7, 104.4, 4.6, 1.8]])
                context.westernEuropeBars(ink.stone, [[left + 2.2, 81, 1, 23.4]])
            }
            context.westernEuropeShapes([
                (ink.pale, [(136, 75.6), (182, 75.6), (182, 79.4), (136, 79.4)]),
                (ink.pale, [(135, 75.6), (159, 65.4), (183, 75.6)]),
                (ink.stone, [(142, 74.4), (159, 67.4), (176, 74.4)]),
            ])
            context.disc(CGPoint(x: 159, y: 71.8), 1.6, ink.pale)
        }
    }
#endif
