public import VeyrandiCore

public enum NativePatternKey: Hashable, Sendable {
    case category(String?)
    case payee(String?)
    case weekday(Int)
    case timeBand(Int)
    case noTime
    case afterIncome(Int)
    case noIncome
}

public struct NativePatternGroup: Hashable, Sendable {
    public let key: NativePatternKey
    public let answered: Int
    public let notWorthIt: Int
    public let records: [EntityID<LedgerEvent>]

    package init(key: NativePatternKey, answered: Int, notWorthIt: Int, records: [EntityID<LedgerEvent>]) {
        self.key = key
        self.answered = answered
        self.notWorthIt = notWorthIt
        self.records = records
    }

    public var percent: Int? {
        guard answered >= NativePurchasePatterns.minimumAnswers else { return nil }
        let (quotient, remainder) = (notWorthIt * 100).quotientAndRemainder(dividingBy: answered)
        return remainder * 2 >= answered ? quotient + 1 : quotient
    }
}

public struct NativeSmallPurchases: Hashable, Sendable {
    public let period: FinancialDateRange
    public let count: Int
    public let total: Money
    public let records: [EntityID<LedgerEvent>]
    public let parts: [NativeLifeTimePart]
}

public enum NativePurchasePatterns {
    public static let minimumAnswers = 5

    public static func groups(ledger: LedgerBook, book: NativePurchaseBook) -> [NativePatternGroup] {
        let active = Dictionary(
            ledger.events.filter { $0.metadata.state.isActive }.map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first })
        let incomes = ledger.events.filter { event in
            event.metadata.state.isActive && event.components.contains { $0.purpose == .income }
        }.map(\.dates.financialDate).sorted()
        var buckets: [NativePatternKey: (answered: Int, notWorth: Int, records: [EntityID<LedgerEvent>])] = [:]
        var order: [NativePatternKey] = []
        for review in book.reviews {
            guard let answer = review.answer, let event = active[review.event] else { continue }
            for key in keys(event, ledger: ledger, incomes: incomes) {
                if buckets[key] == nil { order.append(key) }
                var bucket = buckets[key] ?? (0, 0, [])
                bucket.answered += 1
                if answer == .notWorthIt { bucket.notWorth += 1 }
                bucket.records.append(event.id)
                buckets[key] = bucket
            }
        }
        return order.sorted { rank($0) < rank($1) }.compactMap { key in
            buckets[key].map { .init(key: key, answered: $0.answered, notWorthIt: $0.notWorth, records: $0.records) }
        }
    }

    static func keys(_ event: LedgerEvent, ledger: LedgerBook, incomes: [FinancialDate]) -> [NativePatternKey] {
        let expense = event.components.first { $0.purpose == .expense }
        let categoryID = event.content.classifications.first { $0.component.id == expense?.id }?.category?.id
        let category = categoryID.flatMap { id in ledger.catalog.categories.first { $0.id == id }?.name }
        let payee = expense?.counterparty.flatMap { ref in
            ledger.catalog.counterparties.first { $0.id == ref.id }?.name
        }
        let day = event.dates.financialDate
        let time: NativePatternKey =
            if let hour = event.dates.event?.time?.hour {
                .timeBand(hour >= 6 && hour < 12 ? 0 : hour >= 12 && hour < 18 ? 1 : hour >= 18 && hour < 22 ? 2 : 3)
            } else { .noTime }
        let income: NativePatternKey =
            if let last = incomes.last(where: { $0 <= day }) {
                .afterIncome(last.days(to: day) <= 2 ? 0 : last.days(to: day) <= 7 ? 1 : 2)
            } else { .noIncome }
        return [.category(category), .payee(payee), .weekday(NativePurchaseDays.weekdayIndex(day)), time, income]
    }

    private static func rank(_ key: NativePatternKey) -> Int {
        switch key {
        case .category: 0
        case .payee: 1
        case .weekday(let day): 10 + day
        case .timeBand(let band): 20 + band
        case .noTime: 24
        case .afterIncome(let band): 30 + band
        case .noIncome: 33
        }
    }

    public static func small(
        ledger: LedgerBook, threshold: Money, today: FinancialDate
    ) throws -> NativeSmallPurchases {
        let period = try NativeCommitments.period(.monthly, containing: today)
        var total = Money(.zero, currency: threshold.currency)
        var records: [EntityID<LedgerEvent>] = []
        var parts: [NativeLifeTimePart] = []
        for event in ledger.events where event.metadata.state.isActive && period.contains(event.dates.financialDate) {
            var spent = Money(.zero, currency: threshold.currency)
            for part in event.components where part.purpose == .expense && part.amount.currency == threshold.currency {
                spent = try spent.adding(part.amount)
            }
            guard spent.isPositive, spent.amount < threshold.amount else { continue }
            total = try total.adding(spent)
            records.append(event.id)
            parts.append(
                .init(
                    kind: .expense, amount: ExactRational(spent.amount), currency: spent.currency,
                    date: event.dates.financialDate))
        }
        return .init(period: period, count: records.count, total: total, records: records, parts: parts)
    }
}
