#if DEBUG
    import Foundation

    struct LumenTiltFilter: Sendable {
        var minimumCutoff = 1.0
        var speedGain = 4.0
        var rateCutoff = 1.0
        private var value: Double?
        private var rate = 0.0

        mutating func next(_ sample: Double, after interval: Double) -> Double {
            guard interval > 0, let last = value else {
                value = sample
                return sample
            }
            rate += Self.blend(cutoff: rateCutoff, interval: interval) * ((sample - last) / interval - rate)
            let cutoff = minimumCutoff + speedGain * abs(rate)
            let next = last + Self.blend(cutoff: cutoff, interval: interval) * (sample - last)
            value = next
            return next
        }

        static func blend(cutoff: Double, interval: Double) -> Double {
            let time = 1 / (2 * Double.pi * cutoff)
            return 1 / (1 + time / interval)
        }
    }

    enum LumenTiltAngle {
        static func angles(gravity: SIMD3<Double>) -> SIMD2<Double> {
            SIMD2(atan2(gravity.x, hypot(gravity.y, gravity.z)), atan2(-gravity.z, -gravity.y))
        }

        static func lean(from rest: SIMD2<Double>, to now: SIMD2<Double>) -> SIMD2<Double> {
            var pitch = now.y - rest.y
            if pitch > .pi { pitch -= 2 * .pi }
            if pitch < -.pi { pitch += 2 * .pi }
            return SIMD2(now.x - rest.x, pitch)
        }
    }

    struct LumenScrollSway: Sendable {
        private var offset: Double?
        private var stamp: TimeInterval?
        private var speed = 0.0

        static let full = 1500.0
        static let settle = 0.25

        mutating func move(to offset: Double, at time: TimeInterval) {
            if let last = self.offset, let stamp, time > stamp {
                let measured = (offset - last) / (time - stamp)
                speed += (measured - speed) * min((time - stamp) / 0.05, 1)
            }
            self.offset = offset
            stamp = time
        }

        func value(at time: TimeInterval) -> Double {
            guard let stamp else { return 0 }
            let rest = exp(-max(time - stamp, 0) / Self.settle)
            return min(max(speed / Self.full, -1), 1) * rest
        }
    }

    enum LumenOpticsContrast {
        static func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }

        static func luminance(_ color: SIMD3<Double>) -> Double {
            0.2126 * linear(color.x) + 0.7152 * linear(color.y) + 0.0722 * linear(color.z)
        }

        static func luminance(_ color: SIMD3<Double>, gain: Double) -> Double {
            let red = min(linear(color.x) * gain, 1)
            let green = min(linear(color.y) * gain, 1)
            let blue = min(linear(color.z) * gain, 1)
            return 0.2126 * red + 0.7152 * green + 0.0722 * blue
        }

        static func over(_ color: SIMD3<Double>, alpha: Double, on ground: SIMD3<Double>) -> SIMD3<Double> {
            color * alpha + ground * (1 - alpha)
        }

        static func ratio(ink: SIMD4<Double>, on ground: SIMD3<Double>) -> Double {
            let text = luminance(over(SIMD3(ink.x, ink.y, ink.z), alpha: ink.w, on: ground))
            let back = luminance(ground)
            return (max(text, back) + 0.05) / (min(text, back) + 0.05)
        }

        static func lowest(
            inks: [SIMD4<Double>], tints: [SIMD3<Double>], alpha: Double, grounds: [SIMD3<Double>],
            veil: (color: SIMD3<Double>, share: Double)? = nil
        ) -> Double {
            var lowest = Double.infinity
            for ground in grounds {
                for tint in tints {
                    let tinted = over(tint, alpha: alpha, on: ground)
                    var surfaces = [tinted]
                    if let veil { surfaces.append(tinted * (1 - veil.share) + veil.color * veil.share) }
                    for surface in surfaces {
                        for ink in inks { lowest = min(lowest, ratio(ink: ink, on: surface)) }
                    }
                }
            }
            return lowest
        }

        static func limit(
            inks: [SIMD4<Double>], tints: [SIMD3<Double>], grounds: [SIMD3<Double>],
            veil: (color: SIMD3<Double>, share: Double)? = nil, floor: Double = 4.5
        ) -> Double {
            guard lowest(inks: inks, tints: tints, alpha: 0, grounds: grounds, veil: veil) >= floor else { return 0 }
            guard lowest(inks: inks, tints: tints, alpha: 1, grounds: grounds, veil: veil) < floor else { return 1 }
            var low = 0.0
            var high = 1.0
            for _ in 0..<20 {
                let middle = (low + high) / 2
                if lowest(inks: inks, tints: tints, alpha: middle, grounds: grounds, veil: veil) >= floor {
                    low = middle
                } else {
                    high = middle
                }
            }
            return low
        }
    }
#endif
