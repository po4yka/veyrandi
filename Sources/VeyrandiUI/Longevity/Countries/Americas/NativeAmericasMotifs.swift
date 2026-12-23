#if os(iOS)
    import SwiftUI

    typealias NativeAmericasPoints = [(Double, Double)]

    extension GraphicsContext {
        func americasShape(_ color: Color, _ points: NativeAmericasPoints) {
            fill(.polygon(points), with: .color(color))
        }

        func americasBox(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            fill(.box(left, top, width, height), with: .color(color))
        }

        func americasOval(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            fill(Path(ellipseIn: CGRect(x: left, y: top, width: width, height: height)), with: .color(color))
        }

        func americasPill(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            fill(
                Capsule().path(in: CGRect(x: left, y: top, width: width, height: height)), with: .color(color))
        }

        func americasBlob(_ color: Color, _ points: NativeAmericasPoints) {
            fill(.americasRound(points), with: .color(color))
        }

        func americasSmooth(_ color: Color, _ points: NativeAmericasPoints) {
            var path = Path.americasFlow(points)
            path.closeSubpath()
            fill(path, with: .color(color))
        }

        func americasLand(_ color: Color, _ points: NativeAmericasPoints, floor: Double = 132) {
            fill(.americasSlope(points, floor: floor), with: .color(color))
        }

        func americasLine(_ color: Color, _ width: Double, _ points: NativeAmericasPoints) {
            stroke(
                Path { $0.addLines(points.map { CGPoint(x: $0.0, y: $0.1) }) }, with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func americasBend(_ color: Color, _ width: Double, _ points: NativeAmericasPoints) {
            stroke(
                .americasFlow(points), with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func americasPlaced(_ place: CGPoint, scale: Double = 1, turn: Double = 0) -> GraphicsContext {
            var local = self
            local.translateBy(x: place.x, y: place.y)
            local.rotate(by: .degrees(turn))
            local.scaleBy(x: scale, y: scale)
            return local
        }

        func americasCanopy(_ color: Color, _ crowns: [(Double, Double, Double)], floor: Double) {
            for (center, top, width) in crowns {
                americasOval(color, center - width / 2, top, width, width * 0.8)
                americasBox(color, center - width / 2, top + width * 0.4, width, max(floor - top - width * 0.4, 0))
            }
        }

        func americasRipples(_ color: Color, _ ripples: [(Double, Double, Double)]) {
            for (left, top, width) in ripples { americasBox(color, left, top, width, 0.9) }
        }
    }

    extension Path {
        static func americasRound(_ points: NativeAmericasPoints) -> Path {
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }
            return Path { path in
                guard let last = spots.last, let first = spots.first else { return }
                path.move(to: last.americasMiddle(first))
                for (index, spot) in spots.enumerated() {
                    path.addQuadCurve(to: spot.americasMiddle(spots[(index + 1) % spots.count]), control: spot)
                }
                path.closeSubpath()
            }
        }

        static func americasFlow(_ points: NativeAmericasPoints) -> Path {
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }
            return Path { path in
                guard let first = spots.first, let last = spots.last, spots.count > 2 else { return }
                path.move(to: first)
                for index in 1..<(spots.count - 1) {
                    let end = index == spots.count - 2 ? last : spots[index].americasMiddle(spots[index + 1])
                    path.addQuadCurve(to: end, control: spots[index])
                }
            }
        }

        static func americasSlope(_ points: NativeAmericasPoints, floor: Double) -> Path {
            var path = americasFlow(points)
            guard let first = points.first, let last = points.last else { return path }
            path.addLine(to: CGPoint(x: last.0, y: floor))
            path.addLine(to: CGPoint(x: first.0, y: floor))
            path.closeSubpath()
            return path
        }
    }

    extension CGPoint {
        fileprivate func americasMiddle(_ other: CGPoint) -> CGPoint {
            CGPoint(x: (x + other.x) / 2, y: (y + other.y) / 2)
        }
    }
#endif
