import SwiftUI

enum NativeHoldingPart: Hashable, Sendable, CaseIterable {
    case held, sold, income
}

struct NativeHoldingFlow: Equatable, Sendable {
    let paid: Double?
    let value: Double?
}

struct NativeHoldingStrand: Animatable, Hashable, Sendable {
    typealias Sides = AnimatablePair<Double, AnimatablePair<Double, Double>>
    typealias AnimatableData = AnimatablePair<AnimatablePair<Double, Double>, Sides>

    var kept = 0.0
    var gained = 0.0
    var lost = 0.0
    var costed = 1.0
    var priced = 1.0

    var rows: Double { kept + lost }

    var animatableData: AnimatableData {
        get { .init(.init(kept, gained), .init(lost, .init(costed, priced))) }
        set {
            (kept, gained, lost) = (newValue.first.first, newValue.first.second, newValue.second.first)
            (costed, priced) = (newValue.second.second.first, newValue.second.second.second)
        }
    }
}

struct NativeHoldingThreads: Animatable, Hashable, Sendable {
    typealias Strand = NativeHoldingStrand.AnimatableData
    typealias AnimatableData = AnimatablePair<Strand, AnimatablePair<Strand, Double>>

    static let count = 24.0
    static let hidden = NativeHoldingThreads(held: .init(kept: count / 2), sold: .init(), income: 0)

    var held: NativeHoldingStrand
    var sold: NativeHoldingStrand
    var income: Double

    var animatableData: AnimatableData {
        get { .init(held.animatableData, .init(sold.animatableData, income)) }
        set {
            held.animatableData = newValue.first
            sold.animatableData = newValue.second.first
            income = newValue.second.second
        }
    }

    var isEmpty: Bool { held.rows + held.gained + sold.rows + sold.gained + income == 0 }
}

extension NativeHoldingThreads {
    init(held: NativeHoldingFlow?, sold: NativeHoldingFlow?, income: Double) {
        let flows = [held, sold].compactMap(\.self)
        let paid = flows.reduce(0) { $0 + max($1.paid ?? $1.value ?? 0, 0) }
        let value = flows.reduce(0) { $0 + max($1.value ?? $1.paid ?? 0, 0) } + max(income, 0)
        let unit = max(paid, value) / Self.count
        self.init(
            held: Self.strand(held, unit: unit), sold: Self.strand(sold, unit: unit),
            income: Self.threads(income, unit: unit))
    }

    private static func strand(_ flow: NativeHoldingFlow?, unit: Double) -> NativeHoldingStrand {
        guard let flow else { return .init() }
        guard let known = flow.paid ?? flow.value, known > 0 || (flow.paid != nil && flow.value != nil) else {
            return .init(kept: unit > 0 ? count / 4 : count / 2, costed: 0, priced: 0)
        }
        let (paid, value) = (max(flow.paid ?? known, 0), max(flow.value ?? known, 0))
        return .init(
            kept: threads(min(paid, value), unit: unit), gained: threads(value - paid, unit: unit),
            lost: threads(paid - value, unit: unit), costed: flow.paid == nil ? 0 : 1,
            priced: flow.value == nil ? 0 : 1)
    }

    private static func threads(_ amount: Double, unit: Double) -> Double {
        amount > 0 && unit > 0 ? max((amount / unit).rounded(), 1) : 0
    }
}

struct NativeHoldingThread: Equatable, Sendable {
    enum Role: Equatable, Sendable { case paid, unknown, gained, lost, income }

    let role: Role
    let points: [CGPoint]
    let presence: Double
    var ends = false
}

private struct NativeHoldingBranch {
    let start: Double
    let spread: Double
    var span = 0.2
    var end = 1.0

    func place(_ index: Double, of count: Double) -> Double {
        start - spread * min((index + 1) / max(count, 6), 1)
    }
}

struct NativeHoldingThreadsLayout: Equatable, Sendable {
    static let pad = 6.0
    static let gap = 16.0
    static let drop = 14.0
    static let soldEnd = 0.74
    static let incomeEnd = 0.88
    private static let heldGain = NativeHoldingBranch(start: 0.42, spread: 0.3, span: 0.42)
    private static let soldGain = NativeHoldingBranch(start: 0.36, spread: 0.16, span: 0.28, end: soldEnd)

    let threads: NativeHoldingThreads
    let pitch: Double

    private var held: NativeHoldingStrand { threads.held }
    private var sold: NativeHoldingStrand { threads.sold }
    private var owned: Double { min(held.rows, 1) }
    private var traded: Double { min(sold.rows, 1) }
    private var lift: Double { held.gained + sold.gained * (1 - owned) }
    private var top: Double {
        Self.pad + threads.income * pitch + Self.gap * min(threads.income, 1) + lift * pitch
    }
    private var fall: Double { owned * (traded * Self.gap + sold.gained * pitch) }

    var height: Double {
        let below = max(min(sold.lost, 1), (1 - traded) * min(held.lost, 1)) * Self.drop
        return top + (held.rows + sold.rows) * pitch + fall + below + Self.pad
    }

    func lines(_ part: NativeHoldingPart, width: Double) -> [NativeHoldingThread] {
        guard width > 0, pitch > 0 else { return [] }
        let row = { (row: Double, _: Double) in level(row) }
        let soldRow = { (row: Double, place: Double) in
            level(row) + fall * LumenHeroThreads.ease((place / width - 0.14) / 0.36)
        }
        return switch part {
        case .held:
            gains(held.gained, Self.heldGain, width: width) { _ in level(0) }
                + kept(held, from: 0, end: width, level: row)
                + losses(held, .init(start: 0.62, spread: 0.26), from: 0, width: width, level: row)
        case .sold:
            gains(sold.gained, Self.soldGain, width: width) { soldRow(held.rows, $0) }
                + kept(sold, from: held.rows, end: width * Self.soldEnd, ends: true, level: soldRow)
                + losses(sold, .init(start: 0.48, spread: 0.12), from: held.rows, width: width, level: soldRow)
        case .income: income(.init(start: 0.5, spread: 0.1, end: Self.incomeEnd), width: width)
        }
    }

    private func level(_ row: Double) -> Double { top + (row + 0.5) * pitch }

    private static func indices(_ count: Double) -> [(index: Double, presence: Double)] {
        (0..<max(Int(count.rounded(.up)), 0)).map { (Double($0), min(count - Double($0), 1)) }
    }

    private func path(_ start: Double, _ end: Double, _ level: (Double) -> Double) -> [CGPoint] {
        guard end > start else { return [] }
        let steps = max(Int((end - start) / 4), 1)
        return (0...steps).map {
            let place = start + (end - start) * Double($0) / Double(steps)
            return CGPoint(x: place, y: level(place))
        }
    }

    private func kept(
        _ strand: NativeHoldingStrand, from first: Double, end: Double, ends: Bool = false,
        level: (Double, Double) -> Double
    ) -> [NativeHoldingThread] {
        let (known, open) = (end / 2 * (1 - strand.costed), end / 2 * (1 + strand.priced))
        let parts: [(NativeHoldingThread.Role, Double, Double)] = [
            (.unknown, 0, known), (.paid, known, open), (.unknown, open, end),
        ]
        return Self.indices(strand.kept).flatMap { index, presence in
            parts.compactMap { role, start, stop in
                let points = path(start, stop) { level(first + index, $0) }
                guard !points.isEmpty else { return nil }
                return .init(role: role, points: points, presence: presence, ends: ends && stop == end)
            }
        }
    }

    private func gains(
        _ count: Double, _ branch: NativeHoldingBranch, width: Double, edge: (Double) -> Double
    ) -> [NativeHoldingThread] {
        Self.indices(count).map { index, presence in
            let start = width * branch.place(index, of: count)
            let end = start + (width * branch.end - start) * presence
            let points = path(start, end) {
                edge($0) - (index + 1) * pitch * LumenHeroThreads.ease(($0 - start) / (width * branch.span))
            }
            return .init(role: .gained, points: points, presence: presence, ends: branch.end < 1 && presence == 1)
        }
    }

    private func losses(
        _ strand: NativeHoldingStrand, _ branch: NativeHoldingBranch, from first: Double, width: Double,
        level: (Double, Double) -> Double
    ) -> [NativeHoldingThread] {
        Self.indices(strand.lost).flatMap { index, presence in
            let stop = width * branch.place(index, of: strand.lost)
            let length = width * branch.span
            let row = first + strand.kept + index
            let falling = path(stop, stop + length) {
                level(row, $0) + Self.drop * ($0 - stop) * ($0 - stop) / (length * length)
            }
            return [
                NativeHoldingThread(role: .lost, points: falling, presence: presence),
                NativeHoldingThread(role: .paid, points: path(0, stop) { level(row, $0) }, presence: presence),
            ]
        }
    }

    private func income(_ branch: NativeHoldingBranch, width: Double) -> [NativeHoldingThread] {
        let gain = held.rows > 0 ? Self.heldGain : Self.soldGain
        let birth = width * gain.place(lift - 1, of: lift)
        return Self.indices(threads.income).map { index, presence in
            let start = width * branch.place(index, of: threads.income)
            let length = width * branch.end - start
            let target = Self.pad + (threads.income - index - 0.5) * pitch
            let points = path(start, start + length * presence) { place in
                let base = level(0) - lift * pitch * LumenHeroThreads.ease((place - birth) / (width * gain.span))
                return base + (target - base) * LumenHeroThreads.ease((place - start) / (length - width * 0.06))
            }
            return .init(role: .income, points: points, presence: presence, ends: presence == 1)
        }
    }
}
