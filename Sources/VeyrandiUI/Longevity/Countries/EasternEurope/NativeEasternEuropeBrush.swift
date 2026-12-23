#if os(iOS)
    import SwiftUI

    struct NativeEasternEuropeBrush {
        private var context: GraphicsContext
        let ink: NativeCountryInk

        init(_ context: GraphicsContext, _ ink: NativeCountryInk) {
            self.context = context
            self.ink = ink
        }

        func moved(_ left: Double, _ top: Double, scale: Double = 1, flipped: Bool = false) -> Self {
            var copy = self
            copy.context.translateBy(x: left, y: top)
            copy.context.scaleBy(x: flipped ? -scale : scale, y: scale)
            return copy
        }

        func shade(_ color: Color) -> Color { color.mix(with: ink.deep, by: 0.25) }

        static func arc(_ center: CGPoint, _ radius: CGSize, from start: Double, to end: Double) -> [(Double, Double)] {
            (0...24).map { step in
                let angle = (start + (end - start) * Double(step) / 24) * .pi / 180
                return (center.x + radius.width * cos(angle), center.y - radius.height * sin(angle))
            }
        }

        func shape(_ color: Color, _ points: [(Double, Double)]) {
            context.fill(.polygon(points), with: .color(color))
        }

        func blob(_ color: Color, _ points: [(Double, Double)]) {
            var path = Path()
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }
            for (index, spot) in spots.enumerated() {
                let next = spots[(index + 1) % spots.count], last = spots[(index + spots.count - 1) % spots.count]
                if index == 0 { path.move(to: Self.middle(last, spot)) }
                path.addQuadCurve(to: Self.middle(spot, next), control: spot)
            }
            context.fill(path, with: .color(color))
        }

        func land(_ color: Color, _ points: [(Double, Double)]) {
            var path = Self.flow(points)
            path.addLine(to: CGPoint(x: points[points.count - 1].0, y: 132))
            path.addLine(to: CGPoint(x: points[0].0, y: 132))
            path.closeSubpath()
            context.fill(path, with: .color(color))
        }

        func box(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            context.fill(.box(left, top, width, height), with: .color(color))
        }

        func oval(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            context.fill(
                Path(ellipseIn: CGRect(x: left, y: top, width: width, height: height)), with: .color(color))
        }

        func line(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            var path = Path()
            path.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            context.stroke(
                path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func thread(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            context.stroke(
                Self.flow(points), with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func block(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            box(color, left, top, width, height)
            box(shade(color), left + width * 0.62, top, width * 0.38, height)
        }

        func cone(_ color: Color, _ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            shape(color, [(center - width / 2, base), (center, base - height), (center + width / 2, base)])
            shape(shade(color), [(center + width * 0.12, base), (center, base - height), (center + width / 2, base)])
        }

        func merlons(_ color: Color, _ left: Double, _ top: Double, _ width: Double, count: Int) {
            let step = width / (Double(count) * 2 - 1)
            for index in 0..<count { box(color, left + Double(index) * step * 2, top - 3, step, 3.4) }
        }

        func rampart(_ color: Color, _ start: (Double, Double), _ end: (Double, Double), height: Double) {
            shape(color, [start, end, (end.0, end.1 + height), (start.0, start.1 + height)])
            let count = max(Int((end.0 - start.0) / 6), 1), step = (end.0 - start.0) / Double(count)
            for index in 0..<count {
                let left = start.0 + Double(index) * step + step * 0.2
                let top = start.1 + (end.1 - start.1) * (left - start.0) / (end.0 - start.0)
                box(color, left, top - 2.8, step * 0.55, 4.6)
            }
        }

        func keep(_ frame: CGRect, roof: Color? = nil) {
            context.wall(frame, ink)
            if let roof { cone(roof, frame.midX, frame.minY - 1, frame.width * 0.8, frame.width * 0.5) }
            merlons(ink.pale, frame.minX, frame.minY, frame.width * 0.64, count: 3)
            box(ink.stone, frame.maxX - frame.width * 0.14, frame.minY - 3, frame.width * 0.14, 3.4)
            for (part, drop) in [(0.24, 7.0), (0.46, 16.0)] {
                box(ink.deep, frame.minX + frame.width * part, frame.minY + drop, 2, 5)
            }
        }

        func onion(_ color: Color, _ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            func half(_ side: Double) -> Path {
                var path = Path()
                path.move(to: CGPoint(x: center, y: base))
                path.addLine(to: CGPoint(x: center + side * width * 0.32, y: base))
                path.addCurve(
                    to: CGPoint(x: center + side * width * 0.3, y: base - height * 0.5),
                    control1: CGPoint(x: center + side * width * 0.56, y: base - height * 0.14),
                    control2: CGPoint(x: center + side * width * 0.56, y: base - height * 0.34))
                path.addQuadCurve(
                    to: CGPoint(x: center, y: base - height),
                    control: CGPoint(x: center + side * width * 0.05, y: base - height * 0.66))
                path.closeSubpath()
                return path
            }
            context.fill(half(-1), with: .color(color))
            context.fill(half(1), with: .color(shade(color)))
        }

        private static func middle(_ first: CGPoint, _ second: CGPoint) -> CGPoint {
            CGPoint(x: (first.x + second.x) / 2, y: (first.y + second.y) / 2)
        }

        private static func flow(_ points: [(Double, Double)]) -> Path {
            var path = Path()
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }
            path.move(to: spots[0])
            for index in 1..<spots.count {
                let before = spots[max(index - 2, 0)], start = spots[index - 1]
                let end = spots[index], after = spots[min(index + 1, spots.count - 1)]
                path.addCurve(
                    to: end,
                    control1: CGPoint(x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                    control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6))
            }
            return path
        }
    }
#endif
