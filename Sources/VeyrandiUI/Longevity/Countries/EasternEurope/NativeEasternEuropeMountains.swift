#if os(iOS)
    import SwiftUI

    struct NativeEasternEuropePeak {
        let apex: (Double, Double)
        let left: Double
        let right: Double
        var base = 132.0
        var snow = 0.0
        var tint: Color?

        private func height(_ part: Double) -> Double { apex.1 + (base - apex.1) * part }

        func edge(_ part: Double, _ foot: Double) -> (Double, Double) {
            (apex.0 + (foot - apex.0) * (part + 0.05 * sin(part * 11)), height(part))
        }

        func spine(_ part: Double) -> (Double, Double) {
            (apex.0 + (right - left) * 0.045 * sin(part * 13) * (0.4 + part), height(part))
        }

        static let steps = [0.0, 0.14, 0.3, 0.5, 0.74, 1.0]
    }

    extension NativeEasternEuropeBrush {
        func peak(_ peak: NativeEasternEuropePeak) {
            let color = peak.tint ?? ink.slope, steps = NativeEasternEuropePeak.steps
            let left = steps.map { peak.edge($0, peak.left) }, right = steps.map { peak.edge($0, peak.right) }
            let spine = steps.map(peak.spine)
            shape(color, left + right.reversed())
            shape(dim(color, 0.3), right + spine.reversed())
            let gully = peak.edge(0.62, peak.left), middle = peak.spine(0.5), low = peak.spine(0.86)
            shape(
                dim(color, 0.14),
                [
                    ((gully.0 + middle.0) / 2, middle.1), middle, low, ((gully.0 + low.0 * 2) / 3, low.1 + 4),
                    ((gully.0 + low.0) / 2, gully.1 + 6),
                ])
            if peak.snow > 0 { cap(peak) }
        }

        private func cap(_ peak: NativeEasternEuropePeak) {
            let snow = peak.snow, steps = NativeEasternEuropePeak.steps.filter { $0 < snow }
            let spine = steps.map(peak.spine) + [peak.spine(snow * 1.22)]
            for (foot, tint) in [(peak.left, ink.pale), (peak.right, ink.stone)] {
                let edge = steps.map { peak.edge($0, foot) } + [peak.edge(snow, foot)]
                let outer = peak.edge(snow, foot), inner = peak.spine(snow * 1.22), span = inner.0 - outer.0
                let teeth = [(0.24, 1.16), (0.42, 0.86), (0.66, 1.3), (0.84, 0.98)].map { part, drop in
                    (outer.0 + span * part, peak.apex.1 + (peak.base - peak.apex.1) * snow * drop)
                }
                shape(tint, edge + teeth + spine.reversed())
            }
        }
    }
#endif
