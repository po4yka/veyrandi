#if os(iOS)
    import SwiftUI

    enum NativeFranceScene {
        static let city: NativeCountryDrawing = { context, ink in
            context.cloud(182, 34, width: 26, ink)
            for (left, top, width) in [(96.0, 98.0, 20.0), (186.0, 94.0, 18.0), (202.0, 90.0, 20.0)] {
                house(context, ink, CGRect(x: left, y: top, width: width, height: 116 - top))
            }
            for (left, height) in [
                (74.0, 18.0), (86.0, 22.0), (98.0, 19.0), (120.0, 18.0), (184.0, 20.0), (196.0, 17.0), (213.0, 21.0),
            ] {
                context.westernEuropeTree(CGPoint(x: left, y: 117), height: height, ink)
            }
            context.westernEuropeShape(ink.leaf, [(58, 120), (72, 114.4), (110, 113), (220, 113), (220, 120)])
        }

        static func house(_ context: GraphicsContext, _ ink: NativeCountryInk, _ frame: CGRect) {
            context.westernEuropeTower(frame, light: ink.pale, shade: ink.stone)
            context.westernEuropeShapes([
                (
                    ink.ridge,
                    [
                        (frame.minX - 0.8, frame.minY), (frame.minX + 2, frame.minY - 7),
                        (frame.maxX - 2, frame.minY - 7), (frame.maxX + 0.8, frame.minY),
                    ]
                )
            ])
            context.westernEuropeBars(ink.stone, [[frame.minX + 3, frame.minY - 10, 2.6, 4]])
            for index in 0..<3 {
                let left = frame.minX + 2 + Double(index) * (frame.width - 2) / 3
                context.westernEuropeBars(ink.pale, [[left, frame.minY - 5.4, 3, 4]])
                context.westernEuropeBars(
                    ink.deep,
                    [
                        [left + 0.7, frame.minY - 4.6, 1.6, 3.2], [left + 0.4, frame.minY + 2.4, 2.2, 4.4],
                        [left + 0.4, frame.minY + 9.4, 2.2, 4.4],
                    ])
            }
        }

        static let tower: NativeCountryDrawing = { context, ink in
            for side in [-1.0, 1.0] { leg(context, ink, side: side) }
            spire(context, ink)
            platforms(context, ink)
        }

        static func leg(_ context: GraphicsContext, _ ink: NativeCountryInk, side: Double) {
            let axis = 152.0, iron = side < 0 ? ink.westernEuropeBrown : ink.westernEuropeTar
            let lower: [(Double, Double, Double)] = [
                (115, 13.4, 21.6), (108.6, 11.8, 18.6), (102, 9.6, 15.4), (95.6, 7.6, 12.6),
            ]
            let upper: [(Double, Double, Double)] = [(93, 6, 11.4), (87.4, 5, 9.6), (81.6, 4, 8.2), (76, 2.8, 7)]
            for nodes in [lower, upper] {
                let outer = nodes.map { (axis + side * $0.2, $0.0) },
                    inner = nodes.reversed().map { (axis + side * $0.1, $0.0) }
                context.westernEuropeShape(iron, outer + inner)
                for index in 0..<3 {
                    let low = nodes[index], high = nodes[index + 1]
                    context.westernEuropeLine(
                        ink.westernEuropeSand, 0.8, [(axis + side * low.1, low.0), (axis + side * high.2, high.0)])
                    context.westernEuropeLine(
                        ink.westernEuropeSand, 0.8, [(axis + side * low.2, low.0), (axis + side * high.1, high.0)])
                }
            }
            context.westernEuropeShapes([
                (
                    ink.haze,
                    [
                        (axis + side * 11.6, 118), (axis + side * 12.6, 113.6), (axis + side * 22.4, 113.6),
                        (axis + side * 23.4, 118),
                    ]
                )
            ])
            var arch = Path()
            arch.move(to: CGPoint(x: axis + side * 13, y: 111))
            arch.addQuadCurve(to: CGPoint(x: axis, y: 98.4), control: CGPoint(x: axis + side * 9.4, y: 98.6))
            context.stroke(arch, with: .color(iron), lineWidth: 2.2)
        }

        static func spire(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            let axis = 152.0
            let nodes: [(Double, Double)] = [
                (75, 6.4), (67, 5.2), (59.6, 4.4), (52.6, 3.8), (46, 3.3), (39.6, 2.9), (33.4, 2.6), (27.4, 2.3),
            ]
            for (side, iron) in [(-1.0, ink.westernEuropeBrown), (1.0, ink.westernEuropeTar)] {
                context.westernEuropeShape(iron, nodes.map { (axis + side * $0.1, $0.0) } + [(axis, 27.4), (axis, 75)])
            }
            for index in 0..<7 {
                let low = nodes[index], high = nodes[index + 1]
                for side in [-1.0, 1.0] {
                    context.westernEuropeLine(
                        ink.westernEuropeSand, 0.7, [(axis + side * low.1, low.0), (axis - side * high.1, high.0)])
                }
            }
        }
    }
#endif
