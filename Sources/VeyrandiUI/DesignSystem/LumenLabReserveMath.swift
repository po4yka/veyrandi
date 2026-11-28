#if DEBUG
    import Foundation

    enum LumenLabReserveVariant: String, CaseIterable, Sendable {
        case prototype
        case glow
        case strata
        case wedge

        var strata: Bool { self == .strata || self == .wedge }
        var wedge: Bool { self == .wedge }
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
        static func cover(at place: Double, tilt: Double, width: Double = LumenLabBand.width) -> Double {
            LumenLabBand.limit * min(max(LumenLabBand.gain(at: place, tilt: tilt, width: width), 0), 1)
        }

        static func strength(_ base: Double, cover: Double) -> Double {
            base * (1 - cover)
        }
    }
#endif
