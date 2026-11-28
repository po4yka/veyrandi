#if DEBUG
    import Foundation

    enum LumenLabMood: Hashable, Sendable {
        case surplus
        case neutral
        case deficit
    }

    enum LumenLabBand {
        static let limit = 0.15
        static let width = 0.14
        static let reach = 0.42

        static func center(tilt: Double) -> Double {
            0.5 + reach * min(max(tilt, -1), 1)
        }

        static func gain(at place: Double, tilt: Double, width: Double = LumenLabBand.width) -> Double {
            let offset = (place - center(tilt: tilt)) / max(width, 0.01)
            return exp(-offset * offset)
        }

        static func strength(_ base: Double, gain: Double, dark: Bool) -> Double {
            let band = min(max(gain, 0), 1)
            return min(max(base * (dark ? 1 + limit * band : 1 - limit * band), 0), 1)
        }
    }

    enum LumenLabThread {
        static let count = 24
        static let lit = 0.7
        static let out = 0.22

        static func speed(pace: Double) -> Double {
            min(max(pace, 0.5), 2)
        }
    }

    struct LumenLabReserve: Equatable, Sendable {
        static let overLimit = 8

        let limit: Double
        let days: Int
        let spent: [Double]

        var elapsed: Int { spent.count }
        var total: Double { spent.last ?? 0 }
        var remaining: Double { limit - total }
        var hasData: Bool { limit > 0 && days > 0 && elapsed > 0 }

        var pace: Double {
            guard hasData else { return 0 }
            return total / (limit * Double(elapsed) / Double(days))
        }

        var mood: LumenLabMood {
            guard hasData else { return .neutral }
            if total > limit { return .deficit }
            return pace <= 1 ? .surplus : .neutral
        }

        func lit(spent amount: Double) -> Int {
            guard limit > 0, amount < limit else { return 0 }
            let share = Int(((limit - amount) / limit * Double(LumenLabThread.count)).rounded())
            return min(max(share, 1), amount > 0 ? LumenLabThread.count - 1 : LumenLabThread.count)
        }

        func over(spent amount: Double) -> Int {
            guard limit > 0, amount > limit else { return 0 }
            let share = Int(((amount - limit) / limit * Double(LumenLabThread.count)).rounded(.up))
            return min(share, Self.overLimit)
        }

        func outDay(_ thread: Int) -> Int? {
            spent.firstIndex { lit(spent: $0) <= thread }
        }

        func overDay(_ thread: Int) -> Int? {
            spent.firstIndex { over(spent: $0) > thread }
        }
    }

    struct LumenLabSnapshot: Equatable, Sendable {
        let assets: Double
        let liabilities: Double

        var net: Double { assets - liabilities }
    }

    enum LumenLabHem {
        static let fullRate = 0.05

        static func rate(_ nets: [Double]) -> Double? {
            guard nets.count > 1, let first = nets.first, let last = nets.last else { return nil }
            let scale = max(abs(first), abs(last))
            guard scale > 0 else { return 0 }
            return (last - first) / scale / Double(nets.count - 1)
        }

        static func speed(_ nets: [Double]) -> Double {
            guard let rate = rate(nets) else { return 0 }
            return 0.5 + 1.5 * min(abs(rate) / fullRate, 1)
        }

        static func mood(net: Double?) -> LumenLabMood {
            guard let net else { return .neutral }
            return net < 0 ? .deficit : .surplus
        }
    }
#endif
