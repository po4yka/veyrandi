import Foundation

public enum SubscriptionCadence: Hashable, Sendable {
    case days(Int), months(Int), years(Int)
}
public struct SubscriptionPattern: Hashable, Sendable {
    public let merchant: ScopedReference<Counterparty>
    public let currency: Currency
    public let cadence: SubscriptionCadence
    public init(merchant: ScopedReference<Counterparty>, currency: Currency, cadence: SubscriptionCadence) {
        self.merchant = merchant
        self.currency = currency
        self.cadence = cadence
    }
}
public struct SubscriptionDiscoveryCandidate: Hashable, Sendable {
    public let pattern: SubscriptionPattern
    public let charges: Set<EntityID<EventComponent>>
    public let first: FinancialDate
    public let last: FinancialDate
    public let chargeRange: EstimateRange
    public let uncertain: Bool
}
public enum SubscriptionDiscovery {
    public typealias Result = FinancialCalculationResult<[SubscriptionDiscoveryCandidate]>
    public static func evaluate(
        ledger: LedgerBook, tracked: [SubscriptionActualLink], dismissed: Set<SubscriptionPattern> = [],
        context: FinancialCalculationContext, current: CalculationReadBasis
    ) throws -> Result {
        try context.requireCurrent(current)
        guard ledger.spaceID == current.spaceID, ledger.generation == current.storeGeneration else {
            throw DomainValidationError.conflict
        }
        let context = try context.capturing(
            FinancialLedgerCapture.records(ledger)
                + tracked.map { FinancialInputCapture.record($0.id, metadata: $0.metadata) })
        let owned = Set(tracked.filter { $0.metadata.state.hasFinancialEffect }.map(\.actual.id))
        let patterns = try groupedPatterns(ledger: ledger, owned: owned, cutoff: context.cutoff)
        var candidates: [SubscriptionDiscoveryCandidate] = []
        for (pattern, charges) in patterns where !dismissed.contains(pattern) {
            candidates.append(try candidate(pattern, charges))
        }
        candidates.sort {
            if $0.pattern.merchant.id.rawValue.uuidString != $1.pattern.merchant.id.rawValue.uuidString {
                return $0.pattern.merchant.id.rawValue.uuidString < $1.pattern.merchant.id.rawValue.uuidString
            }
            if $0.pattern.currency.code != $1.pattern.currency.code {
                return $0.pattern.currency.code < $1.pattern.currency.code
            }
            return $0.pattern.cadence.sortKey < $1.pattern.cadence.sortKey
        }
        return try FinancialCalculationResult(context: context, formula: "subscription-discovery-v1", value: candidates)
    }
    /// Groups the accepted charges by merchant and currency, splits them into amount clusters and keeps the clusters
    /// with a cadence. One pattern can come from several clusters of a merchant; its charges keep them all.
    static func groupedPatterns(
        ledger: LedgerBook, owned: Set<EntityID<EventComponent>>, cutoff: FinancialDate
    ) throws -> [SubscriptionPattern: [SubscriptionAcceptedCharge]] {
        var grouped: [SubscriptionMerchant: [SubscriptionAcceptedCharge]] = [:]
        let events = ledger.events.filter { $0.metadata.state.hasFinancialEffect && $0.dates.financialDate <= cutoff }
        for event in events {
            for part in event.components where part.purpose == .expense {
                guard let merchant = part.counterparty, !owned.contains(part.id) else { continue }
                let movements = event.movements.filter { $0.component.id == part.id }
                guard movements.allSatisfy({ $0.amount.isNegative }) else { continue }
                let key = SubscriptionMerchant(merchant: merchant, currency: part.amount.currency)
                grouped[key, default: []].append(SubscriptionAcceptedCharge(part: part, day: event.dates.financialDate))
            }
        }
        var patterns: [SubscriptionPattern: [SubscriptionAcceptedCharge]] = [:]
        for (key, charges) in grouped {
            for cluster in try amountClusters(charges) {
                let dates = Set(cluster.map(\.day)).sorted()
                guard dates.count >= 3, let found = dominantCadence(dates) else { continue }
                let kept = Set(found.dates)
                let pattern = SubscriptionPattern(
                    merchant: key.merchant, currency: key.currency, cadence: found.cadence)
                patterns[pattern, default: []].append(contentsOf: cluster.filter { kept.contains($0.day) })
            }
        }
        return patterns
    }
    /// The candidate of a pattern: the charge range holds the lowest, the median and the highest amount.
    static func candidate(
        _ pattern: SubscriptionPattern, _ charges: [SubscriptionAcceptedCharge]
    ) throws -> SubscriptionDiscoveryCandidate {
        let sorted = charges.sorted { $0.day < $1.day }
        let amounts = sorted.map { $0.part.amount.amount }.sorted()
        guard let first = sorted.first, let last = sorted.last, let minimum = amounts.first, let maximum = amounts.last
        else { throw DomainValidationError.invalidValue("subscription discovery charges") }
        let index = amounts.count / 2
        let middle =
            try amounts.count.isMultiple(of: 2)
            ? amounts[index - 1].adding(amounts[index]).multiplied(by: ExactDecimal("0.5")) : amounts[index]
        let currency = pattern.currency
        return try SubscriptionDiscoveryCandidate(
            pattern: pattern, charges: Set(sorted.map { $0.part.id }), first: first.day, last: last.day,
            chargeRange: EstimateRange(
                low: Money(minimum, currency: currency), target: Money(middle, currency: currency),
                high: Money(maximum, currency: currency)),
            uncertain: true)
    }
    /// Splits the charges of one merchant and currency into runs of similar amounts: a charge starts a new cluster
    /// when it is more than four times the smallest amount of the current cluster. A variable price stays together
    /// and a one-off purchase of a very different size does not.
    static func amountClusters(_ charges: [SubscriptionAcceptedCharge]) throws -> [[SubscriptionAcceptedCharge]] {
        let tolerance = try ExactDecimal("4")
        var clusters: [[SubscriptionAcceptedCharge]] = []
        var limit: ExactDecimal?
        for charge in charges.sorted(by: { ($0.part.amount.amount, $0.day) < ($1.part.amount.amount, $1.day) }) {
            if let limit, charge.part.amount.amount <= limit {
                clusters[clusters.count - 1].append(charge)
            } else {
                clusters.append([charge])
                limit = try charge.part.amount.amount.multiplied(by: tolerance)
            }
        }
        return clusters
    }
    /// Reads the cadence of strictly increasing dates. A monthly series sits on its largest observed day, or on
    /// the last day of a month that is shorter.
    static func cadence(_ dates: [FinancialDate]) -> SubscriptionCadence? {
        let differences = zip(dates, dates.dropFirst()).map { $0.days(to: $1) }
        guard let first = dates.first, let second = dates.dropFirst().first, let nominal = dates.map(\.day).max(),
            differences.allSatisfy({ $0 > 0 })
        else { return nil }
        let months = (second.year - first.year) * 12 + second.month - first.month
        let monthly =
            months > 0
            && zip(dates, dates.dropFirst()).allSatisfy {
                ($1.year - $0.year) * 12 + $1.month - $0.month == months
            }
            && dates.allSatisfy {
                $0.day == min(nominal, GregorianDay.monthLength(year: $0.year, month: $0.month))
            }
        if monthly {
            return months % 12 == 0 ? .years(months / 12) : .months(months)
        }
        guard let days = differences.first, differences.allSatisfy({ $0 == days }) else { return nil }
        return .days(days)
    }
}
extension SubscriptionCadence {
    /// A total order for candidates of one merchant and currency: days, then months, then years.
    fileprivate var sortKey: (kind: Int, count: Int) {
        switch self {
        case .days(let count): (0, count)
        case .months(let count): (1, count)
        case .years(let count): (2, count)
        }
    }
}
struct SubscriptionMerchant: Hashable {
    let merchant: ScopedReference<Counterparty>
    let currency: Currency
}
struct SubscriptionAcceptedCharge {
    let part: EventComponent
    let day: FinancialDate
}
