import Foundation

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
    static let count = 24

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
        let parts = fractions.map { max(0, $0) }
        let total = parts.reduce(0, +)
        guard total > 0, total.isFinite, threads > 0 else { return parts.map { _ in 0 } }
        let shares = parts.map { $0 / total * Double(threads) }
        var counts = shares.map { Int($0) }
        let left = shares.indices.map { shares[$0] - Double(counts[$0]) }
        let order = shares.indices.sorted { left[$0] != left[$1] ? left[$0] > left[$1] : $0 < $1 }
        for index in order.prefix(max(threads - counts.reduce(0, +), 0)) { counts[index] += 1 }
        for index in counts.indices where parts[index] > 0 {
            while counts[index] < least {
                guard let donor = counts.indices.max(by: { counts[$0] < counts[$1] }), counts[donor] > least
                else { return counts }
                counts[donor] -= 1
                counts[index] += 1
            }
        }
        return counts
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

    static func runs(
        onScreen: Bool, sceneActive: Bool, covered: Bool, reduceMotion: Bool, lowPower: Bool
    ) -> Bool {
        onScreen && sceneActive && !covered && !reduceMotion && !lowPower
    }

    static func isHot(_ state: ProcessInfo.ThermalState) -> Bool {
        state == .serious || state == .critical
    }

    struct Hero: Equatable, Sendable {
        let onScreen: Bool
        let sceneActive: Bool
        let covered: Bool
        let reduceMotion: Bool
        let lowPower: Bool
        let hot: Bool

        var runs: Bool {
            LumenLoop.runs(
                onScreen: onScreen, sceneActive: sceneActive, covered: covered, reduceMotion: reduceMotion,
                lowPower: lowPower) && !hot
        }
    }
}
