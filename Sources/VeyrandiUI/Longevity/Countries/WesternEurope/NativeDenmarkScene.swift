#if os(iOS)
    import SwiftUI

    enum NativeDenmarkScene {
        static let spire: NativeCountryDrawing = { context, ink in
            context.cloud(74, 34, width: 26, ink)
            let axis = 142.0
            context.westernEuropeTower(
                CGRect(x: axis - 13, y: 52, width: 26, height: 42), light: ink.roof, shade: ink.westernEuropeBrick)
            context.westernEuropeBars(ink.westernEuropeSand, [[axis - 14, 50.6, 28, 2]])
            context.disc(CGPoint(x: axis, y: 60.6), 4.6, ink.westernEuropeSand)
            context.disc(CGPoint(x: axis, y: 60.6), 3.5, ink.deep)
            context.westernEuropeLine(ink.accent, 0.9, [(axis, 58.2), (axis, 60.6), (axis + 1.8, 61.6)])
            for left in [-9.0, 9.0] { context.westernEuropeArches(ink.deep, [[axis + left - 1.4, 58, 2.8, 8]]) }
            octagon(context, ink, axis: axis)
            for turn in 0..<5 { spiral(context, ink, axis: axis, turn: turn) }
            context.westernEuropeBars(ink.accent, [[axis - 0.6, 6.2, 1.2, 6]])
            context.disc(CGPoint(x: axis, y: 9.2), 1.9, ink.accent)
        }

        static func octagon(_ context: GraphicsContext, _ ink: NativeCountryInk, axis: Double) {
            context.westernEuropeShapes([
                (ink.ridge, [(axis - 11, 51), (axis - 9.6, 47), (axis + 9.6, 47), (axis + 11, 51)]),
                (ink.ridge, [(axis - 9, 47), (axis - 9, 36), (axis + 3, 36), (axis + 3, 47)]),
                (ink.deep, [(axis + 3, 47), (axis + 3, 36), (axis + 9, 36), (axis + 9, 47)]),
            ])
            context.westernEuropeArches(
                ink.accent, [[axis - 7.4, 38.4, 2.4, 8], [axis - 2.6, 38, 3.6, 8.6], [axis + 4.8, 38.4, 2.2, 8]])
            context.westernEuropeBars(ink.accent, [[axis - 10, 46.6, 20, 0.9], [axis - 10, 35, 20, 1.4]])
        }

        static func spiral(_ context: GraphicsContext, _ ink: NativeCountryInk, axis: Double, turn: Int) {
            let low = 35.4 - Double(turn) * 5, half = 8.6 - Double(turn) * 1.65, high = half - 1.2
            context.westernEuropeShapes([
                (
                    ink.ridge,
                    [
                        (axis - half, low + 0.8), (axis + half * 0.3, low - 0.6), (axis + high * 0.3, low - 6.4),
                        (axis - high, low - 4.8),
                    ]
                ),
                (
                    ink.deep,
                    [
                        (axis + half * 0.3, low - 0.6), (axis + half, low - 1.4), (axis + high, low - 7),
                        (axis + high * 0.3, low - 6.4),
                    ]
                ),
            ])
            context.westernEuropeLine(
                ink.accent, 0.9, [(axis - half - 0.8, low + 0.6), (axis + half + 0.8, low - 1.8)])
        }

        static let harbour: NativeCountryDrawing = { context, ink in
            house(context, ink, CGRect(x: 104, y: 92, width: 19, height: 24), wall: ink.westernEuropeSand)
            house(context, ink, CGRect(x: 123, y: 86, width: 24, height: 30), wall: ink.roof)
            house(context, ink, CGRect(x: 147, y: 79, width: 22, height: 37), wall: ink.accent)
            house(context, ink, CGRect(x: 169, y: 71, width: 26, height: 45), wall: ink.haze)
            house(context, ink, CGRect(x: 195, y: 78, width: 25, height: 38), wall: ink.westernEuropeCopper)
            for (left, color) in [(125.0, ink.pale), (149.0, ink.leaf), (174.0, ink.roof), (200.0, ink.pale)] {
                context.westernEuropeShape(
                    color, [(left, 106), (left + 18, 106), (left + 20, 110.4), (left - 2, 110.4)])
                context.westernEuropeBars(ink.stone, [[left + 4, 106, 3, 4.4], [left + 11, 106, 3, 4.4]])
            }
            context.westernEuropeShapes([
                (ink.stone, [(86, 122), (92, 115), (220, 115), (220, 122)]),
                (ink.pale, [(90, 116), (92, 114), (220, 114), (220, 116)]),
            ])
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: Color) {
            let steep = frame.width * 0.24, top = frame.minY - 14, edge = frame.maxX - 2
            context.westernEuropeBars(ink.westernEuropeBrick, [[frame.maxX - 8, top - 4, 3.4, 7]])
            context.westernEuropeShapes([
                (
                    ink.westernEuropeBrick,
                    [
                        (frame.minX, frame.minY), (frame.minX + steep, top), (frame.maxX - steep, top),
                        (frame.maxX, frame.minY),
                    ]
                )
            ])
            context.westernEuropeBars(wall, [[frame.minX, frame.minY, frame.width, frame.height]])
            context.westernEuropeBars(wall.mix(with: ink.deep, by: 0.16), [[edge, frame.minY, 2, frame.height]])
            context.westernEuropeBars(ink.pale, [[frame.minX, frame.minY - 1, frame.width, 1.8]])
            let count = Int(frame.width / 6), step = (frame.width - 3) / Double(count)
            for index in 0..<count {
                let left = frame.minX + 2 + step * Double(index) + (step - 4.4) / 2
                for row in stride(from: frame.minY + 3.6, to: 98.0, by: 9.4) {
                    context.westernEuropeBars(ink.pale, [[left, row, 4.2, 6.4]])
                    context.westernEuropeBars(
                        ink.deep, [[left + 0.7, row + 0.7, 1.1, 5], [left + 2.4, row + 0.7, 1.1, 5]])
                }
            }
            for left in [frame.midX - 5.4, frame.midX + 1.8] {
                context.westernEuropeShape(
                    ink.pale,
                    [
                        (left - 0.8, top + 5.6), (left + 1.8, top + 2.6), (left + 4.4, top + 5.6),
                        (left + 4.4, top + 11), (left - 0.8, top + 11),
                    ])
                context.westernEuropeBars(ink.deep, [[left + 0.4, top + 6, 2.8, 4]])
            }
            context.westernEuropeBars(ink.deep, [[frame.minX + 3, 108, 4, 7], [frame.maxX - 8, 108, 4, 7]])
        }
    }
#endif
