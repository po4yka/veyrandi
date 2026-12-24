import VeyrandiApplication
import VeyrandiCore
import VeyrandiPresentation

struct NativeEmptyMonthState: Hashable, Sendable {
    struct Neighbor: Hashable, Sendable {
        let month: NativeStoryMonth
        let records: Int
        let earlier: Bool
    }

    let month: NativeStoryMonth
    let entry: FinancialDate
    let future: Bool
    let line: LumenDayLine
    let records: Int
    let nearest: Neighbor?

    init(period: FinancialDateRange, today: FinancialDate, events: [LedgerEvent]) {
        month = NativeStoryMonth(containing: period.start)
        entry = min(max(today, period.start), period.end)
        future = period.start > today
        line = LumenDayLine(
            entries: Array(repeating: LumenDayEntry(), count: period.start.days(to: period.end) + 1),
            today: period.start.days(to: today))
        var counts: [NativeStoryMonth: Int] = [:]
        for event in events where event.metadata.state.isActive {
            counts[NativeStoryMonth(containing: event.dates.financialDate), default: 0] += 1
        }
        records = counts.removeValue(forKey: month) ?? 0
        nearest = Self.nearest(to: month, in: counts)
    }

    var entryPlace: Double {
        guard line.todaySlot == nil else { return line.past }
        let half = 0.5 / Double(max(line.count, 1))
        return future ? half : 1 - half
    }

    private static func nearest(to month: NativeStoryMonth, in counts: [NativeStoryMonth: Int]) -> Neighbor? {
        func distance(_ other: NativeStoryMonth) -> Int {
            (other.year - month.year) * 12 + other.month - month.month
        }
        return counts.min { left, right in
            let (one, other) = (distance(left.key), distance(right.key))
            return (abs(one), one) < (abs(other), other)
        }
        .map { Neighbor(month: $0.key, records: $0.value, earlier: distance($0.key) < 0) }
    }
}

extension NativeTransactionResults {
    var only: LedgerEvent? { count == 1 ? days.first?.records.first : nil }
}

struct NativeFirstMark: Hashable, Sendable {
    let record: EntityID<LedgerEvent>
    let query: NativeTransactionQuery
    let ofBook: Bool

    init?(
        query: NativeTransactionQuery, before: NativeTransactionResults?, after: NativeTransactionResults?,
        today: FinancialDate, events: [LedgerEvent]
    ) {
        guard before?.days.isEmpty == true, query.day == nil, let only = after?.only,
            only.metadata.revision == .initial, only.dates.financialDate <= today
        else { return nil }
        record = only.id
        self.query = query
        ofBook = events.count == 1
    }
}
