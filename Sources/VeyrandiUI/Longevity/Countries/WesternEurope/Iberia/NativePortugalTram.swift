#if os(iOS)
    import SwiftUI

    extension NativePortugalScene {
        static func pepperpot(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let left = frame.minX, top = frame.minY, width = frame.width, height = frame.height
            let center = frame.midX, base = frame.maxY
            context.westernEuropeTower(
                CGRect(x: left, y: top, width: width, height: height), light: ink.westernEuropeSand, shade: shade(ink))
            context.westernEuropeShape(
                shade(ink),
                [
                    (left, base), (left + width, base), (center + width * 0.14, base + width * 0.6),
                    (center - width * 0.14, base + width * 0.6),
                ])
            context.westernEuropeBars(ink.pale, [[left - 0.6, top - 0.4, width + 1.2, 1.2]])
            context.westernEuropeDome(
                CGRect(x: left, y: top - width * 0.78, width: width, height: width * 0.8), light: ink.haze,
                shade: ink.slope)
            context.disc(CGPoint(x: center, y: top - width * 0.84), 0.8, ink.slope)
            guard height > 8 else { return }
            context.westernEuropeBars(ink.deep, [[center - 0.8, top + height * 0.34, 1.5, height * 0.34]])
        }

        static func bastion(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let stone = ink.westernEuropeSand, dark = shade(ink)
            context.westernEuropeShapes([
                (dark, [(92, 92), (106, 92), (106, 122), (90, 122)]),
                (stone, [(106, 92), (152, 92), (152, 122), (106, 122)]),
                (dark, [(152, 92), (170, 92), (172, 122), (152, 122)]),
                (ink.slope, [(88, 122), (90, 117), (172, 117), (220, 117), (220, 122)]),
            ])
            context.westernEuropeBars(ink.pale, [[91, 91, 80, 1.8], [90.6, 97.6, 81.4, 1.4]])
            context.westernEuropeBars(
                ink.deep,
                [
                    [95, 104, 3.4, 3.4], [112, 104, 4.4, 3.4], [124, 104, 4.4, 3.4], [136, 104, 4.4, 3.4],
                    [158, 104, 3.6, 3.4],
                ])
            context.westernEuropeBars(
                dark, [[110, 111, 6, 1], [128, 113, 7, 1], [141, 100.8, 6, 1], [118, 100.8, 6, 1]])
        }

        static func merlons(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            shields(context, ink.westernEuropeSand, from: 110.4, count: 8, top: 85.6)
            shields(context, shade(ink), from: 96.4, count: 2, top: 85.6)
            shields(context, shade(ink), from: 156, count: 2, top: 85.6)
            for left in [92.6, 106.6, 152.0, 169.0] {
                pepperpot(context, ink, CGRect(x: left - 3.5, y: 85, width: 7, height: 12))
            }
        }

        static let quay: NativeCountryDrawing = { context, ink in
            context.westernEuropeShape(ink.haze, [(14, 132), (26, 120.4), (220, 120.4), (220, 132)])
            for row in 0..<3 {
                for index in 0..<16 {
                    let left = 27 - Double(row) * 3 + Double(index) * 12.4 + Double(row % 2) * 6.2
                    context.westernEuropeBars(ink.slope, [[left, 122.6 + Double(row) * 2, 7.4, 0.9]])
                }
            }
            context.westernEuropeBars(ink.ridge, [[17, 127.9, 203, 1.1]])
            context.westernEuropeBars(ink.stone, [[25, 120, 195, 1.2]])
            context.ground(ink)
        }

        static func tram(_ context: inout GraphicsContext, _ ink: NativeCountryInk, _ travel: Double) {
            var local = context
            let distance = 42 * travel * (2 - travel)
            local.translateBy(x: 6 + distance, y: 128.8 + sin(travel * 34) * 0.2)
            local.westernEuropeLine(ink.deep, 1, [(21, -23.4), (6, -31)])
            local.westernEuropeBars(ink.deep, [[8, -3.4, 28, 2]])
            for wheel in [14.0, 29.0] {
                local.westernEuropeWheel(
                    CGPoint(x: wheel, y: -2.8), radius: 2.8, turn: distance / 2.8, tyre: ink.deep, spoke: ink.slope)
            }
            local.westernEuropeShapes([
                (ink.pale, [(1.6, -19.4), (41.4, -19.4), (43, -12), (0, -12)]),
                (ink.accent, [(0, -12), (43, -12), (42, -4.4), (1, -4.4)]),
                (ink.accent.mix(with: ink.deep, by: 0.25), [(0.6, -6.4), (42.4, -6.4), (42, -4.4), (1, -4.4)]),
                (ink.slope, [(3, -21.6), (40, -21.6), (42.4, -19.2), (0.6, -19.2)]),
                (ink.ridge, [(10, -23.4), (33, -23.4), (34, -21.4), (9, -21.4)]),
            ])
            for index in 0..<5 {
                let left = 9 + Double(index) * 5.2
                local.westernEuropeBars(ink.deep, [[left, -17.8, 4, 5.2]])
            }
            local.westernEuropeBars(ink.deep, [[2.6, -17.8, 3.4, 5.2], [37, -17.8, 3.6, 5.2]])
            local.westernEuropeBars(ink.westernEuropeBrown, [[6.8, -18.4, 1, 14], [35.2, -18.4, 1, 14]])
            local.westernEuropeBars(ink.pale, [[8.4, -9.6, 26, 0.9]])
            local.disc(CGPoint(x: 42, y: -9.4), 1.3, ink.pale)
            local.westernEuropeBars(ink.deep, [[42, -4.6, 2, 1.2], [-1, -4.6, 2, 1.2]])
        }
    }
#endif
