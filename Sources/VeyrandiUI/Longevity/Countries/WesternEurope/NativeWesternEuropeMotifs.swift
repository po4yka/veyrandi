#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var westernEuropeBrown: Color { accent.mix(with: deep, by: 0.45) }
        var westernEuropeTar: Color { accent.mix(with: deep, by: 0.72) }
        var westernEuropeSand: Color { pale.mix(with: accent, by: 0.28) }
        var westernEuropeMeadow: Color { leaf.mix(with: pale, by: 0.3) }
    }

    extension Path {
        static func westernEuropeCurve(_ points: [(Double, Double)]) -> Path {
            let nodes = points.map { CGPoint(x: $0.0, y: $0.1) }, count = nodes.count
            return Path { path in
                path.move(to: nodes[0])
                for index in 0..<count {
                    let before = nodes[(index + count - 1) % count], start = nodes[index]
                    let end = nodes[(index + 1) % count], after = nodes[(index + 2) % count]
                    path.addCurve(
                        to: end,
                        control1: CGPoint(x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                        control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6))
                }
                path.closeSubpath()
            }
        }
    }

    extension GraphicsContext {
        func westernEuropeShape(_ color: Color, _ points: [(Double, Double)]) {
            fill(.polygon(points), with: .color(color))
        }

        func westernEuropeCurve(_ color: Color, _ points: [(Double, Double)]) {
            fill(.westernEuropeCurve(points), with: .color(color))
        }

        func westernEuropeBoxes(_ color: Color, _ frames: [CGRect]) {
            for frame in frames { fill(Path(frame), with: .color(color)) }
        }

        func westernEuropeLine(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            var line = Path()
            line.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            stroke(line, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func westernEuropePlate(_ frame: CGRect, cut: Double, _ color: Color) {
            westernEuropeShape(
                color,
                [
                    (frame.minX + cut, frame.minY), (frame.maxX - cut, frame.minY), (frame.maxX, frame.minY + cut),
                    (frame.maxX, frame.maxY - cut), (frame.maxX - cut, frame.maxY), (frame.minX + cut, frame.maxY),
                    (frame.minX, frame.maxY - cut), (frame.minX, frame.minY + cut),
                ])
        }

        func westernEuropeTower(_ frame: CGRect, light: Color, shade: Color) {
            fill(Path(frame), with: .color(light))
            fill(
                .box(frame.maxX - frame.width * 0.38, frame.minY, frame.width * 0.38, frame.height), with: .color(shade)
            )
        }

        func westernEuropeBattlement(_ frame: CGRect, count: Int, _ color: Color) {
            let step = frame.width / (Double(count) * 2 - 1)
            for index in 0..<count {
                fill(
                    .box(frame.minX + Double(index) * step * 2, frame.minY, step, frame.height), with: .color(color))
            }
        }

        func westernEuropeWaves(_ color: Color, _ places: [CGPoint], width: Double = 14) {
            for place in places { fill(.box(place.x, place.y, width, 0.9), with: .color(color)) }
        }

        func westernEuropeLegs(_ color: Color, _ places: [Double], from top: Double, width: Double, swing: Double) {
            for (index, place) in places.enumerated() {
                let turn = index % 2 == 0 ? swing : -swing, reach = -top
                westernEuropeLine(
                    color, width,
                    [
                        (place, top), (place + turn * reach * 0.2 + 0.4, top * 0.5),
                        (place + turn * reach * 0.34, -width / 2 - max(0, turn) * 1.2),
                    ])
            }
        }
    }
#endif
