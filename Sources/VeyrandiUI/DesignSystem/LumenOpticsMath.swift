import CoreGraphics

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

enum LumenOpticsReach {
    static let margin = 40.0
    static let lead = 240.0

    static func draws(_ size: CGSize, in viewport: CGRect?, margin: Double = LumenOpticsReach.margin) -> Bool {
        guard let viewport else { return true }
        return viewport.insetBy(dx: 0, dy: -margin).intersects(CGRect(origin: .zero, size: size))
    }
}

enum LumenOpticsProfile {
    struct Query: Equatable, Sendable {
        var time: Float
        var seed: Float
        var offset: Float
    }

    static let origin: Float = -512
    static let step: Float = 4
    static let count = 513
    static let width = 7
    static let rate: Float = 30

    static func values(_ query: Query) -> [Float] {
        let base = UInt32(query.seed * 1000)
        let time = query.time
        var values = [Float](repeating: 0, count: count * width)
        for index in 0..<count {
            let place = origin + step * Float(index)
            for band in 0..<2 {
                let depth = Float(band)
                let seed = base &* 13 &+ UInt32(depth * 71) &+ 1
                let along = place / (200 - 40 * depth) + query.offset
                let slow = noise(SIMD2(along * 0.9 + time * 0.010, 0.5), seed)
                let warp =
                    0.65 * noise(SIMD2(along * 0.9 + 4 * slow, time * 0.02 + 5.2), seed &+ 11)
                    + 0.35 * noise(SIMD2(along * 1.9 + 4 * slow + 17.1, time * 0.03 + 9.1), seed &+ 12)
                let areas = smooth(0.25, 0.75, noise(SIMD2(along * 2.2 - time * 0.015, 7), seed &+ 37))
                let first = index * width + band * 3
                values[first] = warp
                values[first + 1] = slow
                values[first + 2] = areas
            }
            values[index * width + 6] = noise(
                SIMD2(place / 240 + query.offset + time * 0.005, 3.3), base &+ 91)
        }
        return values
    }

    static func pcg(_ value: UInt32) -> UInt32 {
        let state = value &* 747_796_405 &+ 2_891_336_453
        let word = ((state >> ((state >> 28) &+ 4)) ^ state) &* 277_803_737
        return (word >> 22) ^ word
    }

    static func hash(_ column: Int32, _ row: Int32, _ seed: UInt32) -> Float {
        let mixed = pcg(UInt32(bitPattern: column) &+ pcg(UInt32(bitPattern: row) &+ pcg(seed)))
        return Float(mixed >> 8) * (1 / 16_777_216)
    }

    static func noise(_ point: SIMD2<Float>, _ seed: UInt32) -> Float {
        let cell = point.rounded(.down)
        let part = point - cell
        let curve = part * part * part * (part * (part * 6 - 15) + 10)
        let column = Int32(cell.x)
        let row = Int32(cell.y)
        let upper = hash(column, row, seed) + (hash(column + 1, row, seed) - hash(column, row, seed)) * curve.x
        let lower =
            hash(column, row + 1, seed) + (hash(column + 1, row + 1, seed) - hash(column, row + 1, seed)) * curve.x
        return upper + (lower - upper) * curve.y
    }

    static func smooth(_ low: Float, _ high: Float, _ value: Float) -> Float {
        let part = min(max((value - low) / (high - low), 0), 1)
        return part * part * (3 - 2 * part)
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
