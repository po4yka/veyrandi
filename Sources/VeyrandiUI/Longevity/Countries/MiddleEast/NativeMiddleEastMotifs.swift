#if os(iOS)
    import SwiftUI

    typealias NativeMiddleEastShape = (Color, [(Double, Double)])

    extension Path {
        static func middleEastSmooth(_ points: [(Double, Double)], closed: Bool = true) -> Path {
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }, count = spots.count
            return Path { path in
                path.move(to: spots[0])
                for index in 0..<(closed ? count : count - 1) {
                    let start = spots[index], end = spots[(index + 1) % count]
                    let before = closed ? spots[(index + count - 1) % count] : spots[max(index - 1, 0)]
                    let after = closed ? spots[(index + 2) % count] : spots[min(index + 2, count - 1)]
                    path.addCurve(
                        to: end,
                        control1: CGPoint(
                            x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                        control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6))
                }
                if closed { path.closeSubpath() }
            }
        }

        static func middleEastArch(_ frame: SIMD4<Double>, rise: Double) -> Path {
            let left = frame.x, right = frame.x + frame.z, middle = frame.x + frame.z / 2
            let bottom = frame.y + frame.w, spring = frame.y + rise
            return Path { path in
                path.move(to: CGPoint(x: left, y: bottom))
                path.addLine(to: CGPoint(x: left, y: spring))
                path.addCurve(
                    to: CGPoint(x: middle, y: frame.y), control1: CGPoint(x: left, y: spring - rise * 0.55),
                    control2: CGPoint(x: left + frame.z * 0.24, y: frame.y + rise * 0.12))
                path.addCurve(
                    to: CGPoint(x: right, y: spring),
                    control1: CGPoint(x: right - frame.z * 0.24, y: frame.y + rise * 0.12),
                    control2: CGPoint(x: right, y: spring - rise * 0.55))
                path.addLine(to: CGPoint(x: right, y: bottom))
                path.closeSubpath()
            }
        }
    }

    extension GraphicsContext {
        func middleEastPaint(_ shapes: [NativeMiddleEastShape]) {
            for (color, points) in shapes { fill(.polygon(points), with: .color(color)) }
        }

        func middleEastMold(_ shapes: [NativeMiddleEastShape]) {
            for (color, points) in shapes { fill(.middleEastSmooth(points), with: .color(color)) }
        }

        func middleEastLine(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            stroke(
                .middleEastSmooth(points, closed: false), with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func middleEastBoxes(_ color: Color, _ frames: [SIMD4<Double>]) {
            for frame in frames { fill(.box(frame.x, frame.y, frame.z, frame.w), with: .color(color)) }
        }

        func middleEastDome(_ base: CGPoint, width: Double, height: Double, _ light: Color, _ shade: Color) {
            let half = width / 2
            let shell = Path { path in
                path.move(to: CGPoint(x: base.x - half, y: base.y))
                path.addCurve(
                    to: CGPoint(x: base.x, y: base.y - height),
                    control1: CGPoint(x: base.x - width * 0.56, y: base.y - height * 0.62),
                    control2: CGPoint(x: base.x - width * 0.24, y: base.y - height * 0.88))
                path.addCurve(
                    to: CGPoint(x: base.x + half, y: base.y),
                    control1: CGPoint(x: base.x + width * 0.24, y: base.y - height * 0.88),
                    control2: CGPoint(x: base.x + width * 0.56, y: base.y - height * 0.62))
                path.closeSubpath()
            }
            fill(shell, with: .color(light))
            fill(shell.subtracting(shell.offsetBy(dx: -width * 0.3, dy: height * 0.06)), with: .color(shade))
        }

        func middleEastArches(_ color: Color, _ frame: SIMD4<Double>, count: Int, rise: Double = 0.62) {
            let step = frame.z / Double(count), width = step * 0.6
            for index in 0..<count {
                let left = frame.x + step * (Double(index) + 0.2)
                fill(.middleEastArch([left, frame.y, width, frame.w], rise: width * rise), with: .color(color))
            }
        }

        func middleEastMerlons(_ color: Color, from left: Double, to right: Double, top: Double, step: Double = 4.4) {
            let count = max(Int((right - left) / step), 1), pitch = (right - left) / Double(count)
            for index in 0..<count {
                fill(.box(left + pitch * (Double(index) + 0.2), top - 2.6, pitch * 0.6, 3), with: .color(color))
            }
        }

        func middleEastPlaced(_ left: Double, _ base: Double, scale: Double = 1) -> GraphicsContext {
            var place = self
            place.translateBy(x: left, y: base)
            place.scaleBy(x: scale, y: scale)
            return place
        }

        func middleEastLegs(
            _ color: Color, _ width: Double, _ hips: [(Double, Double)], stride: Double, reach: Double
        ) {
            for (index, hip) in hips.enumerated() {
                let phase = stride + Double(index) * .pi, swing = sin(phase) * reach
                let foot = CGPoint(x: hip.0 + swing, y: -max(0, cos(phase)) * reach * 0.4)
                let knee = CGPoint(x: hip.0 + swing * 0.3 + reach * 0.18, y: hip.1 * 0.48)
                var leg = Path()
                leg.move(to: CGPoint(x: hip.0, y: hip.1))
                leg.addLine(to: knee)
                leg.addLine(to: foot)
                stroke(
                    leg, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
        }

        func middleEastShrub(_ center: Double, base: Double, width: Double, _ color: Color) {
            middleEastMold([
                (
                    color,
                    [
                        (center - width * 0.5, base), (center - width * 0.42, base - width * 0.34),
                        (center - width * 0.12, base - width * 0.52), (center + width * 0.22, base - width * 0.44),
                        (center + width * 0.5, base - width * 0.2), (center + width * 0.5, base),
                    ]
                )
            ])
        }
    }
#endif
