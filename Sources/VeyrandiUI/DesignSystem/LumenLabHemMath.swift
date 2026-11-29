#if DEBUG
    import Foundation

    enum LumenLabHemVariant: String, CaseIterable, Sendable {
        case prototype
        case sheet
        case beams
        case stack

        var title: String {
            switch self {
            case .prototype: "First"
            case .sheet: "Sheet"
            case .beams: "Beams"
            case .stack: "Stack"
            }
        }

        var spread: Bool { self != .beams }
        var owedBelow: Bool { self != .stack }
    }

    struct LumenLabHemThread: Equatable, Sendable {
        let place: Double
        let value: Double
        let fold: Double
        let ray: Int?
    }

    struct LumenLabHemLayout: Equatable, Sendable {
        static let pitch = 2.6
        static let tight = 2.0
        static let loose = 3.2
        static let inset = 12.0
        static let pad = 8.0
        static let least = 3.0
        static let base = 0.3
        static let sheetReach = 0
        static let sheetFrom = 3
        static let thinFrom = 40
        static let beamReach = 2

        let snapshots: [LumenLabSnapshot?]
        let spread: Bool
        let owedBelow: Bool
        let width: Double
        let height: Double
        var scale = 3.0

        static func fall(_ part: Double) -> Double {
            let turn = cos(min(max(part, 0), 1) * Double.pi / 2)
            return turn * turn
        }

        var complete: [(index: Int, snapshot: LumenLabSnapshot)] {
            snapshots.enumerated().compactMap { item in item.element.map { (item.offset, $0) } }
        }

        var nets: [Double] { complete.map(\.snapshot.net) }
        var thin: Bool { complete.count > Self.thinFrom }
        var above: Double { max(complete.map(\.snapshot.assets).max() ?? 0, nets.max() ?? 0, 0) }

        var below: Double {
            let debt = owedBelow ? complete.map(\.snapshot.liabilities).max() ?? 0 : 0
            return max(debt, -(nets.min() ?? 0), 0)
        }

        var unit: Double {
            let span = above + below
            return span > 0 ? (height - Self.pad * 2) / span : 0
        }

        var zero: Double { Self.pad + above * unit }
        var reach: Int { spread ? Self.sheetReach : Self.beamReach }

        private func snap(_ value: Double) -> Double { (value * scale).rounded(.down) / max(scale, 1) }

        private var gap: Double {
            snapshots.count > 1 ? (width - Self.inset * 2) / Double(snapshots.count - 1) * scale : Self.pitch * scale
        }

        var count: Int {
            guard snapshots.count > 1 else { return 1 }
            let fits = (1...max(Int(gap / (Self.tight * scale)), 1)).filter { part in
                let pixels = (gap / Double(part)).rounded(.down)
                return pixels >= Self.tight * scale && pixels <= Self.loose * scale
            }
            return fits.max { left, right in
                Double(left) * (gap / Double(left)).rounded(.down) < Double(right)
                    * (gap / Double(right)).rounded(.down)
            } ?? 1
        }

        var step: Double { max((gap / Double(count)).rounded(.down), 1) / max(scale, 1) }

        func place(_ index: Int) -> Double {
            let span = step * Double(count)
            return snap((width - span * Double(snapshots.count - 1)) / 2) + 0.5 / max(scale, 1) + span * Double(index)
        }

        func level(_ value: Double) -> Double { zero - value * unit }

        func up(_ snapshot: LumenLabSnapshot) -> ClosedRange<Double>? {
            let from = max(snapshot.net, 0)
            guard snapshot.assets > from else { return nil }
            return from...max(snapshot.assets, from + Self.least / max(unit, 1e-9))
        }

        func down(_ snapshot: LumenLabSnapshot) -> ClosedRange<Double>? {
            let from = min(snapshot.net, 0)
            guard owedBelow, snapshot.liabilities > -from else { return nil }
            return -max(snapshot.liabilities, -from + Self.least / max(unit, 1e-9))...from
        }

        var runs: [[Int]] {
            var result: [[Int]] = []
            for (index, _) in complete {
                if let last = result.last?.last, last + 1 == index {
                    result[result.count - 1].append(index)
                } else {
                    result.append([index])
                }
            }
            return result
        }

        var threads: [LumenLabHemThread] {
            var result: [LumenLabHemThread] = []
            for run in runs {
                guard let first = run.first, let last = run.last else { continue }
                result += edge(first, side: -1)
                for (left, right) in zip(run, run.dropFirst()) {
                    result.append(ray(left))
                    result += between(left, right)
                }
                result.append(ray(last))
                result += edge(last, side: 1)
            }
            return result
        }

        private func net(_ index: Int) -> Double { snapshots[index]?.net ?? 0 }

        private func ray(_ index: Int) -> LumenLabHemThread {
            LumenLabHemThread(place: place(index), value: net(index), fold: 1, ray: index)
        }

        private func edge(_ index: Int, side: Double) -> [LumenLabHemThread] {
            guard reach > 0 else { return [] }
            let orders = side < 0 ? Array((1...reach).reversed()) : Array(1...reach)
            return orders.map { order in
                LumenLabHemThread(
                    place: place(index) + side * Double(order) * step, value: net(index),
                    fold: Self.fall(Double(order) / Double(reach + 1)), ray: nil)
            }
        }

        private func between(_ left: Int, _ right: Int) -> [LumenLabHemThread] {
            guard count > 1, !spread || complete.count >= Self.sheetFrom else { return [] }
            return (1..<count).compactMap { order in
                let part = Double(order) / Double(count)
                let near = Double(min(order, count - order))
                let fold =
                    spread
                    ? Self.base + (1 - Self.base) * Self.fall(1 - abs(1 - part * 2))
                    : Self.fall(near / Double(reach + 1))
                guard fold > 0.02 else { return nil }
                return LumenLabHemThread(
                    place: place(left) + step * Double(order), value: net(left) + (net(right) - net(left)) * part,
                    fold: fold, ray: nil)
            }
        }
    }

    enum LumenLabHemBand {
        static let limit = 0.3
        static let range = 0.15...0.5

        static func strength(_ base: Double, gain: Double, limit: Double, dark: Bool) -> Double {
            let part = min(max(limit, range.lowerBound), range.upperBound) * min(max(gain, 0), 1)
            return min(max(dark ? base * (1 + part) : base * (1 - part * base), 0), 1)
        }
    }

    enum LumenLabHemLight {
        static let cycle = 5.0
        static let travel = 0.8
        static let window = 0.28

        static func turn(time: Double, speed: Double) -> Double? {
            guard speed > 0 else { return nil }
            return (time * speed / cycle).truncatingRemainder(dividingBy: 1)
        }

        static func front(turn: Double) -> Double {
            min(max(turn / travel, 0), 1) * (1 + window)
        }
    }
#endif
