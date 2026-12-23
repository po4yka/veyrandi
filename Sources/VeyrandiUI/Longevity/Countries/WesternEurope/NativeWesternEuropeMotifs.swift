#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var westernEuropeBrown: Color { accent.mix(with: deep, by: 0.45) }
        var westernEuropeTar: Color { accent.mix(with: deep, by: 0.72) }
        var westernEuropeSand: Color { pale.mix(with: accent, by: 0.28) }
        var westernEuropeMeadow: Color { leaf.mix(with: pale, by: 0.3) }
        var westernEuropeForest: Color { leaf.mix(with: deep, by: 0.38) }
        var westernEuropeBrick: Color { roof.mix(with: deep, by: 0.28) }
        var westernEuropeGranite: Color { roof.mix(with: stone, by: 0.55) }
        var westernEuropeCopper: Color { leaf.mix(with: pale, by: 0.45) }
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

        static func westernEuropeArch(_ frame: CGRect) -> Path {
            let radius = frame.width / 2
            return Path { path in
                path.move(to: CGPoint(x: frame.minX, y: frame.maxY))
                path.addLine(to: CGPoint(x: frame.minX, y: frame.minY + radius))
                path.addArc(
                    center: CGPoint(x: frame.midX, y: frame.minY + radius), radius: radius, startAngle: .degrees(180),
                    endAngle: .degrees(360), clockwise: false)
                path.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY))
                path.closeSubpath()
            }
        }

        static func westernEuropeDome(_ frame: CGRect) -> Path {
            Path { path in
                path.move(to: CGPoint(x: frame.minX, y: frame.maxY))
                path.addCurve(
                    to: CGPoint(x: frame.midX, y: frame.minY),
                    control1: CGPoint(x: frame.minX, y: frame.maxY - frame.height * 0.58),
                    control2: CGPoint(x: frame.midX - frame.width * 0.26, y: frame.minY))
                path.addCurve(
                    to: CGPoint(x: frame.maxX, y: frame.maxY),
                    control1: CGPoint(x: frame.midX + frame.width * 0.26, y: frame.minY),
                    control2: CGPoint(x: frame.maxX, y: frame.maxY - frame.height * 0.58))
                path.closeSubpath()
            }
        }

        static func westernEuropeLancet(_ frame: CGRect) -> Path {
            let spring = frame.minY + frame.width * 0.86, crown = CGPoint(x: frame.midX, y: frame.minY)
            return Path { path in
                path.move(to: CGPoint(x: frame.minX, y: frame.maxY))
                path.addLine(to: CGPoint(x: frame.minX, y: spring))
                path.addQuadCurve(to: crown, control: CGPoint(x: frame.minX, y: frame.minY + frame.width * 0.34))
                path.addQuadCurve(
                    to: CGPoint(x: frame.maxX, y: spring),
                    control: CGPoint(x: frame.maxX, y: frame.minY + frame.width * 0.34))
                path.addLine(to: CGPoint(x: frame.maxX, y: frame.maxY))
                path.closeSubpath()
            }
        }
    }

    extension GraphicsContext {
        func westernEuropeScaled(_ factor: Double, about point: CGPoint) -> GraphicsContext {
            var copy = self
            copy.translateBy(x: point.x, y: point.y)
            copy.scaleBy(x: factor, y: factor)
            copy.translateBy(x: -point.x, y: -point.y)
            return copy
        }

        func westernEuropeBoxes(_ color: Color, _ frames: [CGRect]) {
            for frame in frames { fill(Path(frame), with: .color(color)) }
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

        func westernEuropeShape(_ color: Color, _ points: [(Double, Double)]) {
            fill(.polygon(points), with: .color(color))
        }

        func westernEuropeShapes(_ shapes: [(Color, [(Double, Double)])]) {
            for (color, points) in shapes { westernEuropeShape(color, points) }
        }

        func westernEuropeCurve(_ color: Color, _ points: [(Double, Double)]) {
            fill(.westernEuropeCurve(points), with: .color(color))
        }

        func westernEuropeBars(_ color: Color, _ bars: [[Double]]) {
            for bar in bars { fill(.box(bar[0], bar[1], bar[2], bar[3]), with: .color(color)) }
        }

        func westernEuropeArches(_ color: Color, _ bars: [[Double]]) {
            for bar in bars {
                fill(
                    .westernEuropeArch(CGRect(x: bar[0], y: bar[1], width: bar[2], height: bar[3])), with: .color(color)
                )
            }
        }

        func westernEuropeLancets(_ color: Color, _ bars: [[Double]]) {
            for bar in bars {
                fill(
                    .westernEuropeLancet(CGRect(x: bar[0], y: bar[1], width: bar[2], height: bar[3])),
                    with: .color(color))
            }
        }

        func westernEuropeArcade(_ color: Color, _ frame: CGRect, count: Int, share: Double = 0.62) {
            let step = frame.width / Double(count)
            for index in 0..<count {
                let left = frame.minX + step * (Double(index) + (1 - share) / 2)
                westernEuropeArches(color, [[left, frame.minY, step * share, frame.height]])
            }
        }

        func westernEuropeLine(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            var line = Path()
            line.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            stroke(line, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func westernEuropePierced(_ color: Color, _ body: Path, holes: [Path]) {
            var mask = body
            for hole in holes { mask.addPath(hole) }
            fill(mask, with: .color(color), style: FillStyle(eoFill: true))
        }

        func westernEuropeDiscs(_ color: Color, _ discs: [[Double]]) {
            for disc in discs { self.disc(CGPoint(x: disc[0], y: disc[1]), disc[2], color) }
        }

        func westernEuropeDome(_ frame: CGRect, light: Color, shade: Color, ribs: Int = 0) {
            let shell = Path.westernEuropeDome(frame)
            fill(shell, with: .color(light))
            var side = self
            side.clip(to: shell)
            side.fill(
                Path { path in
                    path.move(to: CGPoint(x: frame.midX, y: frame.minY - 1))
                    path.addQuadCurve(
                        to: CGPoint(x: frame.midX + frame.width * 0.2, y: frame.maxY),
                        control: CGPoint(x: frame.midX + frame.width * 0.22, y: frame.midY))
                    path.addLine(to: CGPoint(x: frame.maxX + 1, y: frame.maxY))
                    path.addLine(to: CGPoint(x: frame.maxX + 1, y: frame.minY - 1))
                }, with: .color(shade))
            for index in 0..<ribs {
                let part = (Double(index) + 0.5) / Double(ribs) * 2 - 1, foot = frame.midX + part * frame.width / 2
                var rib = Path()
                rib.move(to: CGPoint(x: foot, y: frame.maxY))
                rib.addQuadCurve(
                    to: CGPoint(x: frame.midX, y: frame.minY),
                    control: CGPoint(x: foot, y: frame.minY + frame.height * 0.24))
                side.stroke(rib, with: .color(part < 0.2 ? shade : light), lineWidth: 0.8)
            }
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
    }
#endif
