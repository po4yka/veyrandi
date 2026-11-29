#if os(iOS) && DEBUG
    import SwiftUI

    struct LumenLabGoalShape {
        var count = LumenLabThread.count
        var pitch: CGFloat = 2.5
        var bleed: CGFloat = 14
        var target: CGFloat = 5
        var over: CGFloat = 5
        var bulge: CGFloat = 10
        var lens = LumenLabGoalMath.lensPlace
        var gap = LumenLabGoalMath.gap

        static let page = LumenLabGoalShape()

        var height: CGFloat { CGFloat(count - 1) * pitch + LumenLabGoalPaint.thread }
        var tall: CGFloat { max(height + 2 * over, 2 * target + 2) }
    }

    struct LumenLabGoalStrip {
        let size: CGSize
        var shape = LumenLabGoalShape.page

        var start: CGFloat { shape.bleed }
        var center: CGFloat { size.height / 2 }
        var end: CGFloat { size.width - shape.bleed - 2 * shape.target - 1 }
        var length: CGFloat { max(end - start, 1) }
        var lens: CGFloat { start + length * CGFloat(shape.lens) }
        var targetPoint: CGPoint { CGPoint(x: end + shape.target, y: center) }

        private var last: Int { shape.count - 1 }

        func level(_ thread: Int) -> CGFloat {
            center - shape.height / 2 + LumenLabGoalPaint.thread / 2 + CGFloat(thread) * shape.pitch
        }

        func point(_ thread: Int, _ place: Double) -> CGPoint {
            let rest = Double(level(thread))
            let height = LumenLabGoalMath.level(rest, center: Double(center), place: place, lens: shape.lens)
            return CGPoint(x: start + length * CGFloat(place), y: CGFloat(height))
        }

        func line(_ thread: Int, from start: Double, to end: Double) -> Path {
            var path = Path()
            path.move(to: point(thread, start))
            if start < shape.lens, end > shape.lens {
                path.addLine(to: point(thread, shape.lens))
            }
            path.addLine(to: point(thread, end))
            return path
        }

        func bundle(_ threads: some Sequence<Int>, from start: Double, to end: Double) -> Path {
            var path = Path()
            for thread in threads { path.addPath(line(thread, from: start, to: end)) }
            return path
        }

        func body(to place: Double) -> Path {
            var path = line(0, from: 0, to: place)
            path.addLine(to: point(last, place))
            if place > shape.lens {
                path.addLine(to: point(last, shape.lens))
            }
            path.addLine(to: point(last, 0))
            path.closeSubpath()
            return path
        }

        func draw(share: Double, reached: Bool, paint: LumenLabGoalPaint, in context: inout GraphicsContext) {
            let lit = paint.hidden ? 0 : min(max(share, 0), 1)
            let style = StrokeStyle(lineWidth: paint.weight(pitch: shape.pitch), lineJoin: .round)
            if lit < 1 {
                context.stroke(bundle(0...last, from: lit, to: 1), with: .color(paint.out), style: style)
            }
            if lit > 0 {
                let front = CGPoint(x: start + length * CGFloat(lit), y: 0)
                func along(_ range: (start: Double, end: Double)) -> GraphicsContext.Shading {
                    guard !paint.plain else { return .color(paint.lit) }
                    let colors = [paint.colors[0].opacity(range.start), paint.colors[1].opacity(range.end)]
                    return .linearGradient(
                        Gradient(colors: colors), startPoint: CGPoint(x: start, y: 0), endPoint: front)
                }
                paint.glow(bundle(0...last, from: 0, to: lit), in: &context)
                if !paint.plain {
                    context.fill(body(to: lit), with: along((LumenLabGoalPaint.body / 2, LumenLabGoalPaint.body)))
                }
                context.stroke(bundle(1..<last, from: 0, to: lit), with: along(LumenLabGoalPaint.inner), style: style)
                context.stroke(bundle([0, last], from: 0, to: lit), with: along(LumenLabGoalPaint.edge), style: style)
                if lit < 1 { drawHead(at: lit, paint: paint, in: &context) }
            }
            drawLens(paint: paint, in: &context)
            drawTarget(reached: reached, paint: paint, in: &context)
        }

        private func drawHead(at place: Double, paint: LumenLabGoalPaint, in context: inout GraphicsContext) {
            let side = LumenLabGoalPaint.head
            let (top, foot) = (point(0, place), point(last, place))
            let bar = Path(
                roundedRect: CGRect(
                    x: top.x - side / 2, y: top.y - side / 2, width: side, height: foot.y - top.y + side),
                cornerRadius: side / 2)
            paint.fill(bar, in: &context)
        }

        private func drawLens(paint: LumenLabGoalPaint, in context: inout GraphicsContext) {
            let (top, foot) = (level(0) - shape.over, level(last) + shape.over)
            var entry = Path()
            entry.move(to: CGPoint(x: lens, y: top))
            entry.addQuadCurve(to: CGPoint(x: lens, y: foot), control: CGPoint(x: lens - shape.bulge, y: center))
            var glass = entry
            glass.addQuadCurve(
                to: CGPoint(x: lens, y: top), control: CGPoint(x: lens + (shape.lens > 0 ? shape.bulge : 0), y: center))
            glass.closeSubpath()
            guard paint.glass else {
                context.stroke(glass, with: .color(paint.guide), lineWidth: paint.plain ? 2 : 1)
                return
            }
            context.fill(glass, with: .color(.white.opacity(paint.dark ? 0.1 : 0.4)))
            context.stroke(entry, with: .color(.white.opacity(paint.dark ? 0.5 : 0.9)), lineWidth: 1)
        }

        private func drawTarget(reached: Bool, paint: LumenLabGoalPaint, in context: inout GraphicsContext) {
            let radius = reached ? shape.target + 1 : shape.target - 1
            let mark = Path(
                ellipseIn: CGRect(
                    x: targetPoint.x - radius, y: targetPoint.y - radius, width: radius * 2, height: radius * 2))
            if reached, paint.hidden {
                context.fill(mark, with: .color(paint.guide))
            } else if reached {
                paint.fill(mark, in: &context)
            } else {
                context.stroke(mark, with: .color(paint.hidden ? paint.out : paint.guide), lineWidth: 2)
            }
        }
    }
#endif
