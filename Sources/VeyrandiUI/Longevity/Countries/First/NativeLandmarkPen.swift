#if os(iOS)
    import SwiftUI

    struct NativeLandmarkPen {
        var context: GraphicsContext

        func box(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            context.fill(.box(left, top, width, height), with: .color(color))
        }

        func boxes(_ color: Color, _ frames: [[Double]]) {
            for frame in frames { box(color, frame[0], frame[1], frame[2], frame[3]) }
        }

        func oval(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            context.fill(Path(ellipseIn: CGRect(x: left, y: top, width: width, height: height)), with: .color(color))
        }

        func shape(_ color: Color, _ points: [(Double, Double)]) {
            context.fill(.polygon(points), with: .color(color))
        }

        func curve(_ color: Color, _ points: [(Double, Double)]) {
            context.fill(Self.rounded(points), with: .color(color))
        }

        func line(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            var path = Path()
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            context.stroke(
                path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func shaded(_ path: Path, _ light: Color, _ dark: Color, from edge: Double) {
            context.fill(path, with: .color(light))
            var side = context
            side.clip(to: path)
            side.fill(.box(edge, -200, 400, 600), with: .color(dark))
        }

        func arch(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            var opening = Path.box(left, top + width / 2, width, height - width / 2)
            opening.addEllipse(in: CGRect(x: left, y: top, width: width, height: width))
            context.fill(opening, with: .color(color))
        }

        func dome(_ center: Double, _ base: Double, _ size: CGSize, _ light: Color, _ dark: Color) {
            let half = size.width / 2, top = base - size.height
            let shell = Path { path in
                path.move(to: CGPoint(x: center - half, y: base))
                path.addCurve(
                    to: CGPoint(x: center, y: top),
                    control1: CGPoint(x: center - half * 1.04, y: base - size.height * 0.6),
                    control2: CGPoint(x: center - half * 0.52, y: base - size.height * 0.94))
                path.addCurve(
                    to: CGPoint(x: center + half, y: base),
                    control1: CGPoint(x: center + half * 0.52, y: base - size.height * 0.94),
                    control2: CGPoint(x: center + half * 1.04, y: base - size.height * 0.6))
                path.closeSubpath()
            }
            shaded(shell, light, dark, from: center + half * 0.32)
        }

        func moved(_ across: Double, _ down: Double, scale: Double = 1, turn: Double = 0) -> NativeLandmarkPen {
            var pen = self
            pen.context.translateBy(x: across, y: down)
            pen.context.rotate(by: .degrees(turn))
            pen.context.scaleBy(x: scale, y: scale)
            return pen
        }

        func mirrored(at center: Double) -> NativeLandmarkPen {
            var pen = self
            pen.context.translateBy(x: center * 2, y: 0)
            pen.context.scaleBy(x: -1, y: 1)
            return pen
        }

        static func rounded(_ points: [(Double, Double)]) -> Path {
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }, count = spots.count
            var path = Path()
            path.move(to: spots[0])
            for index in 0..<count {
                let before = spots[(index + count - 1) % count], start = spots[index]
                let end = spots[(index + 1) % count], after = spots[(index + 2) % count]
                path.addCurve(
                    to: end,
                    control1: CGPoint(x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                    control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6))
            }
            path.closeSubpath()
            return path
        }

        func foliage(_ center: Double, _ base: Double, _ height: Double, _ ink: NativeCountryInk) {
            let half = height * 0.3, top = base - height
            box(ink.deep, center - 0.9, base - height * 0.34, 1.8, height * 0.34)
            let crown = Self.rounded([
                (center - half, top + height * 0.46), (center - half * 0.7, top + height * 0.16),
                (center, top), (center + half * 0.8, top + height * 0.18), (center + half, top + height * 0.5),
                (center + half * 0.6, top + height * 0.74), (center - half * 0.55, top + height * 0.75),
            ])
            shaded(crown, ink.leaf, ink.leaf.mix(with: ink.deep, by: 0.34), from: center + half * 0.2)
        }

        func cypress(_ center: Double, _ base: Double, _ height: Double, _ ink: NativeCountryInk) {
            let half = height * 0.12
            let crown = Self.rounded([
                (center, base - height), (center + half, base - height * 0.42), (center + half * 0.7, base),
                (center - half * 0.7, base), (center - half, base - height * 0.42),
            ])
            shaded(crown, ink.leaf, ink.leaf.mix(with: ink.deep, by: 0.34), from: center + half * 0.15)
        }
    }
#endif
