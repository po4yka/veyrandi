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
        ledger: LedgerBook, tracked: [SubscriptionActualLink] = [], dismissed: Set<SubscriptionPattern> = [],
        context: FinancialCalculationContext, current: CalculationReadBasis
    ) throws -> Result {
        try context.requireCurrent(current)
        guard ledger.spaceID == current.spaceID, ledger.generation == current.storeGeneration else {
            throw DomainValidationError.conflict
        }
        let context = try context.capturing(
            PlanningEngineCapture.ledger(ledger) + tracked.map { PlanningEngineCapture.record($0.id, $0.metadata) })
        let owned = Set(tracked.filter { $0.metadata.state.hasFinancialEffect }.map(\.actual.id))
        var grouped: [SubscriptionMerchant: [SubscriptionAcceptedCharge]] = [:]
        for event in ledger.events
        where event.metadata.state.hasFinancialEffect && event.dates.financialDate <= context.cutoff {
            for part in event.components where part.purpose == .expense {
                guard let merchant = part.counterparty, !owned.contains(part.id) else { continue }
                let movements = event.movements.filter { $0.component.id == part.id }
                guard movements.allSatisfy({ $0.amount.isNegative }) else { continue }
                let key = SubscriptionMerchant(merchant: merchant, currency: part.amount.currency)
                grouped[key, default: []].append(SubscriptionAcceptedCharge(part: part, day: event.dates.financialDate))
            }
        }
        var candidates: [SubscriptionDiscoveryCandidate] = []
        for (key, charges) in grouped {
            let sorted = charges.sorted { $0.day < $1.day }
            guard sorted.count >= 3, let first = sorted.first, let last = sorted.last,
                let cadence = cadence(sorted.map(\.day))
            else { continue }
            let pattern = SubscriptionPattern(merchant: key.merchant, currency: key.currency, cadence: cadence)
            guard !dismissed.contains(pattern) else { continue }
            let amounts = sorted.map { $0.part.amount.amount }.sorted()
            guard let minimum = amounts.first, let maximum = amounts.last else { continue }
            let index = amounts.count / 2
            let middle =
                try amounts.count.isMultiple(of: 2)
                ? amounts[index - 1].adding(amounts[index]).multiplied(by: ExactDecimal("0.5")) : amounts[index]
            candidates.append(
                try SubscriptionDiscoveryCandidate(
                    pattern: pattern, charges: Set(sorted.map { $0.part.id }),
                    first: first.day, last: last.day,
                    chargeRange: EstimateRange(
                        low: Money(minimum, currency: key.currency),
                        target: Money(middle, currency: key.currency), high: Money(maximum, currency: key.currency)),
                    uncertain: true))
        }
        candidates.sort {
            if $0.pattern.merchant.id.rawValue.uuidString != $1.pattern.merchant.id.rawValue.uuidString {
                return $0.pattern.merchant.id.rawValue.uuidString < $1.pattern.merchant.id.rawValue.uuidString
            }
            return $0.pattern.currency.code < $1.pattern.currency.code
        }
        return try FinancialCalculationResult(context: context, formula: "subscription-discovery-v1", value: candidates)
    }
    static func cadence(_ dates: [FinancialDate]) -> SubscriptionCadence? {
        let differences = zip(dates, dates.dropFirst()).map { $0.days(to: $1) }
        guard let first = dates.first, let second = dates.dropFirst().first,
            differences.allSatisfy({ $0 > 0 })
        else { return nil }
        let months = (second.year - first.year) * 12 + second.month - first.month
        let monthly =
            months > 0
            && zip(dates, dates.dropFirst()).allSatisfy {
                ($1.year - $0.year) * 12 + $1.month - $0.month == months
                    && $1.day == min(first.day, GregorianDay.monthLength(year: $1.year, month: $1.month))
            }
        if monthly {
            return months % 12 == 0 ? .years(months / 12) : .months(months)
        }
        guard let days = differences.first, differences.allSatisfy({ $0 == days }) else { return nil }
        return .days(days)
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
