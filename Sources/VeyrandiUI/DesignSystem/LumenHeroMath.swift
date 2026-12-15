import Foundation
import VeyrandiPresentation

enum LumenHeroMood: Hashable, Sendable {
    case surplus
    case neutral
    case deficit
}

enum LumenHeroBand {
    static let limit = 0.25
    static let width = 0.14
    static let reach = 0.42
    static let spread = 2.5
    static let steps = 24
    static let fade = 0.3
    static let least = 0.02

    static func presence(tilt: Double) -> Double {
        min(abs(tilt) / fade, 1)
    }

    static func center(tilt: Double) -> Double {
        0.5 + reach * min(max(tilt, -1), 1)
    }

    static func gain(at place: Double, tilt: Double, width: Double = LumenHeroBand.width) -> Double {
        let offset = (place - center(tilt: tilt)) / max(width, 0.01)
        return exp(-offset * offset)
    }

    static func strength(_ base: Double, gain: Double, dark: Bool) -> Double {
        let band = min(max(gain, 0), 1)
        return min(max(base * (dark ? 1 + limit * band : 1 - limit * band), 0), 1)
    }

    static func profile(peak: Double) -> [(place: Double, cover: Double)] {
        (0...steps).map { step in
            let place = Double(step) / Double(steps)
            let offset = (place - 0.5) * spread * 2
            return (place, peak * exp(-offset * offset))
        }
    }
}

enum LumenHeroThreads {
    static let count = LumenSpectrumShares.count

    static func speed(pace: Double) -> Double {
        0.55 + 0.9 * min(1.5, max(0, pace))
    }

    static func lit(income: Double, spending: Double) -> Int {
        let total = max(income, spending)
        guard total > 0, income != spending else { return 0 }
        let through = min(income, spending)
        let share = Int(((1 - through / total) * Double(count)).rounded())
        return min(max(share, 1), through > 0 ? count - 1 : count)
    }

    static func split(_ fractions: [Double], into threads: Int, least: Int = 0) -> [Int] {
        LumenSpectrumShares.split(fractions, into: threads, least: least)
    }

    static func ease(_ value: CGFloat) -> CGFloat {
        let part = min(max(value, 0), 1)
        return part * part * part * (part * (part * 6 - 15) + 10)
    }

    static func seed(_ index: Int) -> Double {
        Double((index * 37) % count) / Double(count)
    }

    static func turn(seed: Double, time: Double) -> Double {
        (time * (0.12 + 0.06 * seed) + seed * 7).truncatingRemainder(dividingBy: 1)
    }

    static func head(turn: Double) -> CGFloat {
        CGFloat(turn) * 1.35 - 0.1
    }
}

struct LumenHeroPace: Equatable, Sendable {
    private var phase = 0.0
    private var mark = 0.0
    private(set) var speed: Double

    init(speed: Double = 1) {
        self.speed = speed
    }

    func time(at elapsed: Double) -> Double {
        phase + (elapsed - mark) * speed
    }

    mutating func change(to speed: Double, at elapsed: Double) {
        phase = time(at: elapsed)
        mark = elapsed
        self.speed = speed
    }
}

struct LumenLoop: Equatable, Sendable {
    private(set) var elapsed = 0.0
    private var resumed: Date?

    var isRunning: Bool { resumed != nil }

    mutating func set(running: Bool, at date: Date) {
        guard running != isRunning else { return }
        elapsed = time(at: date)
        resumed = running ? date : nil
    }

    func time(at date: Date) -> Double {
        elapsed + (resumed.map { max(0, date.timeIntervalSince($0)) } ?? 0)
    }

    static func isHot(_ state: ProcessInfo.ThermalState) -> Bool {
        state == .serious || state == .critical
    }

    struct Conditions: Equatable, Sendable {
        let onScreen: Bool
        let sceneActive: Bool
        let covered: Bool
        let reduceMotion: Bool
        let lowPower: Bool
        let hot: Bool

        var runs: Bool {
            onScreen && sceneActive && !covered && !reduceMotion && !lowPower && !hot
        }
    }
}
