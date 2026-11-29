#if DEBUG
    import Foundation

    struct LumenLabDayEntry: Equatable, Sendable {
        var spent = 0.0
        var income = 0.0
        var kind = 0
    }

    struct LumenLabDaySlot: Equatable, Sendable {
        let days: Range<Int>
        let spent: Double
        let income: Double
        let kind: Int

        var records: Bool { spent > 0 || income > 0 }
    }

    struct LumenLabDays: Equatable, Sendable {
        static let slotLimit = 62
        static let spans = [1, 7, 28]
        static let floor = 0.12
        static let rowLimit = 6

        let count: Int
        let today: Int?
        let lead: Int
        let span: Int
        let slots: [LumenLabDaySlot]
        let spentScale: Double
        let incomeScale: Double
        let largest: Double
        let course: [Double]

        init(entries: [LumenLabDayEntry], today: Int? = nil, lead: Int = 0) {
            let count = entries.count
            let elapsed = min(today.map { $0 + 1 } ?? count, count)
            let span =
                Self.spans.first(where: { count <= $0 * Self.slotLimit })
                ?? (count + Self.slotLimit - 1) / Self.slotLimit
            let slots = stride(from: 0, to: count, by: span).map { start in
                Self.slot(entries, days: start..<min(start + span, count), elapsed: elapsed)
            }
            var total = 0.0
            self.count = count
            self.today = today.flatMap { $0 < count ? $0 : nil }
            self.lead = lead
            self.span = span
            self.slots = slots
            spentScale = Self.scale(slots.map(\.spent))
            incomeScale = Self.scale(slots.map(\.income))
            largest = slots.map(\.spent).max() ?? 0
            course = slots.prefix(elapsed == 0 ? 0 : (elapsed - 1) / span + 1).map { slot in
                total += slot.income - slot.spent
                return total
            }
        }

        private static func slot(_ entries: [LumenLabDayEntry], days: Range<Int>, elapsed: Int) -> LumenLabDaySlot {
            let known = entries[days.lowerBound..<max(min(days.upperBound, elapsed), days.lowerBound)]
            var kinds: [Int: Double] = [:]
            for entry in known { kinds[entry.kind, default: 0] += entry.spent }
            let kind = kinds.max { ($0.value, -$0.key) < ($1.value, -$1.key) }?.key ?? 0
            return LumenLabDaySlot(
                days: days, spent: known.reduce(0) { $0 + $1.spent }, income: known.reduce(0) { $0 + $1.income },
                kind: kind)
        }

        var reached: Int { course.count }
        var todaySlot: Int? { today.map { $0 / span } }
        var spent: Double { slots.reduce(0) { $0 + $1.spent } }
        var income: Double { slots.reduce(0) { $0 + $1.income } }
        var difference: Double { income - spent }
        var hasRecords: Bool { slots.contains(where: \.records) }

        var mood: LumenLabMood {
            guard hasRecords, difference != 0 else { return .neutral }
            return difference > 0 ? .surplus : .deficit
        }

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

        func knot(_ slot: Int) -> Double {
            guard slots[slot].spent > 0, largest > 0 else { return 0 }
            return max((slots[slot].spent / largest).squareRoot(), Self.floor)
        }

        var courseRange: ClosedRange<Double> {
            min(course.min() ?? 0, 0)...max(course.max() ?? 0, 0)
        }

        func level(_ amount: Double) -> Double {
            let range = courseRange
            guard range.upperBound > range.lowerBound else { return 1 }
            return (range.upperBound - amount) / (range.upperBound - range.lowerBound)
        }

        func slot(at part: Double) -> Int {
            min(max(Int(part * Double(slots.count)), 0), max(slots.count - 1, 0))
        }

        var rows: Int? {
            guard span == 1, !slots.isEmpty else { return nil }
            let rows = (lead + count + 6) / 7
            return rows <= Self.rowLimit ? rows : nil
        }

        func cell(_ day: Int) -> (row: Int, column: Int) {
            ((lead + day) / 7, (lead + day) % 7)
        }

        func slot(atColumn part: Double, row: Double) -> Int {
            guard let rows else { return slot(at: part) }
            let column = min(max(Int(part * 7), 0), 6)
            let line = min(max(Int(row * Double(rows)), 0), rows - 1)
            return min(max(line * 7 + column - lead, 0), count - 1)
        }

        func nearest(_ slot: Int) -> Int? {
            (0..<reached).filter { slots[$0].records }.min { (abs($0 - slot), $0) < (abs($1 - slot), $1) }
        }

        func step(from slot: Int?, forward: Bool) -> Int? {
            let known = (0..<reached).filter { slots[$0].records }
            guard let slot else { return forward ? nil : known.last }
            return forward ? known.first(where: { $0 > slot }) : known.last(where: { $0 < slot }) ?? known.first
        }
    }

    enum LumenLabDayPreset: String, CaseIterable, Sendable {
        case usual
        case largeDay
        case over
        case firstDays
        case long
        case empty

        static let month: [Double] = [
            22, 0, 35, 18, 0, 64, 12, 41, 9, 0, 27, 55, 0, 16, 38, 0, 71, 24, 13, 0, 46, 31, 8, 59, 0, 0, 0, 0, 0, 0,
        ]

        private static func entries(_ spent: [Double], income: [Int: Double]) -> [LumenLabDayEntry] {
            spent.indices.map { LumenLabDayEntry(spent: spent[$0], income: income[$0] ?? 0, kind: ($0 * 7 + 1) % 4) }
        }

        private static func year(_ day: Int) -> Double {
            let rest = day * 37 % 11
            let amount = 8 + day * 53 % 67
            return rest < 3 ? 0 : Double(amount)
        }

        var entries: [LumenLabDayEntry] {
            let pay: [Int: Double] = [0: 2400, 14: 1010]
            switch self {
            case .usual, .empty: return Self.entries(Self.month, income: pay)
            case .largeDay:
                var spent = Self.month
                spent[11] = 940
                return Self.entries(spent, income: pay)
            case .over: return Self.entries(Self.month.map { $0 * 3 }, income: [9: 900])
            case .firstDays:
                return Self.entries(Self.month.indices.map { $0 < 3 ? Self.month[$0] : 0 }, income: [0: 2400])
            case .long:
                let income = Dictionary(uniqueKeysWithValues: stride(from: 0, to: 365, by: 30).map { ($0, 2400.0) })
                return Self.entries((0..<365).map(Self.year), income: income)
            }
        }

        var days: LumenLabDays {
            switch self {
            case .empty: LumenLabDays(entries: entries.map { _ in LumenLabDayEntry() }, today: 23, lead: 1)
            case .firstDays: LumenLabDays(entries: entries, today: 2, lead: 1)
            case .long: LumenLabDays(entries: entries, lead: 3)
            default: LumenLabDays(entries: entries, today: 23, lead: 1)
            }
        }
    }
#endif
