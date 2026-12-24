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
            let step = (size.width - inset * 2) / CGFloat(max(thread.months.count, 1))
            let top = Self.edge * scale
            let strength = released ? frame.paint.dim : frame.paint.spent
            let threads = (0..<thread.threads).map(thread.runs)
            for (index, runs) in threads.enumerated() {
                for run in runs {
                    let near = inset + CGFloat(run.lowerBound) * step
                    let far = max(inset + CGFloat(run.upperBound) * step, near + 1)
                    frame.stroke(
                        line(near...far, at: top + CGFloat(index) * Self.pitch * scale),
                        frame.ink.opacity(strength), in: &context)
                }
            }
            if let end = thread.end {
                let knotted = threads.lastIndex { $0.last?.upperBound == end } ?? 0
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
