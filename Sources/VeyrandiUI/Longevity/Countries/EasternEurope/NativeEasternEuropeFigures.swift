#if os(iOS)
    import SwiftUI

    extension NativeEasternEuropeBrush {
        func ogee(_ color: Color, _ center: Double, _ base: Double, _ width: Double, _ height: Double) {
            let half = width / 2, spring = base - height + width * 0.6
            let left = Self.arc(
                CGPoint(x: center + half * 0.3, y: spring), CGSize(width: half * 1.3, height: width * 0.62), from: 180,
                to: 103)
            let right = left.reversed().map { (2 * center - $0.0, $0.1) }
            shape(color, [(center - half, base)] + left + right + [(center + half, base)])
        }

        func wheel(_ center: Double, _ base: Double, radius: Double, spokes: Int) {
            oval(ink.deep, center - radius, base - radius * 2, radius * 2, radius * 2)
            oval(ink.pale, center - radius + 1.1, base - radius * 2 + 1.1, radius * 2 - 2.2, radius * 2 - 2.2)
            for index in 0..<spokes {
                let angle = Double(index) * .pi / Double(spokes)
                let side = cos(angle) * (radius - 0.8), lift = sin(angle) * (radius - 0.8)
                line(
                    ink.deep, 0.8,
                    [(center - side, base - radius - lift), (center + side, base - radius + lift)])
            }
        }

        func horse(_ coat: Color, _ mane: Color, phase: Double, reach: Double) {
            for (hip, lag, near) in [(3.4, 2.4, false), (16.0, 0.4, false), (4.6, 0.0, true), (17.4, 3.4, true)] {
                let swing = sin(phase + lag) * reach, lift = max(0, cos(phase + lag)) * reach * 0.7
                line(
                    near ? coat : shade(coat), 2,
                    [
                        (hip, -10), (hip + swing * 0.7 + (hip < 10 ? -1 : 1), -5.4 - lift * 0.3),
                        (hip + swing, -0.8 - lift),
                    ])
            }
            blob(mane, [(1, -16), (-2.4, -15), (-5 - reach * 0.6, -10 - reach * 0.5), (-3, -7), (-1, -11)])
            blob(
                coat,
                [
                    (-0.6, -13), (1, -18), (9, -16.4), (15, -17.6), (18.6, -24), (21, -28.4), (24, -26.4),
                    (28.6, -21.4),
                    (27, -18.8), (22.8, -20.6), (21.4, -15), (19, -9.4), (14, -8.6), (6, -9), (0, -8),
                ])
            blob(mane, [(13, -17), (17, -22), (20, -28.4), (21.6, -26), (19, -21), (17, -17)])
            shape(coat, [(20.6, -25.4), (21, -29), (22.8, -25.6)])
            oval(ink.deep, 23, -24.4, 1.1, 1.1)
        }
    }
#endif
