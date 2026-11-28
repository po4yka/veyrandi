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
