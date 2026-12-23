#if os(iOS)
    import SwiftUI

    struct ThingMark: ThreadDrawing {
        static let height: CGFloat = 132
        private static let strands = 12
        private static let steps = 48

        let thread: ThingThread
        let place: Double?

        func draw(in frame: ThreadFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            let edge = frame.weight * 2
            let width = size.width - edge * 2
            let middle = size.height / 2
            let today = thread.place(of: Double(thread.days))
            for index in 0..<Self.strands {
                let share = CGFloat(index) / CGFloat(Self.strands - 1) * 2 - 1
                func strand(_ from: Double, _ end: Double) -> Path {
                    var path = Path()
                    path.addLines(
                        (0...Self.steps).map { step in
                            let place = from + (end - from) * Double(step) / Double(Self.steps)
                            return CGPoint(
                                x: edge + width * CGFloat(place), y: middle + share * half(place, middle - edge))
                        })
                    return path
                }
                if today > 0 { frame.stroke(strand(0, today), frame.ink.opacity(frame.strength(0.7)), in: &context) }
                if today < 1, !thread.ended {
                    frame.stroke(
                        strand(today, 1), frame.ink.opacity(frame.plain ? 0.7 : 0.5), dashed: true, in: &context)
                }
            }
            if let place {
                let offset = edge + width * CGFloat(place)
                var rule = Path()
                rule.move(to: CGPoint(x: offset, y: 0))
                rule.addLine(to: CGPoint(x: offset, y: size.height))
                context.stroke(
                    rule, with: .color(frame.ink.opacity(0.5)), style: StrokeStyle(lineWidth: 1, dash: [2, 3]))
                frame.dot(at: CGPoint(x: offset, y: middle), frame.ink, in: &context)
            }
            let last = CGPoint(x: edge + width * CGFloat(today), y: middle)
            guard thread.ended else { return frame.dot(at: last, frame.tint, in: &context) }
            let side = frame.weight * 4
            let reach = half(today, middle - edge) + side / 2
            context.fill(
                Path(
                    roundedRect: CGRect(x: last.x - side / 2, y: middle - reach, width: side, height: reach * 2),
                    cornerRadius: side / 2),
                with: .color(frame.ink))
        }

        private func half(_ place: Double, _ most: CGFloat) -> CGFloat {
            most * CGFloat(thread.thickness(on: 1 + pow(place, 2) * (thread.end - 1)))
        }
    }

    struct StrandMark: ThreadDrawing {
        static let size = CGSize(width: 64, height: 28)
        private static let pitch: CGFloat = 3.2

        let count: Int

        static func count(_ thickness: Double) -> Int { max(Int((thickness * 8).rounded()), 1) }

        func draw(in frame: ThreadFrame, _ context: inout GraphicsContext, _ size: CGSize) {
            for index in 0..<count {
                let level = size.height / 2 + (CGFloat(index) - CGFloat(count - 1) / 2) * Self.pitch
                var path = Path()
                path.move(to: CGPoint(x: 1, y: level))
                path.addLine(to: CGPoint(x: size.width - 1, y: level))
                frame.stroke(path, frame.ink.opacity(frame.strength(0.7)), in: &context)
            }
        }
    }
#endif
