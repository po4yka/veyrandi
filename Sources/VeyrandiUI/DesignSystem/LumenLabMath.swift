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

        static func mood(net: Double?) -> LumenHeroMood {
            guard let net else { return .neutral }
            return net < 0 ? .deficit : .surplus
        }
    }
#endif
