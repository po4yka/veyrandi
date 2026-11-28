public import VeyrandiCore

public enum NativeLifeTimeUnit: Hashable, Sendable {
    case minutes
    case hours
    case days
}

public struct NativeLifeTimeValue: Hashable, Sendable {
    public let hours: ExactRational
    public let unit: NativeLifeTimeUnit
    public let number: ExactDecimal

    public init(hours: ExactRational) throws {
        let sixty = ExactDecimal(integer: 60)
        let whole = try DecimalQuantization(scale: 0)
        let minutes = try hours.multiplied(by: ExactRational(sixty)).quantized(using: whole).value
        let rounded = try hours.quantized(using: DecimalQuantization(scale: 1)).value
        let limit = ExactDecimal(integer: 48)
        self.hours = hours
        if !hours.isZero, minutes < sixty, try minutes > sixty.negated() {
            unit = .minutes
            number = minutes
        } else if rounded < limit, try rounded > limit.negated() {
            unit = .hours
            number = rounded
        } else {
            unit = .days
            number = try LifeTimeEngine.days(hours).quantized(using: DecimalQuantization(scale: 1)).value
        }
    }

    public var isMoreThanOneDay: Bool {
        (try? hours.subtracting(ExactRational(ExactDecimal(integer: 24))).isPositive) ?? false
    }
}

public struct NativeLifeTime: Hashable, Sendable {
    public let basis: LifeTimeBasis
    public let rates: [ExchangeRateBasis]

    public init?(settings: NativePurchaseSettings, jobs: [NativeJob], rates: [ExchangeRateBasis]?) {
        if let id = settings.payJob, let job = jobs.first(where: { $0.id == id && !$0.archived }) {
            basis = .job(
                job.terms.map {
                    LifeTimePayTerms(starts: $0.starts, definition: $0.definition, referenceHours: $0.referenceHours)
                })
        } else if let rate = settings.payPerHour {
            basis = .rate(rate)
        } else {
            return nil
        }
        self.rates = rates ?? []
    }

    public func equivalent(
        of amount: Money, on date: FinancialDate
    ) throws -> Result<LifeTimeEquivalent, LifeTimeGap> {
        try LifeTimeEngine.equivalent(of: amount, basis: basis, on: date, rates: rates)
    }

    public func rate(on date: FinancialDate) -> MoneyTimeRate? {
        guard case .success(let rate)? = try? LifeTimeEngine.rate(basis, on: date) else { return nil }
        return rate
    }

    public func value(of amount: Money, on date: FinancialDate) -> NativeLifeTimeValue? {
        guard case .success(let equivalent)? = try? equivalent(of: amount, on: date) else { return nil }
        return try? NativeLifeTimeValue(hours: equivalent.hours)
    }

    public func hours(_ value: ExactRational, in currency: Currency, on date: FinancialDate) -> ExactRational? {
        guard let unit = try? Money(.one, currency: currency),
            case .success(let equivalent)? = try? equivalent(of: unit, on: date)
        else { return nil }
        return try? equivalent.hours.multiplied(by: value)
    }

    public func total(_ amounts: [(amount: Money, date: FinancialDate)]) -> NativeLifeTimeValue? {
        guard let parts = try? amounts.map({ try equivalent(of: $0.amount, on: $0.date) }),
            let hours = try? LifeTimeEngine.total(parts)
        else { return nil }
        return try? NativeLifeTimeValue(hours: hours)
    }

    public func flow(_ parts: [NativeLifeTimePart]) -> NativeLifeTimeFlow {
        var income: ExactRational? = .zero
        var expense: ExactRational? = .zero
        var categories: [EntityID<VeyrandiCore.Category>?: ExactRational] = [:]
        for part in parts {
            let time = hours(part.amount, in: part.currency, on: part.date)
            switch part.kind {
            case .income:
                income = Self.sum(income, time)
            case .expense, .refund:
                let signed = part.kind == .refund ? time.flatMap { try? ExactRational.zero.subtracting($0) } : time
                expense = Self.sum(expense, signed)
                if let signed { categories[part.category] = Self.sum(categories[part.category] ?? .zero, signed) }
            }
        }
        return .init(income: income, expense: expense, categories: expense == nil ? [:] : categories)
    }

    private static func sum(_ total: ExactRational?, _ part: ExactRational?) -> ExactRational? {
        guard let total, let part else { return nil }
        return try? total.adding(part)
    }
}

public struct NativeLifeTimePart: Hashable, Sendable {
    public enum Kind: Hashable, Sendable {
        case income
        case expense
        case refund
    }

    public let kind: Kind
    public let amount: ExactRational
    public let currency: Currency
    public let date: FinancialDate
    public let category: EntityID<VeyrandiCore.Category>?

    public init(
        kind: Kind, amount: ExactRational, currency: Currency, date: FinancialDate,
        category: EntityID<VeyrandiCore.Category>? = nil
    ) {
        self.kind = kind
        self.amount = amount
        self.currency = currency
        self.date = date
        self.category = category
    }
}

public struct NativeLifeTimeFlow: Hashable, Sendable {
    public let income: ExactRational?
    public let expense: ExactRational?
    public let categories: [EntityID<VeyrandiCore.Category>?: ExactRational]

    public var difference: ExactRational? {
        guard let income, let expense else { return nil }
        return try? income.subtracting(expense)
    }

    public var largest: [EntityID<VeyrandiCore.Category>?] {
        let positive = categories.filter { $0.value.isPositive }
        guard let top = positive.values.max(by: { (try? $0.subtracting($1).isNegative) ?? false }) else { return [] }
        return positive.filter { $0.value == top }.map(\.key)
    }
}
