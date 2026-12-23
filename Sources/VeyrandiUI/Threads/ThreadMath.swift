import Foundation

struct WorkThread: Equatable, Sendable {
    static let mostPasses = 62.0
    static let week = 5.0

    let earned: Double?
    let parts: [Double]

    init(earned: Double?, parts: [Double]) {
        self.earned = earned.map(Self.snapped)
        self.parts = parts.map(Self.snapped)
    }

    var spent: Double { Self.snapped(parts.reduce(0, +)) }
    var left: Double { max((earned ?? spent) - spent, 0) }
    var length: Double { max(earned ?? spent, spent) }
    var pass: Double { Self.unit(length, most: Self.mostPasses) }
    var passes: Int { max(Int((length / pass).rounded(.up)), 1) }
    var firstOwnDay: Int? { left > 0 && spent >= 1 ? Int(spent) + 1 : nil }
    var spans: [ClosedRange<Double>] {
        var start = 0.0
        var spans: [ClosedRange<Double>] = []
        for part in left > 0 ? parts + [left] : parts {
            spans.append(Self.snapped(start)...Self.snapped(start + part))
            start += part
        }
        return spans
    }

    static func unit(_ days: Double, most: Double) -> Double {
        days > most ? week * (days / week / most).rounded(.up) : 1
    }

    private static func snapped(_ days: Double) -> Double { (days * 1e6).rounded() / 1e6 }

    func days(of span: Int) -> ClosedRange<Int> {
        let span = spans[span]
        let first = Int(span.lowerBound) + 1
        return first...max(Int(span.upperBound.rounded(.up)), first)
    }

    func span(at place: Double) -> Int? {
        let index = min(Int(max(place, 0) * Double(passes)), passes - 1)
        let day = min((Double(index) + 0.5) * pass, length)
        return spans.firstIndex { $0.contains(day) }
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

    func continues(_ run: Run) -> Bool {
        end == nil && run.months.count > 1 && run.months.last == months.lastIndex { $0 > 0 }
    }
}

struct ThingThread: Equatable, Sendable {
    static let floor = 1.0
    static let first = 30

    let minutes: Double
    let days: Int
    let ended: Bool

    var today: Double { minutes(on: Double(days)) }
    var end: Double {
        if ended { return Double(max(days, 2)) }
        let fine = max(Int((minutes / Self.floor).rounded(.up)), 1)
        return Double(max(min(max(days * 2, Self.first), fine), days, 2))
    }

    func minutes(on day: Double) -> Double { minutes / max(day, 1) }
    func place(of day: Double) -> Double { ((min(max(day, 1), end) - 1) / (end - 1)).squareRoot() }
    func day(at place: Double) -> Int { Int((1 + pow(min(max(place, 0), 1), 2) * (end - 1)).rounded()) }

    func thickness(on day: Double, against most: Double? = nil) -> Double {
        let full = max(most ?? minutes, Self.floor * 2)
        return min(max(log(max(minutes(on: day), Self.floor)) / log(full), 0), 1)
    }
}
