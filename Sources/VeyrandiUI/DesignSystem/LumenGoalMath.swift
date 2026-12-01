import Foundation

struct LumenGoalShape: Equatable, Sendable {
    var count = LumenHeroThreads.count
    var pitch: CGFloat = 2.5
    var bleed: CGFloat = 14
    var target: CGFloat = 5
    var over: CGFloat = 5
    var bulge: CGFloat = 10
    var lens = LumenGoalMath.lensPlace
    var gap = LumenGoalMath.gap

    static let page = LumenGoalShape()
    static let tile = LumenGoalShape(count: 10, bleed: 10, target: 4, over: 4, bulge: 7, gap: 8)
}

enum LumenGoalMath {
    static let bandWidth = 30.0
    static let frontPower = 2.4
    static let rise = 0.08
    static let fall = 0.12
    static let pulsePeak = 0.2
    static let lensPlace = 0.4
    static let gap = 10.0

    static func rest(fraction: Double, length: Double, gap: Double = gap) -> Double {
        guard fraction.isFinite, fraction > 0, length > 0 else { return 0 }
        if fraction >= 1 { return 1 }
        return min(fraction, max(0, 1 - gap / length))
    }

    static func level(_ level: Double, center: Double, place: Double, lens: Double = lensPlace) -> Double {
        guard place > lens, lens < 1 else { return level }
        return level + (center - level) * min((place - lens) / (1 - lens), 1)
    }

    static func shown(rest: Double, closing: Double) -> Double {
        let part = min(max(closing, 0), 1)
        return min(max(rest, 0), 1) * (1 - part) + part
    }

    static func lit(rest: Double, closing: Double, growth: Double) -> Double {
        shown(rest: rest, closing: closing) * min(max(growth, 0), 1)
    }

    static func reach(originX: Double, originY: Double, width: Double, height: Double) -> Double {
        let across = max(originX, width - originX)
        let down = max(originY, height - originY)
        return (across * across + down * down).squareRoot()
    }

    static func front(phase: Double, reach: Double, width: Double = bandWidth) -> Double {
        let part = Foundation.pow(min(max(phase, 0), 1), frontPower)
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
