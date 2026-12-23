#if os(iOS)
    import SwiftUI

    struct PromiseMark: ThreadDrawing {
        private static let pitch: CGFloat = 4.4
        private static let edge: CGFloat = 5
        private static let trail: CGFloat = 9
        private static let dashes = 3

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
                    } else if run.months.upperBound < thread.months.count {
                        far -= frame.weight * 1.5
                    }
                    let base = released ? 0.2 : frame.strength(0.75) * (0.45 + 0.55 * run.strength)
                    let open = thread.continues(run)
                    let solid = open ? far - Self.trail * CGFloat(Self.dashes) : far
                    frame.stroke(
                        line(near...max(solid, near + 1), at: level), frame.ink.opacity(base), in: &context)
                    for dash in 0..<(open ? Self.dashes : 0) {
                        let start = solid + Self.trail * (CGFloat(dash) + 0.55)
                        let part = Double(Self.dashes - dash) / Double(Self.dashes + 1)
                        frame.stroke(
                            line(start...(start + Self.trail * 0.45), at: level), frame.ink.opacity(base * part),
                            in: &context)
                    }
                }
            }
            if let end = thread.end {
                let side = frame.weight * 4
                let knot = CGRect(
                    x: inset + CGFloat(end) * step - side / 2, y: top - side / 2, width: side,
                    height: CGFloat(knotted) * Self.pitch * scale + side)
                context.fill(
                    Path(roundedRect: knot, cornerRadius: side / 2),
                    with: .color(released ? frame.ink.opacity(0.35) : frame.tint))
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
