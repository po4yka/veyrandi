#if DEBUG
    import Foundation

    struct LumenLabHemThread: Equatable, Sendable {
        let place: Double
        let value: Double
        let fold: Double
        let ray: Int?
    }

    struct LumenLabHemFrame: Equatable, Sendable {
        var start: Double
        var gap: Double
        var zero: Double
        var unit: Double

        func mixed(with other: LumenLabHemFrame, by part: Double) -> LumenLabHemFrame {
            let share = min(max(part, 0), 1)
            return LumenLabHemFrame(
                start: start + (other.start - start) * share, gap: gap + (other.gap - gap) * share,
                zero: zero + (other.zero - zero) * share, unit: unit + (other.unit - unit) * share)
        }
    }

    struct LumenLabHemLayout: Equatable, Sendable {
        static let pitch = 2.6
        static let tight = 2.0
        static let loose = 3.2
        static let inset = 12.0
        static let pad = 8.0
        static let least = 3.0
        static let base = 0.3
        static let sheetFrom = 3
        static let thinFrom = 40

        let snapshots: [LumenLabSnapshot?]
        let width: Double
        let height: Double
        var scale = 3.0
        var first = 0
        var held: LumenLabHemFrame?

        static func fall(_ part: Double) -> Double {
            let turn = cos(min(max(part, 0), 1) * Double.pi / 2)
            return turn * turn
        }

        private var from: Int { min(max(first, 0), max(snapshots.count - 1, 0)) }
        private var shown: Int { snapshots.count - from }

        private var lowest: Int {
            guard let held, held.gap > 0 else { return from }
            return min(max(Int((-held.start / held.gap).rounded(.down)) - 1, 0), from)
        }

        var complete: [(index: Int, snapshot: LumenLabSnapshot)] {
            snapshots.enumerated().compactMap { item in
                item.offset >= lowest ? item.element.map { (item.offset, $0) } : nil
            }
        }

        private var ranged: [LumenLabSnapshot] { snapshots.dropFirst(from).compactMap { $0 } }

        var nets: [Double] { complete.map(\.snapshot.net) }
        var thin: Bool { complete.count > Self.thinFrom }
        var above: Double { max(ranged.map(\.assets).max() ?? 0, ranged.map(\.net).max() ?? 0, 0) }
        var below: Double { max(ranged.map(\.liabilities).max() ?? 0, -(ranged.map(\.net).min() ?? 0), 0) }

        private func snap(_ value: Double) -> Double { (value * scale).rounded(.down) / max(scale, 1) }

        private var pixels: Double {
            shown > 1 ? (width - Self.inset * 2) / Double(shown - 1) * scale : Self.pitch * scale
        }

        private var fit: Int {
            guard shown > 1 else { return 1 }
            let fits = (1...max(Int(pixels / (Self.tight * scale)), 1)).filter { part in
                let size = (pixels / Double(part)).rounded(.down)
                return size >= Self.tight * scale && size <= Self.loose * scale
            }
            return fits.max { left, right in
                Double(left) * (pixels / Double(left)).rounded(.down) < Double(right)
                    * (pixels / Double(right)).rounded(.down)
            } ?? 1
        }

        var rest: LumenLabHemFrame {
            let gap = max((pixels / Double(fit)).rounded(.down), 1) / max(scale, 1) * Double(fit)
            let lead = snap((width - gap * Double(max(shown - 1, 0))) / 2) + 0.5 / max(scale, 1)
            let span = above + below
            let unit = span > 0 ? (height - Self.pad * 2) / span : 0
            return LumenLabHemFrame(
                start: lead - gap * Double(from), gap: gap, zero: Self.pad + above * unit, unit: unit)
        }

        var frame: LumenLabHemFrame { held ?? rest }
        var unit: Double { frame.unit }
        var zero: Double { frame.zero }
        var count: Int { held == nil ? fit : max(Int((frame.gap / Self.pitch).rounded()), 1) }
        var step: Double { frame.gap / Double(count) }

        func place(_ index: Int) -> Double { frame.start + frame.gap * Double(index) }

        func level(_ value: Double) -> Double { zero - value * unit }

        func up(_ snapshot: LumenLabSnapshot) -> ClosedRange<Double>? {
            let from = max(snapshot.net, 0)
            guard snapshot.assets > from else { return nil }
            return from...max(snapshot.assets, from + Self.least / max(unit, 1e-9))
        }

        func down(_ snapshot: LumenLabSnapshot) -> ClosedRange<Double>? {
            let from = min(snapshot.net, 0)
            guard snapshot.liabilities > -from else { return nil }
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
                guard let last = run.last else { continue }
                for (left, right) in zip(run, run.dropFirst()) {
                    result.append(ray(left))
                    result += between(left, right)
                }
                result.append(ray(last))
            }
            return result
        }

        private func net(_ index: Int) -> Double { snapshots[index]?.net ?? 0 }

        private func ray(_ index: Int) -> LumenLabHemThread {
            LumenLabHemThread(place: place(index), value: net(index), fold: 1, ray: index)
        }

        private func between(_ left: Int, _ right: Int) -> [LumenLabHemThread] {
            guard count > 1, complete.count >= Self.sheetFrom else { return [] }
            return (1..<count).map { order in
                let part = Double(order) / Double(count)
                return LumenLabHemThread(
                    place: place(left) + step * Double(order), value: net(left) + (net(right) - net(left)) * part,
                    fold: Self.base + (1 - Self.base) * Self.fall(1 - abs(1 - part * 2)), ray: nil)
            }
        }
    }

    enum LumenLabHemBand {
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
