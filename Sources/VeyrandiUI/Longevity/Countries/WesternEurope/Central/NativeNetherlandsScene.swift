#if os(iOS)
    import SwiftUI

    enum NativeNetherlandsScene {
        static let polder: NativeCountryDrawing = { context, ink in
            context.cloud(66, 44, width: 26, ink)
            context.westernEuropeShape(
                ink.westernEuropeMeadow, [(48, 116), (70, 110), (110, 108), (220, 108), (220, 118), (48, 118)])
            distant(context, ink, at: CGPoint(x: 88, y: 112))
            for left in [100.0, 107.0, 208.0, 215.0] {
                context.westernEuropeTree(CGPoint(x: left, y: 112), height: 15, ink)
            }
            for (left, height) in [(62.0, 10.0), (68.0, 12.0)] {
                context.westernEuropeTree(CGPoint(x: left, y: 114), height: height, ink)
            }
        }

        static func distant(_ context: GraphicsContext, _ ink: NativeCountryInk, at foot: CGPoint) {
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [
                        (foot.x - 5.6, foot.y), (foot.x - 3, foot.y - 19), (foot.x + 3, foot.y - 19),
                        (foot.x + 5.6, foot.y),
                    ]
                ),
                (
                    ink.mid,
                    [
                        (foot.x + 1, foot.y - 19), (foot.x + 3, foot.y - 19), (foot.x + 5.6, foot.y),
                        (foot.x + 1.4, foot.y),
                    ]
                ),
                (
                    ink.mid,
                    [
                        (foot.x - 3.6, foot.y - 19), (foot.x - 2, foot.y - 24), (foot.x + 3, foot.y - 24),
                        (foot.x + 4, foot.y - 19),
                    ]
                ),
            ])
            for angle in [0.5, 2.07] {
                let reach = CGPoint(x: cos(angle) * 14, y: sin(angle) * 14), hub = foot.y - 21
                context.westernEuropeLine(
                    ink.mid, 1.4, [(foot.x - reach.x, hub - reach.y), (foot.x + reach.x, hub + reach.y)])
            }
        }

        static let mill: NativeCountryDrawing = { context, ink in
            shed(context, ink, CGRect(x: 118, y: 100, width: 30, height: 18))
            shed(context, ink, CGRect(x: 176, y: 97, width: 40, height: 21))
            body(context, ink)
            gallery(context, ink)
            cap(context, ink)
        }

        static func shed(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            let wall = ink.westernEuropeForest, dark = wall.mix(with: ink.deep, by: 0.4)
            context.westernEuropeShapes([
                (
                    dark,
                    [
                        (frame.minX + 14, frame.minY), (frame.maxX, frame.minY), (frame.maxX, frame.maxY),
                        (frame.minX + 14, frame.maxY),
                    ]
                ),
                (
                    wall,
                    [
                        (frame.minX, frame.minY), (frame.minX + 7, frame.minY - 10), (frame.minX + 14, frame.minY),
                        (frame.minX + 14, frame.maxY), (frame.minX, frame.maxY),
                    ]
                ),
                (
                    ink.roof,
                    [
                        (frame.minX + 7, frame.minY - 11.4), (frame.maxX - 4, frame.minY - 11.4),
                        (frame.maxX + 2, frame.minY + 1), (frame.minX + 15.4, frame.minY + 1),
                    ]
                ),
                (
                    ink.westernEuropeBrick,
                    [
                        (frame.maxX - 12, frame.minY - 11.4), (frame.maxX - 4, frame.minY - 11.4),
                        (frame.maxX + 2, frame.minY + 1), (frame.maxX - 8, frame.minY + 1),
                    ]
                ),
                (
                    ink.pale,
                    [
                        (frame.minX - 1.6, frame.minY + 1), (frame.minX + 7, frame.minY - 11.8),
                        (frame.minX + 15.6, frame.minY + 1), (frame.minX + 14, frame.minY + 1),
                        (frame.minX + 7, frame.minY - 9.2), (frame.minX, frame.minY + 1),
                    ]
                ),
            ])
            for left in stride(from: frame.minX + 3, to: frame.maxX - 6, by: 8.6) {
                context.westernEuropeBars(ink.pale, [[left, frame.minY + 4, 4.8, 6.4]])
                context.westernEuropeBars(
                    ink.deep, [[left + 0.7, frame.minY + 4.8, 1.3, 4.8], [left + 2.7, frame.minY + 4.8, 1.3, 4.8]])
            }
        }
    }
#endif
