#if os(iOS)
    import SwiftUI

    struct NativeMiddleEastGait {
        let reach: Double
        let lift: Double
        let stance: Double
        var phase: Double

        init(reach: Double, lift: Double, stance: Double = 0.62, distance: Double, scale: Double, travel: Double) {
            self.reach = reach
            self.lift = lift
            self.stance = stance
            phase = 0.12 - (1 - travel) * distance * stance / (scale * reach * 2)
        }

        func foot(_ offset: Double) -> SIMD2<Double> {
            let turn = phase + offset, part = turn - floor(turn)
            guard part >= stance else { return [reach - 2 * reach * part / stance, 0] }
            let swing = (part - stance) / (1 - stance)
            return [-reach * cos(swing * .pi), -lift * sin(swing * .pi)]
        }
    }

    struct NativeMiddleEastLimb {
        let hip: SIMD2<Double>
        let upper: Double
        let lower: Double
        let width: SIMD3<Double>
        let hind: Bool

        func joints(_ step: SIMD2<Double>) -> (knee: SIMD2<Double>, foot: SIMD2<Double>) {
            let target = SIMD2(hip.x + step.x, step.y), run = target - hip
            let span = min(max(hypot(run.x, run.y), abs(upper - lower) + 0.01), upper + lower - 0.01)
            let along = (span * span + upper * upper - lower * lower) / (2 * span)
            let away = sqrt(max(upper * upper - along * along, 0)) * (hind ? 1 : -1)
            let unit = run / max(hypot(run.x, run.y), 0.001)
            return (hip + unit * along + SIMD2(-unit.y, unit.x) * away, hip + unit * span)
        }
    }

    extension GraphicsContext {
        func middleEastLimb(
            _ limb: NativeMiddleEastLimb, _ step: SIMD2<Double>, _ color: Color, shin: Color? = nil, hoof: Color
        ) {
            let (knee, foot) = limb.joints(step)
            let thigh = limb.width.x / 2, joint = limb.width.y / 2, ankle = limb.width.z / 2
            var upper = Path.middleEastTaper(limb.hip, knee, thigh, joint)
            let lower = Path.middleEastTaper(knee, foot, joint, ankle)
            if let shin { fill(lower, with: .color(shin)) } else { upper.addPath(lower) }
            fill(upper, with: .color(color))
            let toe = foot + (knee - foot) * 0.13
            fill(
                .polygon([
                    (toe.x - ankle, toe.y), (toe.x + ankle, toe.y), (foot.x + ankle * 1.7, foot.y),
                    (foot.x - ankle * 1.1, foot.y),
                ]), with: .color(hoof))
        }
    }

    extension Path {
        static func middleEastTaper(
            _ start: SIMD2<Double>, _ end: SIMD2<Double>, _ first: Double, _ last: Double
        ) -> Path {
            let run = end - start, size = max(hypot(run.x, run.y), 0.001), side = SIMD2(-run.y, run.x) / size
            var path = Path.polygon(
                [start - side * first, end - side * last, end + side * last, start + side * first].map { ($0.x, $0.y) })
            path.addEllipse(
                in: CGRect(x: start.x - first, y: start.y - first, width: first * 2, height: first * 2))
            path.addEllipse(in: CGRect(x: end.x - last, y: end.y - last, width: last * 2, height: last * 2))
            return path
        }
    }
#endif
