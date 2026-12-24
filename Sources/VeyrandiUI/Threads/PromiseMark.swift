#if os(iOS)
    import SwiftUI

    struct PromiseMark: ThreadDrawing {
        private static let pitch: CGFloat = 4.4
        private static let edge: CGFloat = 5

        let thread: PromiseThread
        let released: Bool
        let scale: CGFloat

        var height: CGFloat { scale * (Self.edge * 2 + CGFloat(thread.threads - 1) * Self.pitch) }

        func draw(in frame: ThreadFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let inset = frame.weight * 2
            let width = size.width - inset * 2
            let step = width / CGFloat(max(thread.months.count, 1))
            let top = Self.edge * scale
            var knotted = 0
            for index in 0..<thread.threads {
                let level = top + CGFloat(index) * Self.pitch * scale
                for run in thread.runs(ofThread: index) {
                    let near = inset + CGFloat(run.months.lowerBound) * step
                    var far = inset + CGFloat(run.months.upperBound) * step
                    if let end = thread.end, end <= Double(run.months.upperBound), end > Double(run.months.lowerBound) {
                        far = inset + CGFloat(end) * step
                        knotted = index
                    } else if run.months.upperBound < thread.months.count,
                        thread.months[run.months.upperBound] <= Double(index)
                    {
                        far -= frame.weight * 2.5
                    }
                    let dim = frame.paint.dim
                    let strength = released ? dim : dim + (frame.paint.spent - dim) * run.strength
                    frame.stroke(
                        line(near...max(far, near + 1), at: level), frame.ink.opacity(strength), in: &context)
                }
            }
            if let end = thread.end {
                let side = frame.weight * 4
                let knot = CGRect(
                    x: inset + CGFloat(end) * step - side / 2, y: top - side / 2, width: side,
                    height: CGFloat(knotted) * Self.pitch * scale + side)
                context.fill(
                    Path(roundedRect: knot, cornerRadius: side / 2),
                    with: .color(frame.ink.opacity(released ? frame.paint.dim : 1)))
            }
        }

        private func line(_ span: ClosedRange<CGFloat>, at level: CGFloat) -> Path {
            var path = Path()
            path.move(to: CGPoint(x: span.lowerBound, y: level))
            path.addLine(to: CGPoint(x: span.upperBound, y: level))
            return path
        }
    }
#endif
