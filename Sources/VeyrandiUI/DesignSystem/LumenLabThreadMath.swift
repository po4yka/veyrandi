#if DEBUG
    import Foundation

    struct LumenLabWorkMonth: Equatable, Sendable {
        static let mostPasses = 62.0
        static let week = 5.0

        let earned: Double?
        let parts: [Double]

        var spent: Double { parts.reduce(0, +) }
        var left: Double { max((earned ?? spent) - spent, 0) }
        var over: Double { max(spent - (earned ?? spent), 0) }
        var length: Double { max(earned ?? spent, spent) }
        var pass: Double { length > Self.mostPasses ? Self.week : 1 }
        var passes: Int { Int((length / pass).rounded(.up)) }
        var firstOwnDay: Int? { left > 0 ? Int(spent) + 1 : nil }

        func span(_ part: Int) -> ClosedRange<Double> {
            let start = parts.prefix(part).reduce(0, +)
            return start...(start + parts[part])
        }

        func part(at day: Double) -> Int? {
            parts.indices.first { span($0).contains(day) }
        }

        func part(inPass index: Int) -> Int? {
            part(at: (Double(index) + 0.5) * pass)
        }
    }

    struct LumenLabPromise: Equatable, Sendable {
        enum Term: Equatable, Sendable {
            case open
            case until(month: Int)
            case once(month: Int)
        }

        static let months = 12

        let days: Double
        let term: Term

        var end: Int? {
            switch term {
            case .open: nil
            case .until(let month), .once(let month): month
            }
        }
        var total: Double { (1...Self.months).reduce(0) { $0 + load(month: $1) } }
        var threads: Int { max(Int(days.rounded(.up)), 1) }

        func load(month: Int) -> Double {
            switch term {
            case .open: days
            case .until(let last): month <= last ? days : 0
            case .once(let only): month == only ? days : 0
            }
        }

        static func load(_ promises: [Self], month: Int) -> Double {
            promises.reduce(0) { $0 + $1.load(month: month) }
        }
    }

    struct LumenLabThingTime: Equatable, Sendable {
        static let floor = 1.0
        static let first = 30

        let minutes: Double
        let days: Int

        var today: Double { minutes(on: Double(days)) }
        var fine: Int { max(Int((minutes / Self.floor).rounded(.up)), 1) }
        var end: Double { Double(max(min(max(days * 2, Self.first), fine), days, 2)) }

        func minutes(on day: Double) -> Double { minutes / max(day, 1) }
        func place(of day: Double) -> Double { ((min(max(day, 1), end) - 1) / (end - 1)).squareRoot() }
        func day(at place: Double) -> Double { 1 + pow(min(max(place, 0), 1), 2) * (end - 1) }

        func thickness(on day: Double, against most: Double? = nil) -> Double {
            let full = max(most ?? minutes, Self.floor * 2)
            return min(max(log(max(minutes(on: day), Self.floor)) / log(full), 0), 1)
        }
    }
#endif
