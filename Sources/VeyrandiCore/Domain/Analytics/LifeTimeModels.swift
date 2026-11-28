public struct LifeTimePayTerms: Hashable, Sendable {
    public let starts: FinancialDate
    public let definition: PayDefinition
    public let referenceHours: ExactDecimal?

    public init(starts: FinancialDate, definition: PayDefinition, referenceHours: ExactDecimal? = nil) {
        self.starts = starts
        self.definition = definition
        self.referenceHours = referenceHours
    }
}

public enum LifeTimeBasis: Hashable, Sendable {
    case rate(Money)
    case job([LifeTimePayTerms])
}

public enum LifeTimeGap: Error, Hashable, Sendable {
    case noBasis
    case noTerms
    case noReferenceHours
    case noNetPay
    case missingQuote(CurrencyPair, date: FinancialDate)
}

public struct MoneyTimeRate: Hashable, Sendable {
    public let perHour: ExactRational
    public let currency: Currency
    public let quote: ExchangeRateBasis?

    public init(perHour: ExactRational, currency: Currency, quote: ExchangeRateBasis? = nil) throws {
        guard perHour.isPositive else { throw DomainValidationError.invalidValue("positive hourly rate required") }
        self.perHour = perHour
        self.currency = currency
        self.quote = quote
    }

    public func hours(for amount: Money) throws -> ExactRational {
        guard amount.currency == currency else { throw DomainValidationError.currencyMismatch }
        return try ExactRational(amount.amount).divided(by: perHour)
    }

    public func amount(forHours hours: ExactRational) throws -> ExactQuantity {
        ExactQuantity(value: try hours.multiplied(by: perHour), unit: .money(currency))
    }

    public func minutesForOneUnit() throws -> ExactRational {
        try ExactRational(ExactDecimal("60")).divided(by: perHour)
    }
}

public struct LifeTimeEquivalent: Hashable, Sendable {
    public let amount: Money
    public let hours: ExactRational
    public let rate: MoneyTimeRate
}

public enum LifeTimeEngine: Sendable {
    public static func days(_ hours: ExactRational) throws -> ExactRational {
        try hours.divided(by: ExactRational(ExactDecimal("24")))
    }

    public static func netPerHour(
        definition: PayDefinition, referenceHours: ExactDecimal?
    ) throws -> Result<MoneyTimeRate, LifeTimeGap> {
        let pay: Money
        let hoursPerUnit: ExactRational
        switch definition.basis {
        case .hourly(let money):
            pay = money
            hoursPerUnit = .one
        case .fixed(let money), .piece(let money, _):
            guard let referenceHours, referenceHours.isPositive else { return .failure(.noReferenceHours) }
            pay = money
            hoursPerUnit = ExactRational(referenceHours)
        }
        let share = try ExactRational.one.subtracting(ExactRational(definition.adjustments.userDeductionRate))
        let net = try ExactRational(pay.amount).multiplied(by: share).divided(by: hoursPerUnit)
        guard net.isPositive else { return .failure(.noNetPay) }
        return .success(try MoneyTimeRate(perHour: net, currency: pay.currency))
    }

    public static func rate(
        _ basis: LifeTimeBasis?, on date: FinancialDate
    ) throws -> Result<MoneyTimeRate, LifeTimeGap> {
        switch basis {
        case nil:
            return .failure(.noBasis)
        case .rate(let money):
            guard money.isPositive else { return .failure(.noNetPay) }
            return .success(try MoneyTimeRate(perHour: ExactRational(money.amount), currency: money.currency))
        case .job(let terms):
            guard let effective = terms.filter({ $0.starts <= date }).max(by: { $0.starts < $1.starts }) else {
                return .failure(.noTerms)
            }
            return try netPerHour(definition: effective.definition, referenceHours: effective.referenceHours)
        }
    }

    public static func rate(
        _ basis: LifeTimeBasis?, on date: FinancialDate, in currency: Currency,
        context: FinancialCalculationContext
    ) throws -> Result<MoneyTimeRate, LifeTimeGap> {
        try rate(basis, on: date, in: currency) { try context.selectedRate(pair: $0, asOf: date) }
    }

    public static func equivalent(
        of amount: Money, basis: LifeTimeBasis?, on date: FinancialDate,
        context: FinancialCalculationContext
    ) throws -> Result<LifeTimeEquivalent, LifeTimeGap> {
        try equivalent(of: amount, basis: basis, on: date) { try context.selectedRate(pair: $0, asOf: date) }
    }

    public static func equivalent(
        of amount: Money, basis: LifeTimeBasis?, on date: FinancialDate, rates: [ExchangeRateBasis],
        policy: ExchangeSelectionPolicy? = nil
    ) throws -> Result<LifeTimeEquivalent, LifeTimeGap> {
        try equivalent(of: amount, basis: basis, on: date) {
            try ExchangeSelection.select(pair: $0, asOf: date, rates: rates, policy: policy)
        }
    }

    private static func equivalent(
        of amount: Money, basis: LifeTimeBasis?, on date: FinancialDate,
        quote: (CurrencyPair) throws -> SelectedExchangeRate?
    ) throws -> Result<LifeTimeEquivalent, LifeTimeGap> {
        try rate(basis, on: date, in: amount.currency, quote: quote).mapThrowing { rate in
            LifeTimeEquivalent(amount: amount, hours: try rate.hours(for: amount), rate: rate)
        }
    }

    private static func rate(
        _ basis: LifeTimeBasis?, on date: FinancialDate, in currency: Currency,
        quote: (CurrencyPair) throws -> SelectedExchangeRate?
    ) throws -> Result<MoneyTimeRate, LifeTimeGap> {
        let earned: MoneyTimeRate
        switch try rate(basis, on: date) {
        case .failure(let gap): return .failure(gap)
        case .success(let value): earned = value
        }
        guard earned.currency != currency else { return .success(earned) }
        let pair = CurrencyPair(source: earned.currency, destination: currency)
        guard let selected = try quote(pair) else { return .failure(.missingQuote(pair, date: date)) }
        return .success(
            try MoneyTimeRate(
                perHour: earned.perHour.multiplied(by: selected.multiplier), currency: currency,
                quote: selected.observation))
    }

    public static func total(_ parts: [Result<LifeTimeEquivalent, LifeTimeGap>]) throws -> ExactRational? {
        var sum = ExactRational.zero
        for part in parts {
            guard case .success(let equivalent) = part else { return nil }
            sum = try sum.adding(equivalent.hours)
        }
        return sum
    }
}

extension Result {
    fileprivate func mapThrowing<Value>(_ transform: (Success) throws -> Value) throws -> Result<Value, Failure> {
        switch self {
        case .success(let value): .success(try transform(value))
        case .failure(let error): .failure(error)
        }
    }
}
