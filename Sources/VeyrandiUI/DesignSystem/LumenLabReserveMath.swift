#if DEBUG
    import Foundation

    enum LumenLabReserveVariant: String, CaseIterable, Sendable {
        case prototype
        case glow
        case strata
        case wedge
        case carry

        var strata: Bool { self == .strata || wedge }
        var wedge: Bool { self == .wedge || self == .carry }
        var carry: Bool { self == .carry }
    }

    extension LumenLabReserve {
        var even: Double {
            guard days > 0 else { return 0 }
            return limit * Double(elapsed) / Double(days)
        }

        var ahead: Int { lit(spent: total) - lit(spent: even) }

        var crossing: Int? { spent.firstIndex { $0 > limit } }

        func overs(spent amount: Double) -> Int {
            guard limit > 0, amount > limit else { return 0 }
            let share = Int(((amount - limit) / limit * Double(LumenLabThread.count)).rounded())
            return min(max(share, 1), Self.overLimit)
        }

        func oversDay(_ thread: Int) -> Int? {
            spent.firstIndex { overs(spent: $0) > thread }
        }

        func evenDay(_ thread: Int) -> Double {
            Double(days) * (1 - (Double(thread) + 0.5) / Double(LumenLabThread.count))
        }

        func depth(_ amount: Double) -> Double {
            guard limit > 0 else { return 0 }
            let threads = Double(LumenLabThread.count) * amount / limit
            return min(max(threads, 0), Double(LumenLabThread.count + Self.overLimit))
        }
    }

    struct LumenLabReserveFlow: Equatable, Sendable {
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

    extension LumenLabReserve {
        func ends(flow: Bool) -> [Double?] {
            let curve = LumenLabReserveFlow(spent: spent)
            return (0..<LumenLabThread.count).map { thread in
                guard let day = outDay(thread) else { return nil }
                guard flow else { return Double(day) }
                let count = Double(LumenLabThread.count)
                let part = thread == 0 ? limit : (limit * (count - 0.5 - Double(thread)) / count).nextUp
                return curve.day(reaching: min(part, total)) ?? Double(day)
            }
        }

        func starts(flow: Bool) -> [Double] {
            let curve = LumenLabReserveFlow(spent: spent)
            return (0..<overs(spent: total)).compactMap { thread in
                guard let day = oversDay(thread) else { return nil }
                guard flow else { return Double(day) }
                let part = thread == 0 ? limit : limit * (1 + (Double(thread) + 0.5) / Double(LumenLabThread.count))
                return curve.day(reaching: min(part, total)) ?? Double(day)
            }
        }
    }

    struct LumenLabReserveSpend: Equatable, Sendable {
        let reserve: LumenLabReserve
        let parts: [[Double]]

        var takers: [Int?] { (0..<LumenLabThread.count).map(taker) }

        func taker(_ thread: Int) -> Int? {
            guard reserve.limit > 0, reserve.outDay(thread) != nil else { return nil }
            let share = reserve.limit / Double(LumenLabThread.count)
            let low = share * Double(LumenLabThread.count - 1 - thread)
            let high = low + share
            var sums: [Double] = []
            var start = 0.0
            for day in parts {
                for (kind, amount) in day.enumerated() where amount > 0 {
                    let end = start + amount
                    let part = min(end, high) - max(start, low)
                    if part > 0 {
                        if sums.count <= kind { sums += Array(repeating: 0, count: kind + 1 - sums.count) }
                        sums[kind] += part
                    }
                    start = end
                }
            }
            guard let most = sums.max(), most > 0 else { return nil }
            return sums.firstIndex(of: most)
        }
    }

    enum LumenLabReserveBand {
        static let limits = 0.15...0.4
        static let chosen = LumenHeroBand.limit

        static func cover(
            at place: Double, tilt: Double, width: Double = LumenHeroBand.width, limit: Double = LumenHeroBand.limit
        ) -> Double {
            let most = min(max(limit, limits.lowerBound), limits.upperBound)
            return most * min(max(LumenHeroBand.gain(at: place, tilt: tilt, width: width), 0), 1)
        }

        static func strength(_ base: Double, cover: Double) -> Double {
            base * (1 - cover)
        }
    }

    enum LumenLabReserveRun {
        static let least = 10.0

        static func span(turn: Double, start: Double, end: Double) -> ClosedRange<Double>? {
            let length = end - start
            guard length > 0 else { return nil }
            let tail = max(0.22 * length, min(length, least))
            let front = start + min(max(turn, 0), 1) * (length + tail)
            let (low, high) = (max(start, front - tail), min(end, front))
            return high - low > 0.5 ? low...high : nil
        }
    }
#endif
