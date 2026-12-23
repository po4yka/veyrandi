#if os(iOS)
    import SwiftUI

    enum NativeSpainScene {
        static let sierra: NativeCountryDrawing = { context, ink in
            context.cloud(150, 12, width: 26, ink)
            context.westernEuropeShapes([
                (
                    ink.slope,
                    [
                        (39, 130), (64, 108), (78, 100), (92, 94), (108, 84), (122, 88), (138, 78), (152, 70),
                        (166, 78),
                        (182, 72), (200, 80), (220, 74), (220, 130),
                    ]
                ),
                (ink.mid, [(152, 70), (166, 78), (182, 72), (200, 80), (220, 74), (220, 122), (150, 122), (160, 96)]),
                (ink.pale, [(138, 78), (152, 70), (166, 78), (158, 80), (152, 77), (145, 82)]),
                (ink.leaf, [(56, 130), (84, 110), (112, 104), (140, 108), (176, 102), (220, 106), (220, 130)]),
            ])
            for (left, base) in [(140.0, 112.0), (163.0, 114.0), (184.0, 112.0), (207.0, 114.0)] {
                context.westernEuropeCypress(CGPoint(x: left, y: base), height: 19, ink)
            }
        }

        static let aqueduct: NativeCountryDrawing = { context, ink in
            let stone = ink.westernEuropeSand, shade = stone.mix(with: ink.mid, by: 0.4)
            var holes: [Path] = []
            for index in 0..<6 {
                let left = 109.6 + Double(index) * 20.4
                holes.append(.westernEuropeArch(CGRect(x: left, y: 41, width: 13.2, height: 16.4)))
                holes.append(opening(left: left))
            }
            let body: [(Double, Double)] = [
                (102.6, 33), (220, 33), (220, 129.4), (101, 129.4), (101, 106), (101.8, 106), (101.8, 90), (102.6, 90),
            ]
            context.westernEuropePierced(stone, .polygon(body), holes: holes)
            for index in 0..<6 {
                let left = 109.6 + Double(index) * 20.4
                shadow(context, shade, left: left)
                joints(context, shade, left: left - 7.2)
            }
            context.westernEuropeBars(ink.haze, [[101, 31, 119, 2.6], [101.4, 58, 118.6, 2]])
            context.westernEuropeBars(shade, [[102.6, 35.6, 117.4, 1], [101.4, 60, 118.6, 1]])
        }

        static func opening(left: Double) -> Path {
            Path { path in
                path.move(to: CGPoint(x: left + 1.6, y: 129.4))
                for (inset, top) in [
                    (1.6, 108.0), (1.0, 108.0), (1.0, 92.0), (0.4, 92.0), (0.4, 76.0), (0.0, 76.0), (0.0, 71.0),
                ] {
                    path.addLine(to: CGPoint(x: left + inset, y: top))
                }
                path.addArc(
                    center: CGPoint(x: left + 6.6, y: 71), radius: 6.6, startAngle: .degrees(180),
                    endAngle: .degrees(360),
                    clockwise: false)
                for (inset, top) in [
                    (0.0, 76.0), (0.4, 76.0), (0.4, 92.0), (1.0, 92.0), (1.0, 108.0), (1.6, 108.0), (1.6, 129.4),
                ] {
                    path.addLine(to: CGPoint(x: left + 13.2 - inset, y: top))
                }
                path.closeSubpath()
            }
        }

        static func shadow(_ context: GraphicsContext, _ shade: Color, left: Double) {
            context.westernEuropeBars(
                shade,
                [
                    [left - 2.2, 47.6, 2.2, 10], [left - 2.2, 70, 2.2, 6], [left - 2.2, 77.4, 2.6, 14],
                    [left - 2.2, 93.4, 3.2, 14],
                    [left - 2.2, 109.4, 3.8, 20],
                ])
            for (top, reach) in [(75.4, 0.8), (91.4, 1.2), (107.4, 1.8)] {
                context.westernEuropeBars(shade, [[left - 7.4 - reach, top + 1.2, 7.6 + reach * 2, 0.9]])
            }
        }

        static func joints(_ context: GraphicsContext, _ shade: Color, left: Double) {
            for (row, top) in [64.0, 68.6, 80.0, 84.6, 96.0, 101.0, 112.4, 117.4, 122.4].enumerated() {
                context.westernEuropeBars(shade, [[left + (row % 2 == 0 ? 0.6 : 2.4), top, 2.6, 0.9]])
            }
            context.westernEuropeBars(
                shade, [[left + 1, 39, 5, 0.9], [left + 9, 36.8, 5, 0.9], [left + 1, 51, 2.6, 0.9]])
        }
    }
#endif
