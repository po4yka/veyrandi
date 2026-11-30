import CoreGraphics
import Foundation

enum LumenSpectrumState: Hashable, Sendable {
    case shares
    case hidden
    case incomplete
    case negative
    case empty

    var hasFan: Bool { self == .shares || self == .hidden }
}

enum LumenSpectrumShares {
    static func threads(_ weights: [Double]) -> [Int] {
        LumenHeroThreads.split(weights, into: LumenHeroThreads.count, least: 1)
    }

    static func hidden(groups: Int) -> [Int] {
        LumenHeroThreads.split(Array(repeating: 1, count: max(groups, 1)), into: LumenHeroThreads.count)
    }

    static func state(hidden: Bool, amounts: [Double?], percents: Bool) -> LumenSpectrumState {
        if amounts.isEmpty { return .empty }
        if hidden { return .hidden }
        if amounts.contains(where: { $0 == nil }) { return .incomplete }
        if amounts.contains(where: { ($0 ?? 0) < 0 }) { return .negative }
        return percents ? .shares : .incomplete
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
        guard let first = points.first, let last = points.last else { return .zero }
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

struct LumenSpectrumLayout: Equatable, Sendable {
    static let pitch = 2.3
    static let steps = 32
    static let head = 3.6
    static let depth = 12.0
    static let lean = 0.268
    static let margin = 8.0
    static let peel = 8.0
    static let shoulder = 0.3
    static let gap = 14.0
    static let limit = 520.0
    static let touch = 22.0
    static let cycle = 6.4
    static let travel = 0.8

    let counts: [Int]
    let width: Double
    let row: Double

    var bundle: Double { Double(LumenHeroThreads.count) * Self.pitch }
    var text: Double { min(max(0.36 * width, 118), 160) }
    var finish: Double { width - text - 8 }
    var entry: Double { min(max(0.1 * width, 28), 48) }
    var heights: [Double] { counts.map { $0 > 0 ? max(row, Double($0 - 1) * Self.pitch + Self.gap) : 0 } }
    var height: Double { max(heights.reduce(0, +), bundle + 2 * Self.margin + 2) }
    var middle: Double { height / 2 }
    var top: Double { middle - bundle / 2 - Self.margin }
    var bottom: Double { middle + bundle / 2 + Self.margin }
    var shown: [Int] { counts.indices.filter { counts[$0] > 0 } }
    var reach: Double { Self.lean * (bottom - top) + Self.depth }
    var steepest: Double { shown.map { abs(lean($0, at: 0.5)) }.max() ?? 0 }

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
        middle + (Double(thread) - Double(LumenHeroThreads.count - 1) / 2) * Self.pitch
    }

    func center(_ group: Int) -> Double {
        middle + (Double(first(group)) + Double(counts[group] - 1) / 2 - Double(LumenHeroThreads.count - 1) / 2)
            * Self.pitch
    }

    func band(_ group: Int) -> ClosedRange<Double> {
        let heights = heights
        let start = (height - heights.reduce(0, +)) / 2 + heights.prefix(group).reduce(0, +)
        return start...(start + heights[group])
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
        return entry + reach + 2 + Self.peel * Double(rank)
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

    func group(at point: CGPoint) -> Int? {
        let shown = shown
        if point.x >= finish - Self.head {
            return shown.first { band($0).contains(point.y) }
        }
        guard let near = shown.min(by: { away($0, from: point) < away($1, from: point) }),
            away(near, from: point) <= Self.touch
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
