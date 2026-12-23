#if os(iOS)
    import SwiftUI

    struct NativeEasternEuropeWing {
        let root: (Double, Double)
        let span: Double
        let chord: Double
        let sweep: Double

        func point(_ out: Double, _ back: Double) -> (Double, Double) {
            (root.0 - back * chord + sweep * out, root.1 - span * out)
        }
    }

    extension NativeEasternEuropeBrush {
        func wing(_ wing: NativeEasternEuropeWing, cover: Color, flight: Color) {
            shape(
                flight,
                [
                    (0, 0), (0.5, -0.12), (0.86, -0.02), (1, 0.2), (0.92, 0.28), (0.97, 0.4), (0.87, 0.46),
                    (0.9, 0.58), (0.79, 0.62), (0.81, 0.74), (0.66, 0.76), (0.42, 0.9), (0.14, 1), (0, 0.96),
                ].map(wing.point))
            shape(
                cover,
                [(0, 0), (0.5, -0.12), (0.74, -0.06), (0.66, 0.2), (0.46, 0.42), (0.2, 0.54), (0, 0.58)]
                    .map(wing.point))
        }

        func wader(_ flap: Double, body: Color, flight: Color, limb: Color, neck: Color) {
            wing(
                NativeEasternEuropeWing(root: (3, -1.6), span: 14 * flap + 2, chord: 7.4, sweep: -2),
                cover: dim(body, 0.22), flight: dim(flight, 0.4))
            for drop in [0.0, 1.0] { line(limb, 0.9, [(-7, 0.8 + drop * 0.5), (-18, 2.2 + drop * 1.2)]) }
            shape(body, [(-6, -1.4), (-11.4, -0.4), (-10.4, 1.7), (-5, 2)])
            blob(body, [(-8, 0.4), (-5, -2.7), (1, -3.2), (6.4, -2.4), (8.6, -0.6), (4.6, 1.8), (-2, 2.9), (-6, 2.4)])
            thread(neck, 1.7, [(5.6, -1), (8.6, -1.9), (11.6, -2.6), (14, -2.8)])
            oval(neck, 12.6, -4.3, 3.6, 3)
            shape(limb, [(15.6, -3.8), (22.6, -2.2), (15.6, -1.9)])
            oval(ink.deep, 14.2, -3.5, 0.9, 0.9)
            wing(
                NativeEasternEuropeWing(root: (3.4, -0.6), span: 16 * flap, chord: 8.2, sweep: -4.4),
                cover: body, flight: flight)
        }

        func limb(_ color: Color, _ width: Double, _ joints: [(Double, Double)]) {
            line(color, width, Array(joints.prefix(2)))
            line(color, width * 0.62, Array(joints.dropFirst()))
            if let hoof = joints.last { box(ink.deep, hoof.0 - width * 0.42, hoof.1 - 0.7, width * 0.95, 1.2) }
        }

        func horse(_ coat: Color, _ mane: Color, phase: Double, reach: Double) {
            for (hip, lag, near) in [(3.4, 2.4, false), (16.0, 0.4, false), (4.6, 0.0, true), (17.4, 3.4, true)] {
                let swing = sin(phase + lag) * reach, lift = max(0, cos(phase + lag)) * reach * 0.7
                limb(
                    near ? coat : shade(coat), 2.7,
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
            blob(shade(coat), [(1, -10.6), (7, -11), (14, -10.6), (18.6, -11), (14, -8.8), (6, -9), (1.4, -8.6)])
            blob(mane, [(13, -17), (17, -22), (20, -28.4), (21.6, -26), (19, -21), (17, -17)])
            shape(coat, [(20.6, -25.4), (21, -29), (22.8, -25.6)])
            oval(ink.deep, 23, -24.4, 1.1, 1.1)
            oval(shade(coat), 26.4, -20.9, 1, 0.9)
        }
    }
#endif
