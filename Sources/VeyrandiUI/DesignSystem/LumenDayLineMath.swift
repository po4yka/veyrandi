import Foundation

struct LumenDayEntry: Hashable, Sendable {
    var spent = 0.0
    var income = 0.0
    var kinds: [Int: Double] = [:]
    var records = 0
    var complete = true
}

struct LumenDaySlot: Hashable, Sendable {
    let days: Range<Int>
    let spent: Double
    let income: Double
    let kind: Int?
    let records: Int
    let complete: Bool
}

struct LumenDayLine: Hashable, Sendable {
    static let dayLimit = 62
    static let week = 7
    static let floor = 0.12

    let count: Int
    let today: Int
    let slots: [LumenDaySlot]
    let reached: Int
    let spentScale: Double
    let incomeScale: Double

    init(entries: [LumenDayEntry], today: Int, lead: Int = 0) {
        let count = entries.count
        let elapsed = min(max(today + 1, 0), count)
        let span = count <= Self.dayLimit ? 1 : Self.week
        var slots: [LumenDaySlot] = []
        var start = span == 1 ? 0 : -((lead % span + span) % span)
        while start < count {
            slots.append(Self.slot(entries, days: max(start, 0)..<min(start + span, count), elapsed: elapsed))
            start += span
        }
        self.count = count
        self.today = today
        self.slots = slots
        reached = slots.prefix { $0.days.lowerBound < elapsed }.count
        spentScale = Self.scale(slots.map(\.spent))
        incomeScale = Self.scale(slots.map(\.income))
    }

    private static func slot(_ entries: [LumenDayEntry], days: Range<Int>, elapsed: Int) -> LumenDaySlot {
        let known = entries[days.lowerBound..<max(min(days.upperBound, elapsed), days.lowerBound)]
        let records = known.reduce(0) { $0 + $1.records }
        guard known.allSatisfy(\.complete) else {
            return LumenDaySlot(days: days, spent: 0, income: 0, kind: nil, records: records, complete: false)
        }
        var kinds: [Int: Double] = [:]
        for entry in known { kinds.merge(entry.kinds, uniquingKeysWith: +) }
        let kind = kinds.filter { $0.value > 0 }.max { ($0.value, -$0.key) < ($1.value, -$1.key) }?.key
        return LumenDaySlot(
            days: days, spent: max(known.reduce(0) { $0 + $1.spent }, 0), income: known.reduce(0) { $0 + $1.income },
            kind: kind, records: records, complete: true)
    }

    var hasRecords: Bool { slots.contains { $0.records > 0 } }
    var marked: Int { slots.count { $0.records > 0 } }
    var past: Double { slots.isEmpty ? 0 : Double(reached) / Double(slots.count) }
    var todaySlot: Int? { slot(containing: today) }
    var weeks: Bool { count > Self.dayLimit }

    static func scale(_ amounts: [Double]) -> Double {
        let sorted = amounts.filter { $0 > 0 }.sorted(by: >)
        guard let largest = sorted.first else { return 0 }
        guard sorted.count > 1, largest > 2 * sorted[1] else { return largest }
        return sorted[1]
    }

    static func length(_ amount: Double, scale: Double) -> Double {
        guard amount > 0, scale > 0 else { return 0 }
        return min(max(amount / scale, floor), 1)
    }

    func hang(_ slot: Int) -> Double { Self.length(slots[slot].spent, scale: spentScale) }
    func rise(_ slot: Int) -> Double { Self.length(slots[slot].income, scale: incomeScale) }
    func breaks(_ slot: Int) -> Bool { slots[slot].spent > spentScale }

    func slot(at part: Double) -> Int {
        min(max(Int(part * Double(slots.count)), 0), max(slots.count - 1, 0))
    }

    func slot(containing day: Int) -> Int? {
        slots.firstIndex { $0.days.contains(day) }
    }

    func nearest(_ slot: Int) -> Int? {
        (0..<reached).filter { slots[$0].records > 0 }.min { (abs($0 - slot), $0) < (abs($1 - slot), $1) }
    }

    func step(from slot: Int?, forward: Bool) -> Int? {
        let known = (0..<reached).filter { slots[$0].records > 0 }
        guard let slot else { return forward ? known.first : known.last }
        return forward ? known.first { $0 > slot } ?? known.last : known.last { $0 < slot } ?? known.first
    }
}
