#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var oceaniaThatch: Color { accent.mix(with: mid, by: 0.38) }
        var oceaniaStraw: Color { oceaniaThatch.mix(with: pale, by: 0.35) }
        var oceaniaHusk: Color { accent.mix(with: ridge, by: 0.62) }
        var oceaniaForest: Color { leaf.mix(with: deep, by: 0.32) }
        var oceaniaMeadow: Color { leaf.mix(with: pale, by: 0.25) }
    }

    extension Path {
        static func oceania(_ parts: [[Double]]) -> Path {
            Path { path in
                for (index, part) in parts.enumerated() {
                    let end = CGPoint(x: part[part.count - 2], y: part[part.count - 1])
                    switch part.count {
                    case 4: path.addQuadCurve(to: end, control: CGPoint(x: part[0], y: part[1]))
                    case 6:
                        path.addCurve(
                            to: end, control1: CGPoint(x: part[0], y: part[1]),
                            control2: CGPoint(x: part[2], y: part[3]))
                    default: if index == 0 { path.move(to: end) } else { path.addLine(to: end) }
                    }
                }
            }
        }
    }

    extension GraphicsContext {
        func oceania(_ color: Color, _ parts: [Double]...) {
            fill(.oceania(parts), with: .color(color))
        }

        func oceaniaLine(_ color: Color, _ width: Double, _ parts: [Double]...) {
            stroke(
                .oceania(parts), with: .color(color),
                style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
        }

        func oceaniaOval(_ color: Color, _ left: Double, _ top: Double, _ size: (Double, Double)) {
            fill(Path(ellipseIn: CGRect(x: left, y: top, width: size.0, height: size.1)), with: .color(color))
        }

        func oceaniaPill(_ color: Color, _ left: Double, _ top: Double, _ size: (Double, Double)) {
            fill(Capsule().path(in: CGRect(x: left, y: top, width: size.0, height: size.1)), with: .color(color))
        }

        func oceaniaWaves(_ ink: NativeCountryInk, _ places: [Double]...) {
            for place in places {
                fill(.box(place[0], place[1], place[2], 0.9), with: .color(ink.pale))
            }
        }

        func oceaniaPlaced(_ center: CGPoint, turn: Double = 0, scale: Double = 1) -> GraphicsContext {
            var local = self
            local.translateBy(x: center.x, y: center.y)
            local.rotate(by: .radians(turn))
            local.scaleBy(x: scale, y: scale)
            return local
        }

        func oceaniaBush(_ span: ClosedRange<Double>, base: Double, size: Double, _ color: Color) {
            let count = max(Int((span.upperBound - span.lowerBound) / (size * 0.9)), 1)
            let step = (span.upperBound - span.lowerBound) / Double(count)
            for index in 0..<count {
                let lift = size * (index % 3 == 1 ? 1.35 : index % 3 == 2 ? 1.1 : 0.9)
                let left = span.lowerBound + step * Double(index) - size * 0.2
                fill(
                    Path(ellipseIn: CGRect(x: left, y: base - lift, width: step + size * 0.4, height: lift * 1.5)),
                    with: .color(color))
            }
        }

        func oceaniaCanopy(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            fill(.box(center - 1.2, base - height * 0.5, 2.4, height * 0.5), with: .color(ink.deep))
            for (side, lift, share) in [(-0.27, 0.72, 0.42), (0.27, 0.68, 0.44), (0.0, 1.0, 0.56)] {
                let width = height * share
                oceaniaOval(
                    side > 0 ? ink.oceaniaForest : ink.leaf, center + side * height - width / 2,
                    base - height * lift, (width, height * 0.46))
            }
        }

        func oceaniaPandanus(_ center: Double, base: Double, height: Double, _ ink: NativeCountryInk) {
            let fork = base - height * 0.45
            for foot in [-5.0, -2.0, 2.0, 5.0] {
                oceaniaLine(ink.deep, 1, [center, base - height * 0.24], [center + foot, base])
            }
            oceaniaLine(ink.deep, 1.8, [center, base - height * 0.2], [center, fork])
            for (side, lift) in [(-0.28, 0.68), (0.3, 0.74), (0.02, 0.94)] {
                let crown = CGPoint(x: center + side * height, y: base - height * lift)
                oceaniaLine(ink.deep, 1.4, [center, fork], [crown.x, crown.y])
                for ray in 0..<9 {
                    let angle = Double.pi * (0.92 + Double(ray) * 0.145), reach = height * 0.24
                    let tip = CGPoint(x: crown.x + cos(angle) * reach, y: crown.y + sin(angle) * reach)
                    oceania(
                        ink.leaf, [crown.x - 1.3, crown.y + 1], [tip.x, tip.y + reach * 0.12],
                        [crown.x + 1.3, crown.y + 1])
                }
            }
        }
    }
#endif
