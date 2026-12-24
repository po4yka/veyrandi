#if os(iOS)
    import SwiftUI

    struct NativeCaribbeanWing {
        let front: (Double, Double)
        let back: (Double, Double)
        let wrist: (Double, Double)
        let tip: (Double, Double)

        var path: Path {
            let start = CGPoint(x: front.0, y: front.1), end = CGPoint(x: back.0, y: back.1)
            let bend = CGPoint(x: wrist.0, y: wrist.1), point = CGPoint(x: tip.0, y: tip.1)
            let inner = CGPoint(
                x: end.x * 0.42 + bend.x * 0.4 + point.x * 0.18, y: end.y * 0.42 + bend.y * 0.4 + point.y * 0.18)
            return Path { path in
                path.move(to: start)
                path.addQuadCurve(to: point, control: bend)
                path.addQuadCurve(to: end, control: inner)
                path.closeSubpath()
            }
        }
    }

    extension NativeCaribbeanPen {
        func leg(_ color: Color, hoof: Color, hip: (Double, Double), reach: Double, phase: Double) {
            let swing = sin(phase) * reach, rise = max(0, cos(phase)) * 1.8, width = -hip.1 * 0.13
            let knee = (hip.0 + swing * 0.3 + rise * 0.8, hip.1 * 0.5 - rise * 0.4)
            shape(
                color,
                [
                    (hip.0 - width * 1.4, hip.1 - 1), (hip.0 + width * 1.4, hip.1 - 1), (knee.0 + width * 0.6, knee.1),
                    (knee.0 - width * 0.6, knee.1),
                ])
            wire(color, width, [knee, (hip.0 + swing, -rise - 1)])
            shape(
                hoof,
                [
                    (hip.0 + swing - width * 0.6, -rise - 1.8), (hip.0 + swing + width * 0.6, -rise - 1.8),
                    (hip.0 + swing + width, -rise), (hip.0 + swing - width * 0.7, -rise),
                ])
        }

        func wing(_ color: Color, tips: Color, reach: Double = 0.5, _ wing: NativeCaribbeanWing) {
            let outline = wing.path
            let move = CGAffineTransform(
                translationX: (wing.tip.0 - wing.front.0) * reach, y: (wing.tip.1 - wing.front.1) * reach)
            fill(color, outline)
            within(outline).fill(tips, outline.applying(move))
        }
    }
#endif
