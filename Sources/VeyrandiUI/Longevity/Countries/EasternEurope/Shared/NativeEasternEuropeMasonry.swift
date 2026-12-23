#if os(iOS)
    import SwiftUI

    extension NativeEasternEuropeBrush {
        private static let strips = [(0.0, 0.62, 0.0), (0.62, 0.84, 0.14), (0.84, 1.0, 0.27)]

        func drum(
            _ color: Color, _ foot: (Double, Double), _ width: Double, _ height: Double, top: Double = 1
        ) {
            let (center, base) = foot, low = center - width / 2, high = center - width * top / 2
            for (start, end, dark) in Self.strips {
                shape(
                    dim(color, dark),
                    [
                        (low + width * start, base), (high + width * top * start, base - height),
                        (high + width * top * end, base - height), (low + width * end, base),
                    ])
            }
            shape(
                lit(color, 0.4),
                [
                    (low + width * 0.12, base), (high + width * top * 0.12, base - height),
                    (high + width * top * 0.24, base - height), (low + width * 0.24, base),
                ])
        }

        func band(
            _ color: Color, _ place: (Double, Double), _ width: Double, _ height: Double, sag: Double = -1.4
        ) {
            let (center, top) = place
            for (start, end, dark) in Self.strips {
                let upper = (0...6).map { step -> (Double, Double) in
                    let part = start + (end - start) * Double(step) / 6, side = part * 2 - 1
                    return (center - width / 2 + width * part, top + sag * sqrt(max(0, 1 - side * side)))
                }
                shape(dim(color, dark), upper + upper.reversed().map { ($0.0, $0.1 + height) })
            }
        }

        func spire(_ color: Color, _ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            let round = CGSize(width: width / 2, height: width * 0.09), middle = CGPoint(x: center, y: base)
            let apex = (center, base - height)
            shape(color, [apex] + Self.arc(middle, round, from: 180, to: 360))
            shape(lit(color, 0.18), [apex] + Self.arc(middle, round, from: 208, to: 238))
            shape(shade(color), [apex] + Self.arc(middle, round, from: 292, to: 360))
        }

        func arch(_ color: Color, _ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            let round = CGSize(width: width / 2, height: width / 2)
            shape(
                color,
                [(center - width / 2, base)]
                    + Self.arc(CGPoint(x: center, y: base - height + width / 2), round, from: 180, to: 0)
                    + [(center + width / 2, base)])
        }

        func pointed(_ color: Color, _ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            let half = width / 2, spring = base - height * 0.6
            var path = Path()
            path.move(to: CGPoint(x: center - half, y: base))
            path.addLine(to: CGPoint(x: center - half, y: spring))
            path.addQuadCurve(
                to: CGPoint(x: center, y: base - height), control: CGPoint(x: center - half, y: base - height * 0.84))
            path.addQuadCurve(
                to: CGPoint(x: center + half, y: spring), control: CGPoint(x: center + half, y: base - height * 0.84))
            path.addLine(to: CGPoint(x: center + half, y: base))
            path.closeSubpath()
            context.fill(path, with: .color(color))
        }

        func panes(_ frame: CGRect, columns: Int, rows: Int, arched: Bool = false, _ color: Color? = nil) {
            let across = frame.width / (Double(columns) * 2 - 1), down = frame.height / (Double(rows) * 1.6 - 0.6)
            for column in 0..<columns {
                for row in 0..<rows {
                    let left = frame.minX + Double(column) * across * 2, top = frame.minY + Double(row) * down * 1.6
                    if arched {
                        arch(color ?? ink.deep, left + across / 2, top + down, across, down)
                    } else {
                        box(color ?? ink.deep, left, top, across, down)
                    }
                }
            }
        }

        func tiles(_ color: Color, _ frame: CGRect, inset: Double, eave: Double = 2) {
            let left = frame.minX - eave, right = frame.maxX + eave
            shape(
                color,
                [
                    (left, frame.maxY), (frame.minX + inset, frame.minY), (frame.maxX - inset, frame.minY),
                    (right, frame.maxY),
                ])
            shape(
                shade(color),
                [
                    (right - (right - left) * 0.3, frame.maxY), (frame.maxX - inset, frame.minY), (right, frame.maxY),
                ])
            for part in [0.36, 0.7] {
                let slide = (inset + eave) * (1 - part), top = frame.minY + frame.height * part
                line(dim(color, 0.2), 0.7, [(left + slide + 1, top), (right - slide - 1, top)])
            }
            line(lit(color, 0.3), 0.9, [(frame.minX + inset, frame.minY), (frame.maxX - inset, frame.minY)])
            box(dim(color, 0.45), left + 0.6, frame.maxY - 0.3, right - left - 1.2, 1)
        }

        func house(_ frame: CGRect, roof: Double, columns: Int, rows: Int, _ tint: Color? = nil) {
            block(tint ?? ink.pale, frame.minX, frame.minY, frame.width, frame.height)
            let pane = CGRect(
                x: frame.minX + frame.width * 0.14, y: frame.minY + 3, width: frame.width * 0.72,
                height: frame.height - 6)
            panes(pane, columns: columns, rows: rows)
            box(shade(ink.roof), frame.minX + frame.width * 0.2, frame.minY - roof * 0.95, 1.8, roof * 0.6)
            tiles(
                ink.roof, CGRect(x: frame.minX, y: frame.minY - roof, width: frame.width, height: roof),
                inset: frame.width * 0.2)
        }

        func crown(_ color: Color, _ center: Double, _ top: Double, _ width: Double, count: Int) {
            band(color, (center, top), width, 2.6, sag: 0)
            let step = width / (Double(count) * 2 - 1)
            for index in 0..<count {
                let place = Double(index * 2) / (Double(count) * 2 - 1)
                box(
                    dim(color, place > 0.8 ? 0.27 : place > 0.6 ? 0.14 : 0), center - width / 2 + width * place,
                    top - 2.6, step, 2.8)
            }
        }

        func corbels(_ center: Double, _ top: Double, _ width: Double, count: Int) {
            let step = width / Double(count)
            for index in 0..<count {
                box(dim(ink.stone, 0.3), center - width / 2 + step * (Double(index) + 0.3), top, step * 0.45, 2)
            }
        }

        func courses(_ color: Color, _ rows: [(Double, Double, Double)]) {
            for (left, top, width) in rows { box(color, left, top, width, 1) }
        }

        func cross(_ center: Double, _ base: Double, _ height: Double) {
            line(ink.accent, 0.9, [(center, base), (center, base - height)])
            line(
                ink.accent, 0.9,
                [(center - height * 0.24, base - height * 0.64), (center + height * 0.24, base - height * 0.64)])
        }
    }
#endif
