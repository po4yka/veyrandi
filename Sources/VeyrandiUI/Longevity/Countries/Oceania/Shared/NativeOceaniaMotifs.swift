#if os(iOS)
    import SwiftUI

    extension NativeCountryInk {
        var oceaniaThatch: Color { accent.mix(with: mid, by: 0.38) }
        var oceaniaStraw: Color { oceaniaThatch.mix(with: pale, by: 0.35) }
        var oceaniaHusk: Color { accent.mix(with: ridge, by: 0.62) }
        var oceaniaReed: Color { accent.mix(with: ridge, by: 0.5) }
        var oceaniaPandan: Color { stone.mix(with: accent, by: 0.24) }
        var oceaniaForest: Color { leaf.mix(with: deep, by: 0.32) }
        var oceaniaMeadow: Color { leaf.mix(with: pale, by: 0.25) }
        var oceaniaSand: Color { pale.mix(with: accent, by: 0.22) }
    }

    extension Double {
        var oceaniaRise: Double { 1 - pow(1 - self, 2.4) }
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

        func oceaniaWaves(_ color: Color, _ places: [Double]...) {
            for place in places {
                let left = place[0], top = place[1], width = place[2]
                oceania(
                    color, [left, top], [left + width * 0.45, top - 1.5, left + width, top],
                    [left + width * 0.45, top + 1.1, left, top])
            }
        }

        func oceaniaWake(_ color: Color, _ span: ClosedRange<Double>, _ level: Double, _ travel: Double) {
            let length = span.upperBound - span.lowerBound
            for index in 0..<4 {
                let slide = (travel * 7 + Double(index) * 0.25).truncatingRemainder(dividingBy: 1)
                let width = length * 0.34 * (1 - slide * 0.6)
                oceaniaWaves(
                    color, [span.upperBound - slide * length * 0.86 - width, level + Double(index % 2) * 2.4, width])
            }
        }

        func oceaniaPlaced(_ center: CGPoint, turn: Double = 0, scale: Double = 1) -> GraphicsContext {
            var local = self
            local.translateBy(x: center.x, y: center.y)
            local.rotate(by: .radians(turn))
            local.scaleBy(x: scale, y: scale)
            return local
        }

        func oceaniaThatched(
            _ roof: Path, _ rows: [Double], across span: ClosedRange<Double>, bend: Double = 0, _ color: Color
        ) {
            var local = self
            local.clip(to: roof)
            let middle = (span.lowerBound + span.upperBound) / 2, half = (span.upperBound - span.lowerBound) / 2
            for (index, row) in rows.enumerated() {
                func level(_ left: Double) -> Double {
                    row + bend * (1 - (left - middle) * (left - middle) / (half * half))
                }
                let courses = Path { path in
                    path.move(to: CGPoint(x: span.lowerBound, y: level(span.lowerBound)))
                    for left in stride(from: span.lowerBound, through: span.upperBound, by: 4) {
                        path.addLine(to: CGPoint(x: left, y: level(left)))
                    }
                    for left in stride(from: span.upperBound, through: span.lowerBound, by: -3.4) {
                        let sway = index.isMultiple(of: 2) ? 0.0 : 1.7
                        path.addLine(to: CGPoint(x: left - sway, y: level(left) + 2.7))
                        path.addLine(to: CGPoint(x: left - sway - 1.7, y: level(left) + 0.9))
                    }
                    path.closeSubpath()
                }
                local.fill(courses, with: .color(color))
            }
        }

        func oceaniaStones(_ frame: CGRect, course: Double, _ colors: [Color]) {
            var top = frame.minY, row = 0
            while top < frame.maxY - 0.5 {
                var left = frame.minX - course * 0.7 * Double(row % 2), index = row * 3
                while left < frame.maxX {
                    let width = course * [1.5, 1.1, 1.8, 1.3][index % 4], tall = min(course, frame.maxY - top)
                    let start = max(left, frame.minX), end = min(left + width - 0.8, frame.maxX)
                    if end - start > 1 {
                        let nick = min(course * 0.24, (end - start) * 0.3)
                        oceania(
                            colors[index % colors.count], [start, top + nick], [start + nick, top], [end - nick, top],
                            [end, top + nick * 1.2], [end, top + tall - 1.4], [end - nick, top + tall - 0.8],
                            [start + nick * 0.6, top + tall - 0.8], [start, top + tall - 1.6])
                    }
                    left += width
                    index += 1
                }
                top += course
                row += 1
            }
        }

        func oceaniaWing(_ color: Color, _ shape: [[Double]], lift: Double, notch: Double = 0.2) {
            func spot(_ part: [Double]) -> CGPoint {
                CGPoint(x: part[0], y: shape[0][1] + (part[1] - shape[0][1]) * lift)
            }
            let tail = shape[shape.count - 1], heart = CGPoint(x: (shape[0][0] + tail[0]) / 2, y: shape[0][1])
            let tips = shape[2..<(shape.count - 1)].map(spot)
            let wing = Path { path in
                path.move(to: CGPoint(x: shape[0][0], y: shape[0][1]))
                path.addQuadCurve(to: tips[0], control: spot(shape[1]))
                for index in 1..<tips.count {
                    let middle = CGPoint(
                        x: (tips[index - 1].x + tips[index].x) / 2, y: (tips[index - 1].y + tips[index].y) / 2)
                    path.addLine(
                        to: CGPoint(
                            x: middle.x + (heart.x - middle.x) * notch, y: middle.y + (heart.y - middle.y) * notch))
                    path.addLine(to: tips[index])
                }
                path.addLine(to: CGPoint(x: tail[0], y: tail[1]))
                path.closeSubpath()
            }
            fill(wing, with: .color(color))
        }

        func oceaniaStride(
            _ color: Color, _ hip: [Double], _ reach: (Double, Double), _ gait: [Double], foot: Color? = nil
        ) {
            let phase = gait[0], width = gait[1], bend = gait.count > 2 ? gait[2] : 1
            let lift = max(cos(phase), 0), length = reach.0 * (1 - 0.14 * lift)
            let toe = [hip[0] + sin(phase) * reach.1, hip[1] + length]
            let knee = [(hip[0] + toe[0]) / 2 + bend * (0.05 + 0.16 * lift) * reach.0, hip[1] + length * 0.52]
            oceania(
                color, [hip[0] - width * 0.9, hip[1] - width * 0.4], [hip[0] + width * 0.9, hip[1] - width * 0.4],
                [knee[0] + width * 0.5, knee[1]], [knee[0] - width * 0.5, knee[1]])
            oceaniaLine(color, width, knee, toe)
            if let foot { oceaniaPill(foot, toe[0] - width * 0.7, toe[1] - width * 0.5, (width * 1.7, width * 0.95)) }
        }

        func oceaniaSail(_ colors: [Color], _ tack: [Double], _ peak: [Double], _ dip: [Double], _ clew: [Double]) {
            func spot(_ corner: [Double], _ part: Double) -> CGPoint {
                CGPoint(x: tack[0] + (corner[0] - tack[0]) * part, y: tack[1] + (corner[1] - tack[1]) * part)
            }
            oceania(colors[0], tack, peak, dip + clew)
            for part in [0.24, 0.4, 0.56, 0.72, 0.87] {
                let seam = Path { path in
                    path.move(to: spot(peak, part))
                    path.addQuadCurve(to: spot(clew, part), control: spot(dip, part))
                }
                stroke(seam, with: .color(colors[1]), lineWidth: 0.8)
            }
            oceaniaLine(colors[2], 1.3, tack, peak)
            oceaniaLine(colors[2], 1.2, tack, clew)
        }

        func oceaniaCottage(_ frame: CGRect, roof: Color, _ ink: NativeCountryInk) {
            let left = frame.minX, right = frame.maxX, eave = frame.minY + frame.height * 0.48
            fill(.box(left + 1, eave - 0.5, frame.width - 2, frame.maxY - eave + 0.5), with: .color(ink.pale))
            fill(
                .box(right - frame.width * 0.24, eave, frame.width * 0.24 - 1, frame.maxY - eave),
                with: .color(ink.stone))
            fill(.box(left + 1, eave, frame.width - 2, 1.1), with: .color(ink.slope))
            let count = max(Int(frame.width / 7), 2), step = (frame.width - 3) / Double(count)
            for index in 0..<count {
                let spot = left + 1.5 + step * (Double(index) + 0.5), door = index == count / 2
                fill(
                    .box(spot - 1.3, eave + 2, 2.6, door ? frame.maxY - eave - 2 : (frame.maxY - eave) * 0.42),
                    with: .color(ink.ridge))
            }
            oceania(
                roof, [left - 1, eave], [left + frame.height * 0.32, frame.minY],
                [right - frame.height * 0.32, frame.minY],
                [right + 1, eave])
            oceania(
                roof.mix(with: ink.deep, by: 0.22), [right - frame.width * 0.26, eave],
                [right - frame.height * 0.32, frame.minY], [right + 1, eave])
        }

        func oceaniaRock(_ foot: CGPoint, _ size: CGSize, _ ink: NativeCountryInk) {
            func spot(_ across: Double, _ climb: Double) -> [Double] {
                [foot.x + size.width * across, foot.y - size.height * climb]
            }
            oceania(
                ink.slope, spot(-0.5, 0), spot(-0.42, 0.42), spot(-0.2, 0.8), spot(0.06, 1), spot(0.3, 0.74),
                spot(0.44, 0.36), spot(0.5, 0))
            oceania(ink.stone, spot(-0.42, 0.42), spot(-0.2, 0.8), spot(0.06, 1), spot(-0.04, 0.6), spot(-0.24, 0.4))
            oceania(
                ink.mid, spot(0.06, 1), spot(0.3, 0.74), spot(0.44, 0.36), spot(0.5, 0), spot(0.12, 0),
                spot(-0.04, 0.6))
        }
    }
#endif
