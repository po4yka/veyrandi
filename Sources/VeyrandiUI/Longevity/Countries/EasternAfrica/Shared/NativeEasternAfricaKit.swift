#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var easternAfricaStraw: Color { accent.mix(with: pale, by: 0.42) }
        var easternAfricaClay: Color { roof.mix(with: pale, by: 0.3) }
        var easternAfricaBush: Color { leaf.mix(with: deep, by: 0.3) }
    }

    extension Path {
        static func easternAfricaCurve(_ points: [(Double, Double)]) -> Path {
            let spots = points.map { CGPoint(x: $0.0, y: $0.1) }, count = spots.count
            return Path { outline in
                outline.move(to: spots[0])
                for index in 0..<count {
                    let before = spots[(index + count - 1) % count], start = spots[index]
                    let end = spots[(index + 1) % count], after = spots[(index + 2) % count]
                    outline.addCurve(
                        to: end,
                        control1: CGPoint(x: start.x + (end.x - before.x) / 6, y: start.y + (end.y - before.y) / 6),
                        control2: CGPoint(x: end.x - (after.x - start.x) / 6, y: end.y - (after.y - start.y) / 6))
                }
                outline.closeSubpath()
            }
        }

        static func easternAfricaCone(
            _ span: ClosedRange<Double>, _ crest: ClosedRange<Double>, top: Double, base: Double = 132
        ) -> Path {
            let left = crest.lowerBound - span.lowerBound, right = span.upperBound - crest.upperBound
            let bend = top + (base - top) * 0.6
            return Path {
                $0.move(to: CGPoint(x: span.lowerBound, y: base))
                $0.addQuadCurve(
                    to: CGPoint(x: crest.lowerBound, y: top),
                    control: CGPoint(x: crest.lowerBound - left * 0.34, y: bend))
                $0.addQuadCurve(
                    to: CGPoint(x: crest.upperBound, y: top),
                    control: CGPoint(x: (crest.lowerBound + crest.upperBound) / 2, y: top - 2))
                $0.addQuadCurve(
                    to: CGPoint(x: span.upperBound, y: base),
                    control: CGPoint(x: crest.upperBound + right * 0.34, y: bend))
                $0.closeSubpath()
            }
        }

        static func easternAfricaArch(_ left: Double, _ top: Double, _ width: Double, _ height: Double) -> Path {
            var opening = Path.box(left, top + width / 2, width, height - width / 2)
            opening.addEllipse(in: CGRect(x: left, y: top, width: width, height: width))
            return opening
        }

        static func easternAfricaLancet(_ left: Double, _ top: Double, _ width: Double, _ height: Double) -> Path {
            let spring = top + min(width * 0.95, height * 0.6), middle = left + width / 2
            return Path {
                $0.move(to: CGPoint(x: left, y: top + height))
                $0.addLine(to: CGPoint(x: left, y: spring))
                $0.addQuadCurve(to: CGPoint(x: middle, y: top), control: CGPoint(x: left + width * 0.06, y: top + 0.4))
                $0.addQuadCurve(
                    to: CGPoint(x: left + width, y: spring), control: CGPoint(x: left + width * 0.94, y: top + 0.4))
                $0.addLine(to: CGPoint(x: left + width, y: top + height))
                $0.closeSubpath()
            }
        }

        static func easternAfricaMerlons(_ left: Double, _ top: Double, width: Double, count: Int) -> Path {
            let step = width / (Double(count) - 0.45)
            return (0..<count).reduce(into: Path()) {
                $0.addRect(CGRect(x: left + step * Double($1), y: top, width: step * 0.55, height: 2.6))
            }
        }

        static func easternAfricaDome(_ center: Double, base: Double, width: Double, height: Double) -> Path {
            Path {
                $0.move(to: CGPoint(x: center - width / 2, y: base))
                $0.addCurve(
                    to: CGPoint(x: center, y: base - height),
                    control1: CGPoint(x: center - width * 0.52, y: base - height * 0.6),
                    control2: CGPoint(x: center - width * 0.3, y: base - height))
                $0.addCurve(
                    to: CGPoint(x: center + width / 2, y: base),
                    control1: CGPoint(x: center + width * 0.3, y: base - height),
                    control2: CGPoint(x: center + width * 0.52, y: base - height * 0.6))
                $0.closeSubpath()
            }
        }
    }

    extension GraphicsContext {
        func easternAfricaPlaced(_ left: Double, _ base: Double, scale: Double = 1) -> GraphicsContext {
            var copy = self
            copy.translateBy(x: left, y: base)
            copy.scaleBy(x: scale, y: abs(scale))
            return copy
        }

        func easternAfricaShade(_ shape: Path, _ light: Color, from edge: Double, _ dark: Color) {
            fill(shape, with: .color(light))
            fill(shape.intersection(.box(edge, -200, 400, 600)), with: .color(dark))
        }

        func easternAfricaLine(_ points: [(Double, Double)], _ width: Double, _ color: Color) {
            var line = Path()
            line.addLines(points.map { CGPoint(x: $0.0, y: $0.1) })
            stroke(line, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }
    }
#endif
