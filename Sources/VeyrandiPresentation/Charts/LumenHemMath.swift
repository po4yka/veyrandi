import Foundation
public import VeyrandiApplication
import VeyrandiCore

public struct LumenHemSnapshot: Equatable, Sendable {
    package let net: Double
    let assets: Double?
    let liabilities: Double?

    public init?(_ row: NativeNetWorthHistory.Row) {
        guard let net = row.plotted else { return nil }
        if let assets = row.assets, let liabilities = row.liabilities {
            self.init(assets: assets.amount.doubleApproximation, liabilities: liabilities.amount.doubleApproximation)
        } else {
            self.init(net: net)
        }
    }

    public init(assets: Double, liabilities: Double) {
        net = assets - liabilities
        self.assets = assets
        self.liabilities = liabilities
    }

    public init(net: Double) {
        self.net = net
        assets = nil
        liabilities = nil
    }
}

struct LumenHemThread: Equatable, Sendable {
    let place: Double
    let value: Double
    let fold: Double
    let ray: Int?
}

struct LumenHemFrame: Equatable, Sendable {
    var start: Double
    var gap: Double
    var zero: Double
    var unit: Double

    func mixed(with other: LumenHemFrame, by part: Double) -> LumenHemFrame {
        let share = min(max(part, 0), 1)
        return LumenHemFrame(
            start: start + (other.start - start) * share, gap: gap + (other.gap - gap) * share,
            zero: zero + (other.zero - zero) * share, unit: unit + (other.unit - unit) * share)
    }
}

package struct LumenHemLayout: Equatable, Sendable {
    static let pitch = 2.6
    static let tight = 2.0
    static let loose = 3.2
    static let inset = 12.0
    static let pad = 8.0
    static let least = 3.0
    static let base = 0.3
    static let sheetFrom = 3
    static let thinFrom = 40

    package var snapshots: [LumenHemSnapshot?]
    let width: Double
    let height: Double
    var scale = 3.0
    var first = 0
    var held: LumenHemFrame?

    static func fall(_ part: Double) -> Double {
        let turn = Foundation.cos(min(max(part, 0), 1) * Double.pi / 2)
        return turn * turn
    }

    private var from: Int { min(max(first, 0), max(snapshots.count - 1, 0)) }
    private var shown: Int { snapshots.count - from }

    private var lowest: Int {
        guard let held, held.gap > 0 else { return from }
        return min(max(Int((-held.start / held.gap).rounded(.down)) - 1, 0), from)
    }

    package var complete: [(index: Int, snapshot: LumenHemSnapshot)] {
        snapshots.enumerated().compactMap { item in
            item.offset >= lowest ? item.element.map { (item.offset, $0) } : nil
        }
    }

    private var ranged: [LumenHemSnapshot] { snapshots.dropFirst(from).compactMap { $0 } }

    var nets: [Double] { complete.map(\.snapshot.net) }
    var thin: Bool { ranged.count > Self.thinFrom }
    var above: Double { max(ranged.compactMap(\.assets).max() ?? 0, ranged.map(\.net).max() ?? 0, 0) }
    var below: Double { max(ranged.compactMap(\.liabilities).max() ?? 0, -(ranged.map(\.net).min() ?? 0), 0) }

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

    var rest: LumenHemFrame {
        let gap = max((pixels / Double(fit)).rounded(.down), 1) / max(scale, 1) * Double(fit)
        let lead = snap((width - gap * Double(max(shown - 1, 0))) / 2) + 0.5 / max(scale, 1)
        let span = above + below
        let unit = span > 0 ? (height - Self.pad * 2) / span : 0
        return LumenHemFrame(
            start: lead - gap * Double(from), gap: gap, zero: span > 0 ? Self.pad + above * unit : height - Self.pad,
            unit: unit)
    }

    var frame: LumenHemFrame { held ?? rest }
    var unit: Double { frame.unit }
    var zero: Double { frame.zero }
    var count: Int { held == nil ? fit : max(Int((frame.gap / Self.pitch).rounded()), 1) }
    var step: Double { frame.gap / Double(count) }

    package func place(_ index: Int) -> Double { frame.start + frame.gap * Double(index) }

    package func level(_ value: Double) -> Double { zero - value * unit }

    package func nearest(to place: Double) -> Int? {
        complete.filter { $0.index >= from }
            .min { abs(self.place($0.index) - place) < abs(self.place($1.index) - place) }?.index
    }

    func up(_ snapshot: LumenHemSnapshot) -> ClosedRange<Double>? {
        let from = max(snapshot.net, 0)
        guard let assets = snapshot.assets, assets > from else { return nil }
        return from...max(assets, from + Self.least / max(unit, 1e-9))
    }

    func down(_ snapshot: LumenHemSnapshot) -> ClosedRange<Double>? {
        let from = min(snapshot.net, 0)
        guard let liabilities = snapshot.liabilities, liabilities > -from else { return nil }
        return -max(liabilities, -from + Self.least / max(unit, 1e-9))...from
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

    var threads: [LumenHemThread] {
        var result: [LumenHemThread] = []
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

    private func ray(_ index: Int) -> LumenHemThread {
        LumenHemThread(place: place(index), value: net(index), fold: 1, ray: index)
    }

    private func between(_ left: Int, _ right: Int) -> [LumenHemThread] {
        guard count > 1, ranged.count >= Self.sheetFrom else { return [] }
        return (1..<count).map { order in
            let part = Double(order) / Double(count)
            return LumenHemThread(
                place: place(left) + step * Double(order), value: net(left) + (net(right) - net(left)) * part,
                fold: Self.base + (1 - Self.base) * Self.fall(1 - abs(1 - part * 2)), ray: nil)
        }
    }
}

package enum LumenHemLight {
    static let cycle = 5.0
    static let travel = 0.8
    package static let window = 0.28
    static let fullRate = 0.05

    package static func turn(time: Double) -> Double {
        (max(time, 0) / cycle).truncatingRemainder(dividingBy: 1)
    }

    package static func front(turn: Double) -> Double {
        min(max(turn / travel, 0), 1) * (1 + window)
    }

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

    package static func mood(net: Double?) -> LumenMood {
        guard let net else { return .neutral }
        return net < 0 ? .deficit : .surplus
    }
}
