public import SwiftUI

public enum LumenSpectrumState: Hashable, Sendable {
    case shares
    case hidden
    case incomplete
    case negative
    case empty

    var hasFan: Bool { self == .shares || self == .hidden }
}

public enum LumenSpectrumShares {
    package static let count = 24

    package static func split(_ fractions: [Double], into threads: Int, least: Int = 0) -> [Int] {
        let parts = fractions.map { max(0, $0) }
        let total = parts.reduce(0, +)
        guard total > 0, total.isFinite, threads > 0 else { return parts.map { _ in 0 } }
        let shares = parts.map { $0 / total * Double(threads) }
        var counts = shares.map { Int($0) }
        let left = shares.indices.map { shares[$0] - Double(counts[$0]) }
        let order = shares.indices.sorted { left[$0] != left[$1] ? left[$0] > left[$1] : $0 < $1 }
        for index in order.prefix(max(threads - counts.reduce(0, +), 0)) { counts[index] += 1 }
        for index in counts.indices where parts[index] > 0 {
            while counts[index] < least {
                guard let donor = counts.indices.max(by: { counts[$0] < counts[$1] }), counts[donor] > least
                else { return counts }
                counts[donor] -= 1
                counts[index] += 1
            }
        }
        return counts
    }

    public static func threads(_ weights: [Double]) -> [Int] {
        LumenSpectrumShares.split(weights, into: LumenSpectrumShares.count, least: 1)
    }

    public static func hidden(groups: Int) -> [Int] {
        LumenSpectrumShares.split(Array(repeating: 1, count: max(groups, 1)), into: LumenSpectrumShares.count)
    }

    public static func state(hidden: Bool, amounts: [Double?], percents: Bool) -> LumenSpectrumState {
        if amounts.isEmpty { return .empty }
        if hidden { return .hidden }
        if amounts.contains(where: { $0 == nil }) { return .incomplete }
        if amounts.contains(where: { ($0 ?? 0) < 0 }) { return .negative }
        return percents ? .shares : .incomplete
    }
}

package struct LumenSpectrumVector: VectorArithmetic, Sendable {
    var values: [Double]

    package static var zero: Self { .init(values: []) }

    package var magnitudeSquared: Double { values.reduce(0) { $0 + $1 * $1 } }

    package static func + (left: Self, right: Self) -> Self { combine(left, right, +) }

    package static func - (left: Self, right: Self) -> Self { combine(left, right, -) }

    package mutating func scale(by factor: Double) {
        for index in values.indices { values[index] *= factor }
    }

    private static func combine(_ left: Self, _ right: Self, _ change: (Double, Double) -> Double) -> Self {
        let count = max(left.values.count, right.values.count)
        return .init(
            values: (0..<count).map {
                change($0 < left.values.count ? left.values[$0] : 0, $0 < right.values.count ? right.values[$0] : 0)
            })
    }
}

struct LumenSpectrumTrack: Equatable, Sendable {
    let points: [CGPoint]
    let lengths: [Double]

    init(points: [CGPoint]) {
        self.points = points
        var lengths = [0.0]
        for index in points.indices.dropFirst() {
            lengths.append(
                lengths[index - 1]
                    + hypot(points[index].x - points[index - 1].x, points[index].y - points[index - 1].y))
        }
        self.lengths = lengths
    }

    var total: Double { lengths.last ?? 0 }

    func place(_ length: Double) -> CGPoint {
        guard let first = points.first, let last = points.last else { return CGPoint(x: 0, y: 0) }
        if length <= 0 { return CGPoint(x: first.x + length, y: first.y) }
        if length >= total { return CGPoint(x: last.x + length - total, y: last.y) }
        let index = lengths.firstIndex { $0 >= length } ?? lengths.count - 1
        let span = lengths[index] - lengths[index - 1]
        let part = span > 0 ? (length - lengths[index - 1]) / span : 0
        return CGPoint(
            x: points[index - 1].x + (points[index].x - points[index - 1].x) * part,
            y: points[index - 1].y + (points[index].y - points[index - 1].y) * part)
    }
}

public struct LumenSpectrumLayout: Equatable, Sendable {
    package static let pitch = 2.3
    static let steps = 32
    static let head = 3.6
    static let depth = 12.0
    static let lean = 0.268
    package static let margin = 8.0
    static let peel = 8.0
    static let shoulder = 0.3
    static let gap = 14.0
    public static let limit = 520.0
    static let touch = 22.0
    static let cycle = 6.4
    static let travel = 0.8

    package var opening = 1.0
    package var viewportHeight: Double?
    let counts: [Int]
    public let width: Double
    let row: Double

    public init(counts: [Int], width: Double, row: Double) {
        self.counts = counts
        self.width = width
        self.row = row
    }

    package var neutral: Self {
        Self(counts: LumenSpectrumShares.hidden(groups: counts.count), width: width, row: row)
    }

    var bundle: Double { Double(LumenSpectrumShares.count) * Self.pitch }
    public var text: Double { min(max(0.36 * width, 118), 160) }
    public var finish: Double { width - text - 8 }
    var entry: Double { min(max(0.1 * width, 28), 48) }
    public var heights: [Double] { counts.map { $0 > 0 ? max(row, Double($0 - 1) * Self.pitch + Self.gap) : 0 } }
    public var height: Double { max(heights.reduce(0, +), bundle + 2 * Self.margin + 2) }
    var middle: Double { height / 2 }
    var top: Double { middle - bundle / 2 - Self.margin }
    var bottom: Double { middle + bundle / 2 + Self.margin }
    package var shown: [Int] { counts.indices.filter { counts[$0] > 0 } }
    var reach: Double { Self.lean * (bottom - top) + Self.depth }
    public var steepest: Double { shown.map { abs(lean($0, at: 0.5)) }.max() ?? 0 }

    static func ramp(_ value: Double) -> Double {
        let part = min(max(value, 0), 1)
        return part * part * (3 - 2 * part)
    }

    static func slope(_ value: Double) -> Double {
        let part = min(max(value, 0), 1)
        return ramp(min(part, 1 - part) / shoulder) / (1 - shoulder)
    }

    static func ease(_ value: Double) -> Double {
        let part = min(max(value, 0), 1)
        guard part <= 0.5 else { return 1 - ease(1 - part) }
        guard part < shoulder else { return (part - shoulder / 2) / (1 - shoulder) }
        let turn = part / shoulder
        return shoulder * turn * turn * turn * (1 - turn / 2) / (1 - shoulder)
    }

    func first(_ group: Int) -> Int { counts.prefix(group).reduce(0, +) }

    func group(of thread: Int) -> Int {
        counts.indices.first { thread < first($0) + counts[$0] } ?? max(counts.count - 1, 0)
    }

    func level(_ thread: Int) -> Double {
        middle + (Double(thread) - Double(LumenSpectrumShares.count - 1) / 2) * Self.pitch
    }

    func center(_ group: Int) -> Double {
        middle + (Double(first(group)) + Double(counts[group] - 1) / 2 - Double(LumenSpectrumShares.count - 1) / 2)
            * Self.pitch
    }

    package func band(_ group: Int) -> ClosedRange<Double> {
        let heights = heights
        let start = (height - heights.reduce(0, +)) / 2 + heights.prefix(group).reduce(0, +)
        return start...(start + heights[group])
    }

    package func visibility(_ group: Int) -> Double {
        guard let viewportHeight, viewportHeight < height else { return 1 }
        let band = band(group)
        let inset = (height - viewportHeight) / 2
        let clearance = min(band.lowerBound, height - band.upperBound) - inset
        return Self.ramp(1 + clearance / Self.margin)
    }

    func target(_ group: Int) -> Double {
        let band = band(group)
        return (band.lowerBound + band.upperBound) / 2
    }

    func rise(_ group: Int) -> Double { target(group) - center(group) }

    func enter(_ level: Double) -> Double { entry + Self.lean * (level - top) }

    func face(_ level: Double) -> Double { enter(level) + Self.depth }

    func start(_ group: Int) -> Double {
        let rise = rise(group)
        let rank = shown.filter { (self.rise($0) < 0) == (rise < 0) && abs(self.rise($0)) > abs(rise) }.count
        let rest = entry + reach + 2 + Self.peel * Double(rank)
        let spare = finish - Self.head / 2 - rest - abs(rise) * Self.slope(0.5)
        let travel = min(2 * Self.peel, max(0, spare) / 2)
        return rest + (1 - opening) * travel
    }

    func lean(_ group: Int, at part: Double) -> Double {
        rise(group) * Self.slope(part) / (finish - Self.head / 2 - start(group))
    }

    func point(_ thread: Int, at part: Double) -> CGPoint {
        let group = group(of: thread)
        let start = start(group)
        let lean = lean(group, at: part)
        let norm = (1 + lean * lean).squareRoot()
        let offset = (Double(thread - first(group)) - Double(counts[group] - 1) / 2) * Self.pitch
        if part == 1 { return CGPoint(x: finish - Self.head / 2, y: target(group) + offset) }
        return CGPoint(
            x: start + (finish - Self.head / 2 - start) * part - offset * lean / norm,
            y: center(group) + rise(group) * Self.ease(part) + offset / norm)
    }

    func lead(_ thread: Int) -> [CGPoint] {
        let level = level(thread)
        return [CGPoint(x: 0, y: level), CGPoint(x: face(level), y: level)]
    }

    func fan(_ thread: Int) -> [CGPoint] {
        let level = level(thread)
        return [CGPoint(x: face(level), y: level)]
            + (0...Self.steps).map { point(thread, at: Double($0) / Double(Self.steps)) }
    }

    public func group(at point: CGPoint) -> Int? {
        let shown = shown
        if point.x >= finish - Self.head {
            return shown.first { band($0).contains(point.y) && visibility($0) == 1 }
        }
        guard let near = shown.min(by: { away($0, from: point) < away($1, from: point) }),
            visibility(near) == 1, away(near, from: point) <= Self.touch
        else { return nil }
        return near
    }

    private func away(_ group: Int, from point: CGPoint) -> Double {
        let start = start(group)
        let part = (point.x - start) / (finish - Self.head / 2 - start)
        let half = Double(counts[group]) * Self.pitch / 2
        return max(abs(center(group) + rise(group) * Self.ease(part) - point.y) - half, 0)
    }
}
