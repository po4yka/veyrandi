#if os(iOS)
    import SwiftUI

    struct WorkDaysMark: ThreadDrawing {
        static let height: CGFloat = 132
        static let widestPass: CGFloat = 30

        let thread: WorkThread
        let colors: [Color?]
        let selected: Int?

        func draw(in frame: ThreadFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let winding = Winding(
                passes: thread.passes, pass: thread.pass, size: size, inset: frame.weight * 2)
            let gap = 0.03 * thread.pass
            let earned = thread.earned ?? thread.length
            for (index, span) in thread.spans.enumerated() where span.upperBound - span.lowerBound > gap * 2 {
                let own = index == thread.parts.count
                let color = own ? frame.positive : colors[index]
                let chosen = selected == index
                let rest = own ? 1 : frame.strength(0.75)
                let strength = selected == nil ? rest : chosen ? 1 : frame.plain ? 0.45 : 0.25
                let ink = own ? frame.positive : chosen ? color ?? frame.ink : frame.ink
                let start = span.lowerBound == 0 ? 0 : span.lowerBound + gap
                let end = span.upperBound >= thread.length ? thread.length : span.upperBound - gap
                if start < earned {
                    frame.stroke(
                        winding.path(from: start, to: min(end, earned)), ink.opacity(strength), in: &context)
                }
                if end > earned {
                    frame.stroke(
                        winding.path(from: max(start, earned), to: end),
                        (chosen ? ink : frame.negative).opacity(selected == nil ? 1 : strength), in: &context)
                }
                if let color, selected == nil || chosen {
                    frame.dot(at: winding.point(at: span.lowerBound), color, in: &context)
                }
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
                path.move(to: point(at: start))
                let last = end / pass
                var index = min(Int(start / pass), passes - 1)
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
