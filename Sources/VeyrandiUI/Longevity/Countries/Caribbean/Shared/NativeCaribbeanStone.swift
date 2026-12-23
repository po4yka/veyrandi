#if os(iOS)
    import SwiftUI

    extension NativeCaribbeanPen {
        func rock(_ outline: Path, lit: Color, body: Color, dark: Color) {
            let frame = outline.boundingRect
            let shade = outline.applying(CGAffineTransform(translationX: frame.width * 0.46, y: frame.height * 0.3))
            let light = outline.applying(CGAffineTransform(translationX: frame.width * 0.13, y: frame.height * 0.13))
            fill(body, outline)
            let pen = within(outline)
            pen.outside(light).fill(lit, outline)
            pen.fill(dark, shade)
        }

        func boulder(_ points: [(Double, Double)]) {
            rock(.caribbeanCurve(points, closed: true), lit: ink.pale, body: ink.stone, dark: ink.slope)
        }

        func stones(_ color: Color, _ frame: CGRect, course: Double, block: Double) {
            var row = 0
            for level in stride(from: frame.minY + course * 0.3, to: frame.maxY - 1, by: course) {
                var column = 0
                for across in stride(from: frame.minX, to: frame.maxX - block * 0.5, by: block) {
                    if (row * 5 + column * 7) % 6 < 2 {
                        box(color, across + (row % 2 == 0 ? 0.8 : block * 0.5), level, block * 0.72, course * 0.42)
                    }
                    column += 1
                }
                row += 1
            }
        }

        func quoins(_ color: Color, _ across: Double, _ top: Double, _ height: Double, side: Double) {
            var row = 0
            for level in stride(from: top, to: top + height - 1.6, by: 2.6) {
                let width = row.isMultiple(of: 2) ? 3.4 : 2.0
                box(color, side > 0 ? across : across - width, level, width, 1.9)
                row += 1
            }
        }

        func arch(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            arches(color, [left], CGRect(x: 0, y: top, width: width, height: height))
        }

        func arches(_ color: Color, _ places: [Double], _ frame: CGRect) {
            var path = Path()
            let radius = frame.width / 2, spring = frame.minY + radius
            for left in places {
                path.move(to: CGPoint(x: left, y: frame.maxY))
                path.addLine(to: CGPoint(x: left, y: spring))
                path.addArc(
                    center: CGPoint(x: left + radius, y: spring), radius: radius, startAngle: .degrees(180),
                    endAngle: .degrees(0), clockwise: false)
                path.addLine(to: CGPoint(x: left + frame.width, y: frame.maxY))
                path.closeSubpath()
            }
            fill(color, path)
        }

        func boxes(_ color: Color, _ places: [Double], _ frame: CGRect) {
            var path = Path()
            for left in places { path.addRect(frame.offsetBy(dx: left - frame.minX, dy: 0)) }
            fill(color, path)
        }

        func rings(_ color: Color, _ levels: [Double], _ frame: CGRect, taper: Double, height: Double = 0.8) {
            let clip = within(
                .polygon([
                    (frame.minX, frame.maxY), (frame.minX + taper, frame.minY), (frame.maxX - taper, frame.minY),
                    (frame.maxX, frame.maxY),
                ]))
            for level in levels { clip.box(color, frame.minX, level, frame.width, height) }
        }

        func balusters(_ color: Color, _ left: Double, _ top: Double, _ width: Double, _ height: Double) {
            box(color, left, top, width, 1.1)
            box(color, left, top + height - 0.9, width, 0.9)
            let count = max(Int(width / 2.6), 2)
            for post in 0...count {
                box(color, left + (width - 0.8) * Double(post) / Double(count), top, 0.8, height)
            }
        }

        func casement(_ frame: CGRect, shutter: Color? = nil) {
            let left = frame.minX, top = frame.minY, width = frame.width, height = frame.height
            if let shutter {
                box(shutter, left - width * 0.46, top, width * 0.42, height)
                box(shutter, left + width * 1.04, top, width * 0.42, height)
            }
            box(ink.pale, left - 0.8, top - 0.8, width + 1.6, height + 1.6)
            box(ink.deep, left, top, width, height)
            box(ink.pale, left + width / 2 - 0.4, top, 0.8, height)
            box(ink.pale, left, top + height * 0.46, width, 0.8)
            box(ink.pale, left - 1.4, top + height + 0.6, width + 2.8, 1)
        }

        func surf(_ left: Double, _ right: Double, _ level: Double, height: Double) {
            var foam = Path()
            foam.move(to: CGPoint(x: left, y: level))
            var across = left, index = 0
            while across < right - 0.5 {
                let width = min([6.5, 4.2, 8.0, 5.2][index % 4], right - across)
                foam.addQuadCurve(
                    to: CGPoint(x: across + width, y: level),
                    control: CGPoint(x: across + width / 2, y: level - height * [1.7, 1.1, 2.1, 1.4][index % 4]))
                across += width
                index += 1
            }
            foam.addQuadCurve(
                to: CGPoint(x: left, y: level), control: CGPoint(x: (left + right) / 2, y: level + height * 0.9))
            foam.closeSubpath()
            fill(ink.pale, foam)
        }

        func swell(_ color: Color, _ places: [(Double, Double, Double)]) {
            for (left, level, width) in places {
                var wave = Path()
                wave.move(to: CGPoint(x: left, y: level))
                wave.addQuadCurve(
                    to: CGPoint(x: left + width, y: level), control: CGPoint(x: left + width * 0.42, y: level - 2.2))
                wave.addQuadCurve(
                    to: CGPoint(x: left, y: level), control: CGPoint(x: left + width * 0.5, y: level + 0.7))
                fill(color, wave)
            }
        }

        func wheel(_ color: Color, _ across: Double, _ level: Double, radius: Double, turn: Double) {
            context.stroke(
                Path(
                    ellipseIn: CGRect(
                        x: across - radius, y: level - radius, width: radius * 2, height: radius * 2)),
                with: .color(color), lineWidth: max(radius * 0.18, 1))
            var spokes = Path()
            for spoke in 0..<4 {
                let angle = turn + Double(spoke) * .pi / 4
                spokes.move(to: CGPoint(x: across - cos(angle) * radius, y: level - sin(angle) * radius))
                spokes.addLine(to: CGPoint(x: across + cos(angle) * radius, y: level + sin(angle) * radius))
            }
            context.stroke(spokes, with: .color(color), lineWidth: 0.8)
            oval(color, across, level, radius * 0.5, radius * 0.5)
        }
    }
#endif
