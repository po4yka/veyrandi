import Foundation

struct WorkThread: Equatable, Sendable {
    static let mostPasses = 62.0
    static let week = 5.0

    let earned: Double?
    let parts: [Double]

    init(earned: Double?, parts: [Double]) {
        self.earned = earned.map(Self.snapped)
        self.parts = parts
    }

    var spent: Double { Self.snapped(parts.reduce(0, +)) }
    var left: Double { max((earned ?? spent) - spent, 0) }
    var length: Double { Self.snapped(spent + left) }
    var pass: Double { Self.unit(length, most: Self.mostPasses) }
    var passes: Int { max(Int((length / pass).rounded(.up)), 1) }
    var coveredDay: Int? { left > 0 && spent > 0 ? Int(min(spent.rounded(.up), 1e9)) : nil }
    var spans: [ClosedRange<Double>] {
        var sum = 0.0
        var ends = parts.map { part in
            sum += part
            return Self.snapped(sum)
        }
        if left > 0 { ends.append(length) }
        return zip([0] + ends, ends).map { $0...$1 }
    }

    static func unit(_ days: Double, most: Double) -> Double {
        days > most ? week * (days / week / most).rounded(.up) : 1
    }

    private static func snapped(_ days: Double) -> Double { (days * 1e6).rounded() / 1e6 }

    func span(at place: Double, height: Double = 0.5) -> Int? {
        let index = min(Int(max(place, 0) * Double(passes)), passes - 1)
        let part = min(max(index.isMultiple(of: 2) ? height : 1 - height, 0), 1)
        let day = min((Double(index) + part) * pass, length)
        return spans.lastIndex { $0.lowerBound < $0.upperBound && $0.contains(day) }
    }
}

struct PromiseThread: Equatable, Sendable {
    struct Run: Equatable {
        let months: Range<Int>
        let strength: Double
    }

    static let mostThreads = 24.0

    let months: [Double]
    let end: Double?

    var threads: Int { max(Int((months.max() ?? 0).rounded(.up)), 1) }

    static func unit(most days: Double) -> Double { WorkThread.unit(days, most: mostThreads) }

    func runs(ofThread thread: Int) -> [Run] {
        var runs: [Run] = []
        for (month, days) in months.enumerated() {
            let strength = min(max(days - Double(thread), 0), 1)
            if let last = runs.last, last.months.upperBound == month, last.strength == strength {
                runs[runs.count - 1] = Run(months: last.months.lowerBound..<(month + 1), strength: strength)
            } else if strength > 0 {
                runs.append(Run(months: month..<(month + 1), strength: strength))
            }
        }
        return runs
    }
}

struct ThingThread: Equatable, Sendable {
    static let floor = 1.0
    static let first = 30.0
    static let steps = 60

    let minutes: Double
    let days: Int
    let ended: Bool

    var today: Double { minutes(on: Double(days)) }
    var end: Double {
        let age = Double(max(days, 2))
        return ended ? age : max(min(max(age * 2, Self.first), (minutes / Self.floor).rounded(.up)), age)
    }
    private var now: Int { Self.step(at: place(of: Double(days))) }

    func minutes(on day: Double) -> Double { minutes / max(day, 1) }
    func place(of day: Double) -> Double { ((min(max(day, 1), end) - 1) / (end - 1)).squareRoot() }
    func day(at place: Double) -> Int {
        let day = Int((1 + pow(min(max(place, 0), 1), 2) * (end - 1)).rounded())
        return ended ? min(day, days) : day
    }

    static func place(of step: Int) -> Double { (Double(step) + 0.5) / Double(steps) }
    private static func step(at place: Double) -> Int { min(Int(max(place, 0) * Double(steps)), steps - 1) }

    func selection(at place: Double) -> Int? {
        let step = Self.step(at: place)
        return step == now ? nil : step
    }

    func selection(after step: Int?, later: Bool) -> Int? {
        let day = step.map { self.day(at: Self.place(of: $0)) } ?? days
        var next = step ?? now
        repeat {
            next += later ? 1 : -1
            guard (0..<Self.steps).contains(next) else { return step }
        } while next != now && self.day(at: Self.place(of: next)) == day
        return next == now ? nil : next
    }

    func thickness(on day: Double, against most: Double? = nil) -> Double {
        let full = max(most ?? minutes, Self.floor * 2)
        return min(max(log(max(minutes(on: day), Self.floor)) / log(full), 0), 1)
    }
}
