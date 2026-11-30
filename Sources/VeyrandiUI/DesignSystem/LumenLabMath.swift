#if DEBUG
    import Foundation

    enum LumenLabThread {
        static let count = LumenHeroThreads.count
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

        var mood: LumenHeroMood {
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
#endif
