#if os(iOS)
    import SwiftUI

    struct WorkDaysMark: ThreadDrawing {
        static let height: CGFloat = 132
        static let widestPass: CGFloat = 22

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
                let rest = own ? frame.paint.spent : 1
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
            private var turn: CGFloat { min(pitch / 2, 8) }
            private var rise: CGFloat { size.height - inset * 2 }

            func point(at day: Double) -> CGPoint { point(atPass: day / pass) }

            private func point(atPass place: Double) -> CGPoint {
                let index = min(Int(place), passes - 1)
                let climb = CGFloat(place - Double(index)) * rise
                let entry = index > 0 ? bend(climb) : 0
                let exit = index < passes - 1 ? bend(rise - climb) : 0
                return CGPoint(
                    x: inset + (CGFloat(index) + (exit - entry) / 2) * pitch,
                    y: inset + (index.isMultiple(of: 2) ? rise - climb : climb))
            }

            private func bend(_ distance: CGFloat) -> CGFloat {
                guard distance < turn else { return 0 }
                let depth = 1 - distance / turn
                return 1 - (1 - depth * depth).squareRoot()
            }

            func path(from start: Double, to end: Double) -> Path {
                let first = start / pass
                let last = end / pass
                let bends = (0...6).map { (1 - cos(Double($0) * .pi / 12)) * Double(turn / rise) }
                let stops = (Int(first)...max(Int(last), Int(first))).flatMap { index in
                    (bends + bends.reversed().map { 1 - $0 }).map { Double(index) + $0 }
                }
                var path = Path()
                path.addLines(
                    ([first] + stops.filter { $0 > first && $0 < last } + [last]).map(point(atPass:)))
                return path
            }
        }
    }
#endif
