struct LumenReserve: Equatable, Sendable {
    static let overLimit = 8

    let limit: Double
    let days: Int
    let spent: [Double]
    var even: [Double] = []

    var elapsed: Int { spent.count }
    var total: Double { spent.last ?? 0 }
    var hasData: Bool { limit > 0 && days > 0 && elapsed > 0 }
    var isOver: Bool { hasData && total > limit }
    var fraction: Double { days > 0 ? min(Double(elapsed) / Double(days), 1) : 0 }

    var pace: Double {
        let due = evenAmount(at: Double(elapsed))
        guard hasData, due > 0 else { return 0 }
        return total / due
    }

    func lit(spent amount: Double) -> Int {
        guard limit > 0, amount < limit else { return 0 }
        guard amount > 0 else { return LumenHeroThreads.count }
        let share = Int(((limit - amount) / limit * Double(LumenHeroThreads.count)).rounded())
        return min(max(share, 1), LumenHeroThreads.count - 1)
    }

    func overs(spent amount: Double) -> Int {
        guard limit > 0, amount > limit else { return 0 }
        let share = ((amount - limit) / limit * Double(LumenHeroThreads.count)).rounded()
        return Int(min(max(share, 1), Double(Self.overLimit)))
    }

    func depth(_ amount: Double) -> Double {
        guard limit > 0 else { return 0 }
        let threads = Double(LumenHeroThreads.count) * amount / limit
        return min(max(threads, 0), Double(LumenHeroThreads.count + Self.overLimit))
    }

    func evenAmount(at day: Double) -> Double {
        guard days > 0 else { return 0 }
        let place = min(max(day, 0), Double(days))
        guard even.count == days else { return limit * place / Double(days) }
        let index = min(Int(place), days - 1)
        let before = index == 0 ? 0 : even[index - 1]
        return before + (even[index] - before) * (place - Double(index))
    }

    func trackEnd(_ thread: Int) -> Double {
        let part = part(of: thread)
        var before = 0.0
        for day in 0..<max(days, 0) {
            let after = evenAmount(at: Double(day + 1))
            if after >= part {
                return after > before ? Double(day) + (part - before) / (after - before) : Double(day)
            }
            before = after
        }
        return Double(max(days, 0))
    }

    var ends: [Double?] {
        let curve = LumenReserveFlow(spent: spent)
        return (0..<LumenHeroThreads.count).map { thread in
            guard let day = spent.firstIndex(where: { lit(spent: $0) <= thread }) else { return nil }
            let part = thread == 0 ? limit : part(of: thread).nextUp
            return curve.day(reaching: min(part, total)) ?? Double(day)
        }
    }

    var starts: [Double] {
        let curve = LumenReserveFlow(spent: spent)
        return (0..<overs(spent: total)).compactMap { thread in
            guard let day = spent.firstIndex(where: { overs(spent: $0) > thread }) else { return nil }
            let part = thread == 0 ? limit : limit * (1 + (Double(thread) + 0.5) / Double(LumenHeroThreads.count))
            return curve.day(reaching: min(part, total)) ?? Double(day)
        }
    }

    func settling(total: Double, limit ceiling: Double) -> LumenReserve {
        guard let last = spent.indices.last else {
            return LumenReserve(limit: ceiling, days: days, spent: spent, even: even)
        }
        var levels = spent
        levels[last] = max(total, last > 0 ? spent[last - 1] : 0)
        let scale = limit > 0 ? ceiling / limit : 1
        return LumenReserve(limit: ceiling, days: days, spent: levels, even: even.map { $0 * scale })
    }

    private func part(of thread: Int) -> Double {
        let count = Double(LumenHeroThreads.count)
        return thread == 0 ? limit : limit * (count - 0.5 - Double(thread)) / count
    }
}

struct LumenReserveFlow: Equatable, Sendable {
    let knots: [Double]
    let slopes: [Double]

    init(spent: [Double]) {
        let knots = [0] + spent
        let rises = zip(knots, knots.dropFirst()).map { max($1 - $0, 0) }
        var slopes = Array(repeating: 0.0, count: knots.count)
        for index in knots.indices where !rises.isEmpty {
            if index == 0 {
                slopes[index] = rises[0]
            } else if index == rises.count {
                slopes[index] = rises[index - 1]
            } else if rises[index - 1] > 0, rises[index] > 0 {
                slopes[index] = 2 * rises[index - 1] * rises[index] / (rises[index - 1] + rises[index])
            }
        }
        self.knots = knots
        self.slopes = slopes
    }

    func amount(at day: Double) -> Double {
        guard knots.count > 1 else { return knots.first ?? 0 }
        let place = min(max(day, 0), Double(knots.count - 1))
        let index = min(Int(place), knots.count - 2)
        let part = place - Double(index)
        let (square, cube) = (part * part, part * part * part)
        return (2 * cube - 3 * square + 1) * knots[index] + (cube - 2 * square + part) * slopes[index]
            + (3 * square - 2 * cube) * knots[index + 1] + (cube - square) * slopes[index + 1]
    }

    func day(reaching amount: Double) -> Double? {
        guard let index = knots.dropFirst().firstIndex(where: { $0 >= amount }) else { return nil }
        var (low, high) = (Double(index - 1), Double(index))
        for _ in 0..<32 {
            let middle = (low + high) / 2
            if self.amount(at: middle) < amount { low = middle } else { high = middle }
        }
        return high
    }
}
