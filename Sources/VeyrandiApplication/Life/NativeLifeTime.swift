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
        if !hours.isZero, minutes < sixty, minutes > sixty.negated() {
            unit = .minutes
            number = minutes
        } else if rounded < limit, rounded > limit.negated() {
            unit = .hours
            number = rounded
        } else {
            unit = .days
            number = try hours.divided(by: Self.workDay).quantized(using: DecimalQuantization(scale: 1)).value
        }
    }

    private init(hours: ExactRational, unit: NativeLifeTimeUnit, number: ExactDecimal) {
        self.hours = hours
        self.unit = unit
        self.number = number
    }

    public var inWorkDays: NativeLifeTimeValue {
        guard let days = NativeLifeTime.share(hours, of: 8)?.quantizedValueIfRepresentable(using: .tenths),
            hours.isZero || !days.isZero
        else { return self }
        return .init(hours: hours, unit: .days, number: days)
    }

    public static let workDay = ExactRational(ExactDecimal(integer: 8))

    public static func shown(_ hours: ExactRational?) -> NativeLifeTimeValue? {
        guard let hours else { return nil }
        do { return try NativeLifeTimeValue(hours: hours) } catch {
            NativeFailureLog.record("life time display", error)
            return nil
        }
    }

    public var isMoreThanOneDay: Bool {
        NativeLifeTime.difference(hours, Self.workDay)?.isPositive ?? false
    }
}

public struct NativeLifeTime: Hashable, Sendable {
    public let basis: LifeTimeBasis
    public let rates: [ExchangeRateBasis]

    public func equivalent(
        of amount: Money, on date: FinancialDate
    ) throws -> Result<LifeTimeEquivalent, LifeTimeGap> {
        try LifeTimeEngine.equivalent(of: amount, basis: basis, on: date, rates: rates)
    }

    public func rate(on date: FinancialDate) -> MoneyTimeRate? {
        do {
            guard case .success(let rate) = try LifeTimeEngine.rate(basis, on: date) else { return nil }
            return rate
        } catch {
            NativeFailureLog.record("life time hourly rate", error)
            return nil
        }
    }

    public func converts(_ amount: Money, on date: FinancialDate) -> Bool {
        rate(on: date)?.currency != amount.currency
    }

    public func outcome(of amount: Money, on date: FinancialDate) -> Result<NativeLifeTimeValue, LifeTimeGap>? {
        do {
            switch try equivalent(of: amount, on: date) {
            case .success(let equivalent): return .success(try NativeLifeTimeValue(hours: equivalent.hours))
            case .failure(let gap): return .failure(gap)
            }
        } catch {
            NativeFailureLog.record("life time equivalent", error)
            return nil
        }
    }

    public func value(of amount: Money, on date: FinancialDate) -> NativeLifeTimeValue? {
        guard case .success(let value)? = outcome(of: amount, on: date) else { return nil }
        return value
    }

    public func hours(_ value: ExactRational, in currency: Currency, on date: FinancialDate) -> ExactRational? {
        do {
            let unit = try equivalent(of: Money(.one, currency: currency), on: date)
            guard case .success(let equivalent) = unit else { return nil }
            return try equivalent.hours.multiplied(by: value)
        } catch {
            NativeFailureLog.record("life time hours", error)
            return nil
        }
    }

    public func total(_ amounts: [(amount: Money, date: FinancialDate)]) -> NativeLifeTimeValue? {
        do {
            let parts = try amounts.map { try equivalent(of: $0.amount, on: $0.date) }
            return NativeLifeTimeValue.shown(try LifeTimeEngine.total(parts))
        } catch {
            NativeFailureLog.record("life time total", error)
            return nil
        }
    }

    public func flow(_ parts: [NativeLifeTimePart]) -> NativeLifeTimeFlow {
        var income: ExactRational? = .zero
        var expense: ExactRational? = .zero
        var categories: [EntityID<VeyrandiCore.Category>?: ExactRational] = [:]
        for part in parts {
            let time = hours(part.amount, in: part.currency, on: part.valuation)
            switch part.kind {
            case .income:
                income = Self.sum(income, time)
            case .expense, .refund:
                let signed = part.kind == .refund ? Self.difference(.zero, time) : time
                expense = Self.sum(expense, signed)
                if let signed { categories[part.category] = Self.sum(categories[part.category] ?? .zero, signed) }
            }
        }
        return .init(income: income, expense: expense, categories: expense == nil ? [:] : categories)
    }

    public static func sum(_ total: ExactRational?, _ part: ExactRational?) -> ExactRational? {
        guard let total, let part else { return nil }
        do { return try total.adding(part) } catch {
            NativeFailureLog.record("life time addition", error)
            return nil
        }
    }

    public static func share(_ total: ExactRational?, of parts: Int) -> ExactRational? {
        guard let total else { return nil }
        do { return try total.divided(by: ExactRational(ExactDecimal(integer: Int64(parts)))) } catch {
            NativeFailureLog.record("life time share", error)
            return nil
        }
    }

    public static func difference(_ total: ExactRational?, _ part: ExactRational?) -> ExactRational? {
        guard let total, let part else { return nil }
        do { return try total.subtracting(part) } catch {
            NativeFailureLog.record("life time difference", error)
            return nil
        }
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
    public let valuation: FinancialDate
    public let category: EntityID<VeyrandiCore.Category>?

    public init(
        kind: Kind, amount: ExactRational, currency: Currency, date: FinancialDate, valuation: FinancialDate? = nil,
        category: EntityID<VeyrandiCore.Category>? = nil
    ) {
        self.kind = kind
        self.amount = amount
        self.currency = currency
        self.date = date
        self.valuation = valuation ?? date
        self.category = category
    }

    public init?(
        kind: Kind, original: Money, share: ExactRational, date: FinancialDate,
        category: EntityID<VeyrandiCore.Category>? = nil
    ) {
        do {
            let size = original.isNegative ? original.negated() : original
            self.init(
                kind: kind, amount: try ExactRational(size.amount).multiplied(by: share), currency: original.currency,
                date: date, category: category)
        } catch {
            NativeFailureLog.record("life time report share", error)
            return nil
        }
    }
}

public struct NativeLifeTimeFlow: Hashable, Sendable {
    public let income: ExactRational?
    public let expense: ExactRational?
    public let categories: [EntityID<VeyrandiCore.Category>?: ExactRational]

    public var difference: ExactRational? {
        NativeLifeTime.difference(income, expense)
    }

    public var largest: [EntityID<VeyrandiCore.Category>?] {
        let positive = categories.filter { $0.value.isPositive }
        let smaller = { (one: ExactRational, two: ExactRational) in
            NativeLifeTime.difference(one, two)?.isNegative ?? false
        }
        guard let top = positive.values.max(by: smaller) else { return [] }
        return positive.filter { $0.value == top }.map(\.key)
    }
}

extension MoneyTimeRate {
    public func shownTime(for amount: Money) -> NativeLifeTimeValue? {
        do { return try NativeLifeTimeValue(hours: hours(for: amount)) } catch {
            NativeFailureLog.record("life time converter hours", error)
            return nil
        }
    }

    public func shownMoney(forHours hours: ExactRational) -> Money? {
        do {
            let scale = try DecimalQuantization(scale: currency.minorUnits)
            return try MoneyCalculations.quantize(amount(forHours: hours), using: scale).money
        } catch {
            NativeFailureLog.record("life time converter amount", error)
            return nil
        }
    }

    public func shownMoney(forMinutes minutes: ExactDecimal) -> Money? {
        do {
            let sixty = ExactRational(ExactDecimal(integer: 60))
            return shownMoney(forHours: try ExactRational(minutes).divided(by: sixty))
        } catch {
            NativeFailureLog.record("life time converter minutes", error)
            return nil
        }
    }
}
