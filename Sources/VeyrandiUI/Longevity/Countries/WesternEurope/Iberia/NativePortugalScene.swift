#if os(iOS)
    import SwiftUI

    enum NativePortugalScene {
        static let river: NativeCountryDrawing = { context, ink in
            context.sun(CGPoint(x: 122, y: 44), radius: 11, ink)
            context.westernEuropeShape(
                ink.slope, [(56, 105), (72, 99), (92, 97), (112, 100), (140, 96), (180, 99), (220, 95), (220, 106)])
            context.water(top: 104, from: 18, ink)
            context.westernEuropeWaves(
                ink.pale, [CGPoint(x: 42, y: 109), CGPoint(x: 72, y: 112.6), CGPoint(x: 90, y: 107)], width: 13)
        }

        static let tower: NativeCountryDrawing = { context, ink in
            keep(context, ink)
            loggia(context, ink)
            crown(context, ink)
            bastion(context, ink)
            merlons(context, ink)
        }

        static func shade(_ ink: NativeCountryInk) -> Color { ink.westernEuropeSand.mix(with: ink.mid, by: 0.36) }

        static func keep(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let stone = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeShapes([
                (stone, [(160, 50), (185, 50), (185, 120), (159, 120)]),
                (dark, [(185, 50), (208, 50), (209, 120), (185, 120)]),
            ])
            context.westernEuropeBars(ink.pale, [[159, 82, 26, 1.4], [159, 57.4, 26, 1]])
            context.westernEuropeBars(ink.stone, [[185, 82, 24, 1.4], [185, 57.4, 24, 1]])
            for left in [189.0, 198.6] {
                context.westernEuropeArches(ink.haze, [[left - 0.8, 60.4, 7.2, 12.6]])
                context.westernEuropeArches(ink.deep, [[left, 61.8, 2.4, 9.6], [left + 3.2, 61.8, 2.4, 9.6]])
                context.westernEuropeBars(ink.haze, [[left - 1.8, 72.4, 9.2, 2.4]])
            }
            context.westernEuropeArches(ink.deep, [[195, 87, 3.4, 8]])
            context.westernEuropeBars(ink.deep, [[190, 101, 2.6, 4], [201, 101, 2.6, 4]])
        }

        static func loggia(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let dark = shade(ink)
            context.westernEuropeBars(ink.pale, [[157, 61, 28.6, 17]])
            context.westernEuropeArcade(
                ink.deep, CGRect(x: 158, y: 63.6, width: 26.4, height: 9), count: 5, share: 0.62)
            context.westernEuropeBars(ink.westernEuropeSand, [[156, 72, 30, 4.6]])
            context.westernEuropeArcade(dark, CGRect(x: 157, y: 73.2, width: 28, height: 2.6), count: 10, share: 0.4)
            context.westernEuropeShape(dark, [(157, 76.6), (185.6, 76.6), (184, 80.4), (159, 80.4)])
            context.westernEuropeShape(dark, [(155.4, 61.4), (187, 61.4), (185, 58.6), (158, 58.6)])
            context.westernEuropeArches(ink.deep, [[165, 51.8, 2.6, 5], [175, 51.8, 2.6, 5]])
        }

        static func crown(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let stone = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeBars(stone, [[169, 24, 15, 24]])
            context.westernEuropeBars(dark, [[184, 24, 14.6, 24]])
            context.westernEuropeArches(
                ink.deep, [[172, 30, 3.4, 9], [177.6, 30, 3.4, 9], [187, 30, 3.4, 9], [192.6, 30, 3.4, 9]])
            context.westernEuropeBars(ink.pale, [[167.4, 23, 32.8, 2]])
            shields(context, stone, from: 170, count: 6, top: 18.6)
            for left in [165.6, 181.6, 197.4] {
                pepperpot(context, ink, CGRect(x: left - 0.5, y: 20, width: 4.6, height: 6))
            }
            context.westernEuropeShapes([
                (stone, [(156.4, 46), (185, 46), (185, 51.4), (159.6, 51.4)]),
                (dark, [(185, 46), (211.6, 46), (208.4, 51.4), (185, 51.4)]),
            ])
            context.westernEuropeArcade(
                ink.deep, CGRect(x: 160, y: 48.6, width: 48, height: 2.6), count: 14, share: 0.42)
            context.westernEuropeBars(ink.pale, [[156, 45, 29, 1.6]])
            context.westernEuropeBars(ink.stone, [[185, 45, 27, 1.6]])
            shields(context, stone, from: 163, count: 5, top: 39.8)
            shields(context, dark, from: 188.6, count: 4, top: 39.8)
            for left in [157.6, 185.0, 210.6] {
                pepperpot(context, ink, CGRect(x: left - 3.5, y: 42, width: 7, height: 12))
            }
        }

        static func shields(_ context: GraphicsContext, _ color: Color, from start: Double, count: Int, top: Double) {
            for index in 0..<count {
                let left = start + Double(index) * 4.9
                context.westernEuropeShape(
                    color,
                    [(left, top + 6), (left, top + 1), (left + 1.9, top), (left + 3.8, top + 1), (left + 3.8, top + 6)])
            }
        }
    }
#endif
