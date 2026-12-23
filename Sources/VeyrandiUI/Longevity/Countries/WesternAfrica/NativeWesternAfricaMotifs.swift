#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var westAfricaClay: Color { roof.mix(with: pale, by: 0.3) }
        var westAfricaClayShade: Color { roof.mix(with: deep, by: 0.2) }
        var westAfricaThatch: Color { accent.mix(with: mid, by: 0.45) }
        var westAfricaThatchShade: Color { accent.mix(with: deep, by: 0.5) }
        var westAfricaForest: Color { leaf.mix(with: deep, by: 0.45) }
        var westAfricaMeadow: Color { leaf.mix(with: pale, by: 0.35) }
    }

    extension Path {
        static func westAfricaCurve(_ points: [(Double, Double)], closed: Bool = true) -> Path {
            let count = points.count
            func point(_ index: Int) -> (Double, Double) {
                closed ? points[(index + count) % count] : points[min(max(index, 0), count - 1)]
            }
            return Path {
                $0.move(to: CGPoint(x: points[0].0, y: points[0].1))
                for index in 0..<(closed ? count : count - 1) {
                    let before = point(index - 1), start = point(index), end = point(index + 1)
                    let after = point(index + 2)
                    $0.addCurve(
                        to: CGPoint(x: end.0, y: end.1),
                        control1: CGPoint(x: start.0 + (end.0 - before.0) / 6, y: start.1 + (end.1 - before.1) / 6),
                        control2: CGPoint(x: end.0 - (after.0 - start.0) / 6, y: end.1 - (after.1 - start.1) / 6))
                }
                if closed { $0.closeSubpath() }
            }
        }
    }

    extension GraphicsContext {
        func westAfricaShape(_ color: Color, _ points: [(Double, Double)]) {
            fill(.polygon(points), with: .color(color))
        }

        func westAfricaCurve(_ color: Color, _ points: [(Double, Double)]) {
            fill(.westAfricaCurve(points), with: .color(color))
        }

        func westAfricaLine(_ color: Color, _ width: Double, _ points: [(Double, Double)]) {
            stroke(
                .westAfricaCurve(points, closed: false), with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func westAfricaOval(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            fill(Path(ellipseIn: CGRect(x: left, y: top, width: width, height: height)), with: .color(color))
        }

        func westAfricaBox(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            fill(.box(left, top, width, height), with: .color(color))
        }

        func westAfricaTeeth(_ color: Color, _ frame: CGRect, count: Int, raised: Bool = true) {
            let step = frame.width / Double(count)
            let base = raised ? frame.maxY : frame.minY, tip = raised ? frame.minY : frame.maxY
            for index in 0..<count {
                let left = frame.minX + step * Double(index)
                westAfricaShape(color, [(left, base), (left + step / 2, tip), (left + step, base)])
            }
        }

        func westAfricaFanPalm(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            let top = base - height, reach = max(height * 0.2, 7)
            westAfricaShape(
                ink.deep,
                [
                    (center - 1.4, base), (center - 1.1, base - height * 0.4), (center - 1.8, base - height * 0.62),
                    (center - 0.9, top), (center + 0.9, top), (center + 1.8, base - height * 0.62),
                    (center + 1.1, base - height * 0.4), (center + 1.4, base),
                ])
            for index in 0..<9 {
                let angle = Double.pi * (1.16 - Double(index) * 0.165)
                let tip = (center + cos(angle) * reach, top - sin(angle) * reach)
                let side = (-sin(angle) * reach * 0.26, -cos(angle) * reach * 0.26)
                let middle = (center + cos(angle) * reach * 0.72, top - sin(angle) * reach * 0.72)
                westAfricaShape(
                    index.isMultiple(of: 2) ? ink.leaf : ink.westAfricaForest,
                    [
                        (center, top), (middle.0 + side.0, middle.1 + side.1), tip,
                        (middle.0 - side.0, middle.1 - side.1),
                    ])
            }
        }

        func westAfricaBanana(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            let crown = base - height * 0.5
            westAfricaShape(
                ink.westAfricaMeadow,
                [(center - 1.8, base), (center - 1, crown), (center + 1, crown), (center + 1.8, base)])
            for (index, leaf) in [
                (-0.52, 0.12), (0.54, 0.08), (-0.46, -0.24), (0.48, -0.28), (-0.2, -0.5), (0.22, -0.52),
            ].enumerated() {
                let tip = (center + leaf.0 * height, crown + leaf.1 * height)
                let lift = height * (0.2 + abs(leaf.0) * 0.12)
                westAfricaCurve(
                    index.isMultiple(of: 2) ? ink.westAfricaMeadow : ink.leaf,
                    [
                        (center, crown), (center + leaf.0 * height * 0.36, crown + leaf.1 * height * 0.6 - lift),
                        (center + leaf.0 * height * 0.84, crown + leaf.1 * height * 0.8 - lift * 0.7), tip,
                        (center + leaf.0 * height * 0.56, crown + leaf.1 * height * 0.6 - lift * 0.24),
                    ])
            }
        }

        func westAfricaLocal(_ left: Double, _ base: Double, scale: Double = 1) -> GraphicsContext {
            var local = self
            local.translateBy(x: left, y: base)
            local.scaleBy(x: scale, y: scale)
            return local
        }

        func westAfricaLegs(
            _ color: Color, _ hips: [(Double, Double, Double)], width: Double, reach: Double, _ travel: Double
        ) {
            for (center, top, phase) in hips {
                let foot = center + reach * sin(travel * 10 * .pi + phase)
                westAfricaShape(
                    color,
                    [
                        (center - width * 0.6, top), (center + width * 0.6, top), (foot + width * 0.42, 0),
                        (foot - width * 0.42, 0),
                    ])
            }
        }
    }
#endif
