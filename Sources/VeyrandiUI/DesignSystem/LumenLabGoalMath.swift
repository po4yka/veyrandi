#if DEBUG
    import Foundation

    enum LumenLabGoalMath {
        static let rays = 50
        static let bandWidth = 30.0
        static let frontPower = 2.4
        static let rise = 0.08
        static let fall = 0.12
        static let pulsePeak = 0.2

        static func lit(fraction: Double, count: Int = rays) -> Int {
            guard fraction.isFinite, fraction > 0, count > 0 else { return 0 }
            if fraction >= 1 { return count }
            return min(Int((fraction * Double(count) + 1e-9).rounded(.down)), count - 1)
        }

        static func shown(rest: Double, closing: Double) -> Double {
            let part = min(max(closing, 0), 1)
            return min(max(rest, 0), 1) * (1 - part) + part
        }

        static func percent(fraction: Double, closing: Double) -> Int {
            guard closing < 1 else { return 100 }
            let value = shown(rest: fraction, closing: closing) * 100
            return min(Int(value.rounded(.down)), fraction >= 1 ? 100 : 99)
        }

        static func reach(originX: Double, originY: Double, width: Double, height: Double) -> Double {
            let across = max(originX, width - originX)
            let down = max(originY, height - originY)
            return (across * across + down * down).squareRoot()
        }

        static func front(phase: Double, reach: Double, width: Double = bandWidth) -> Double {
            let part = pow(min(max(phase, 0), 1), frontPower)
            return -width + (reach + 2 * width) * part
        }

        static func strength(phase: Double) -> Double {
            guard phase > 0, phase < 1 else { return 0 }
            return min(phase / rise, (1 - phase) / fall, 1)
        }

        static func pulse(phase: Double) -> Double {
            guard phase > 0, phase < 1 else { return 0 }
            return phase < pulsePeak ? phase / pulsePeak : (1 - phase) / (1 - pulsePeak)
        }
    }
#endif
