#if os(iOS)
    import SwiftUI

    struct WorkDaysMark: ThreadDrawing {
        static let height: CGFloat = 132
        static let widestPass: CGFloat = 30

        let thread: WorkThread
        let colors: [Color?]
        let selected: Int?

        func draw(in frame: ThreadFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            var frame = frame
            let pitch = size.width / CGFloat(thread.passes)
            frame.fit(pitch * 0.4)
            let winding = Winding(
                passes: thread.passes, pass: thread.pass, size: size, inset: frame.weight * 2)
            let earned = thread.earned ?? thread.length
            for (index, span) in thread.spans.enumerated() where span.lowerBound < span.upperBound {
                let own = index == thread.parts.count
                let color = own ? frame.positive : colors[index]
                let chosen = selected == index
                let rest = own ? 1 : frame.paint.spent
                let strength = selected == nil ? rest : chosen ? 1 : frame.paint.dim
                let ink = own ? frame.positive : chosen ? color ?? frame.ink : frame.ink
                let start = span.lowerBound
                let end = span.upperBound
                if start < earned {
                    frame.stroke(
                        winding.path(from: start, to: min(end, earned)), ink.opacity(strength), in: &context)
                }
                if end > earned {
                    frame.stroke(
                        winding.path(from: max(start, earned), to: end),
                        (chosen ? ink : frame.negative).opacity(selected == nil ? 1 : strength),
                        dashed: frame.colorless, in: &context)
                }
            }
            for (index, span) in thread.spans.enumerated() where span.lowerBound < span.upperBound {
                guard let color = index == thread.parts.count ? frame.positive : colors[index] else { continue }
                if selected == nil || selected == index {
                    frame.dot(at: winding.point(at: span.lowerBound), color, in: &context)
                }
            }
            if earned < thread.length {
                let stop = winding.point(at: earned)
                let side = frame.weight * 4
                context.fill(
                    Path(
                        roundedRect: CGRect(
                            x: stop.x - side, y: stop.y - frame.weight, width: side * 2, height: frame.weight * 2),
                        cornerRadius: frame.weight),
                    with: .color(frame.negative))
            }
        }

        struct Winding {
            let passes: Int
            let pass: Double
            let size: CGSize
            let inset: CGFloat

            private var pitch: CGFloat { passes > 1 ? (size.width - inset * 2) / CGFloat(passes - 1) : 0 }
            private var turn: CGFloat { min(pitch / 2, size.height / 4) }
            private var top: CGFloat { inset + turn }
            private var bottom: CGFloat { size.height - inset - turn }

            func point(at day: Double) -> CGPoint {
                let place = day / pass
                let index = min(Int(place), passes - 1)
                return point(index, CGFloat(place) - CGFloat(index))
            }

            private func point(_ index: Int, _ part: CGFloat) -> CGPoint {
                let rise = (bottom - top) * part
                let rises = index.isMultiple(of: 2)
                return CGPoint(x: inset + CGFloat(index) * pitch, y: rises ? bottom - rise : top + rise)
            }

            func path(from start: Double, to end: Double) -> Path {
                var path = Path()
                let first = start / pass
                let last = end / pass
                var index = max(Int(first.rounded(.up)) - 1, 0)
                path.move(to: point(index, CGFloat(first - Double(index))))
                while Double(index) < last {
                    path.addLine(to: point(index, CGFloat(min(last - Double(index), 1))))
                    if Double(index + 1) < last {
                        let rises = index.isMultiple(of: 2)
                        let center = CGPoint(x: inset + (CGFloat(index) + 0.5) * pitch, y: rises ? top : bottom)
                        path.addRelativeArc(
                            center: .zero, radius: 1, startAngle: .degrees(180), delta: .degrees(rises ? 180 : -180),
                            transform: CGAffineTransform(translationX: center.x, y: center.y)
                                .scaledBy(x: pitch / 2, y: turn))
                    }
                    index += 1
                }
                return path
            }
        }
    }
#endif
