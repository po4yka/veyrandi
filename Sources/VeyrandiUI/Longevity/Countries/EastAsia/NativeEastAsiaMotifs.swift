#if os(iOS)
    import SwiftUI

    extension Path {
        static func eastAsiaLand(_ points: [(Double, Double)], floor: Double = 132) -> Path {
            Path { path in
                guard points.count > 2 else { return }
                let line = points.map { CGPoint(x: $0.0, y: $0.1) }
                path.move(to: CGPoint(x: line[0].x, y: floor))
                path.addLine(to: line[0])
                for index in 1..<(line.count - 1) {
                    let turn = line[index], next = line[index + 1]
                    let middle = CGPoint(x: (turn.x + next.x) / 2, y: (turn.y + next.y) / 2)
                    path.addQuadCurve(to: index == line.count - 2 ? next : middle, control: turn)
                }
                path.addLine(to: CGPoint(x: line[line.count - 1].x, y: floor))
                path.closeSubpath()
            }
        }

        static func eastAsiaTurned(_ center: Double, _ profile: [(Double, Double)]) -> Path {
            .polygon(
                profile.map { (center + $0.0, $0.1) } + profile.reversed().map { (center - $0.0, $0.1) })
        }

        static func eastAsiaShade(_ center: Double, _ profile: [(Double, Double)], from share: Double = 0.2) -> Path {
            .polygon(
                profile.map { (center + $0.0, $0.1) }
                    + profile.reversed().map { (center + $0.0 * share, $0.1) })
        }

        static func eastAsiaRoof(
            _ center: Double, _ base: Double, height: Double, eave: Double, ridge: Double
        ) -> Path {
            Path { path in
                let lift = height * 0.3, bend = ridge + (eave - ridge) * 0.42
                path.move(to: CGPoint(x: center - eave, y: base - lift))
                path.addQuadCurve(
                    to: CGPoint(x: center - ridge, y: base - height),
                    control: CGPoint(x: center - bend, y: base - height * 0.3))
                path.addLine(to: CGPoint(x: center + ridge, y: base - height))
                path.addQuadCurve(
                    to: CGPoint(x: center + eave, y: base - lift),
                    control: CGPoint(x: center + bend, y: base - height * 0.3))
                path.addQuadCurve(
                    to: CGPoint(x: center + eave * 0.6, y: base), control: CGPoint(x: center + eave * 0.86, y: base))
                path.addLine(to: CGPoint(x: center - eave * 0.6, y: base))
                path.addQuadCurve(
                    to: CGPoint(x: center - eave, y: base - lift), control: CGPoint(x: center - eave * 0.86, y: base))
                path.closeSubpath()
            }
        }

        static func eastAsiaOval(_ centerX: Double, _ centerY: Double, _ width: Double, _ height: Double) -> Path {
            Path(ellipseIn: CGRect(x: centerX - width / 2, y: centerY - height / 2, width: width, height: height))
        }

        static func eastAsiaArch(_ left: Double, _ top: Double, _ width: Double, _ height: Double) -> Path {
            var opening = Path()
            opening.move(to: CGPoint(x: left, y: top + height))
            opening.addLine(to: CGPoint(x: left, y: top + width / 2))
            opening.addArc(
                center: CGPoint(x: left + width / 2, y: top + width / 2), radius: width / 2,
                startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false)
            opening.addLine(to: CGPoint(x: left + width, y: top + height))
            opening.closeSubpath()
            return opening
        }
    }

    extension CGPoint {
        func eastAsiaProfile(_ shares: [(Double, Double)], width: Double, height: Double) -> [(Double, Double)] {
            shares.map { (Double($0.0 * width), Double(y - $0.1 * height)) }
        }
    }

    extension GraphicsContext {
        func eastAsiaFill(_ color: Color, _ paths: Path...) {
            for path in paths { fill(path, with: .color(color)) }
        }

        func eastAsiaLine(_ color: Color, _ points: [(Double, Double)], width: Double = 1) {
            var line = Path()
            line.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            stroke(line, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func eastAsiaParasol(_ center: Double, top: Double, height: Double, _ color: Color) {
            fill(
                .eastAsiaTurned(
                    center,
                    [
                        (0.6, top), (0.7, top + height * 0.3), (1.6, top + height * 0.42), (3.2, top + height * 0.86),
                        (0.9, top + height * 0.86), (0.9, top + height),
                    ]), with: .color(color))
            disc(CGPoint(x: center, y: top + 0.8), 1.2, color)
        }

        func eastAsiaBush(_ center: Double, base: Double, width: Double, _ color: Color) {
            for (shift, drop, share) in [(-0.28, 0.2, 0.5), (0.26, 0.22, 0.52), (0.0, 0.32, 0.66)] {
                let size = width * share
                fill(
                    .eastAsiaOval(center + width * shift, base - width * drop, size, size * 0.92), with: .color(color))
            }
        }

        func eastAsiaPine(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            eastAsiaLine(
                ink.deep,
                [
                    (center, base), (center + height * 0.06, base - height * 0.4),
                    (center - height * 0.04, base - height * 0.86),
                ], width: max(height * 0.07, 1))
            for (shift, lift, share) in [
                (-0.2, 0.5, 0.56), (0.22, 0.62, 0.52), (-0.12, 0.78, 0.5), (0.02, 0.94, 0.42),
            ] {
                fill(
                    .eastAsiaOval(center + height * shift, base - height * lift, height * share, height * 0.18),
                    with: .color(ink.leaf))
            }
        }
    }
#endif
