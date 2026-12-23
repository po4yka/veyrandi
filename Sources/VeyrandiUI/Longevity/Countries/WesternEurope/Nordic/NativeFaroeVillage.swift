#if os(iOS)
    import SwiftUI

    extension NativeFaroeScene {
        static let village: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.leaf,
                    [
                        (62, 132), (88, 124), (112, 118), (140, 114), (168, 109), (196, 106), (220, 104), (220, 132),
                    ]
                ),
                (ink.westernEuropeMeadow, [(88, 124), (112, 118), (140, 114), (168, 109), (150, 117), (120, 122)]),
            ])
            house(context, ink, CGRect(x: 196, y: 93, width: 24, height: 16), wall: ink.pale)
            house(context, ink, CGRect(x: 158, y: 96, width: 28, height: 18), wall: ink.westernEuropeTar)
            house(context, ink, CGRect(x: 126, y: 104, width: 24, height: 16), wall: ink.roof)
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect, wall: Color) {
            let ridge = frame.minY - 12, front = frame.minX + frame.width * 0.42, eave = frame.minY
            context.westernEuropeBars(ink.stone, [[frame.maxX - 8, ridge - 4.6, 3.4, 7]])
            context.westernEuropeShapes([
                (
                    wall.mix(with: ink.deep, by: 0.3),
                    [(front, eave), (frame.maxX, eave), (frame.maxX, frame.maxY), (front, frame.maxY)]
                ),
                (
                    wall,
                    [
                        (frame.minX, eave), (frame.minX + frame.width * 0.21, ridge + 1), (front, eave),
                        (front, frame.maxY), (frame.minX, frame.maxY),
                    ]
                ),
                (
                    ink.westernEuropeMeadow,
                    [
                        (frame.minX + frame.width * 0.21, ridge - 1.4), (frame.maxX - 2, ridge - 1.4),
                        (frame.maxX + 2, eave + 1), (front + 1.6, eave + 1),
                    ]
                ),
                (
                    ink.westernEuropeForest,
                    [
                        (frame.minX - 1.8, eave + 1), (frame.minX + frame.width * 0.21, ridge - 1.4),
                        (front + 1.6, eave + 1),
                        (front - 0.6, eave + 1), (frame.minX + frame.width * 0.21, ridge + 1.8),
                        (frame.minX + 0.6, eave + 1),
                    ]
                ),
            ])
            context.westernEuropeBars(ink.stone, [[frame.minX - 1, frame.maxY - 3, frame.width + 2, 4]])
            context.westernEuropeBars(ink.slope, [[front, frame.maxY - 3, frame.maxX - front + 1, 4]])
            let pane = frame.minY + 3
            for left in [frame.minX + frame.width * 0.12, front + 3, front + 3 + frame.width * 0.28] {
                context.westernEuropeBars(ink.pale, [[left - 0.8, pane - 0.8, 5, 6]])
                context.westernEuropeBars(ink.ridge, [[left, pane, 1.4, 4.4], [left + 2, pane, 1.4, 4.4]])
            }
        }

        static let grass: NativeCountryDrawing = { context, ink in
            context.westernEuropeShapes([
                (
                    ink.westernEuropeForest,
                    [(18, 132), (36, 125.6), (62, 122.6), (96, 122), (150, 123), (220, 119), (220, 132)]
                ),
                (ink.slope, [(104, 129), (106, 121.4), (220, 117), (220, 129)]),
                (ink.mid, [(104, 129), (105, 125.4), (220, 123.4), (220, 129)]),
            ])
            for index in 0..<13 {
                let left = 109 + Double(index) * 8.8, top = 121.6 - Double(index) * 0.34
                context.westernEuropeBars(
                    index % 2 == 0 ? ink.stone : ink.haze, [[left, top, 6, 2.4], [left - 4, top + 4, 6.4, 2.2]])
            }
            for left in [40.0, 58.0, 78.0, 94.0] {
                context.westernEuropeShape(
                    ink.leaf, [(left, 130), (left - 1.4, 123), (left + 1.4, 127), (left + 3, 121.6), (left + 4.4, 130)])
            }
            context.ground(ink)
        }
    }
#endif
