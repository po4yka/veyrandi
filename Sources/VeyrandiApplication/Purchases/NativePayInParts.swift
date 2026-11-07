public import VeyrandiCore

public enum NativePartsInterval: String, Hashable, Sendable, CaseIterable { case month, week }

/// "Pay in parts" terms that the person states (F-269). Fees and interest are totals; nil means not entered yet, and
/// zero is a valid value. The app never estimates them.
public struct NativePayInParts: Hashable, Sendable {
    public let count: Int
    public let firstPayment: FinancialDate
    public let fees: Money?
    public let interest: Money?
    public let every: NativePartsInterval

    public init(
        count: Int, firstPayment: FinancialDate, fees: Money?, interest: Money?, every: NativePartsInterval = .month
    ) throws {
        guard (2...120).contains(count), fees.map({ !$0.isNegative }) ?? true,
            interest.map({ !$0.isNegative }) ?? true
        else { throw DomainValidationError.invalidValue("pay in parts") }
        self.count = count
        self.firstPayment = firstPayment
        self.fees = fees
        self.interest = interest
        self.every = every
    }
}

/// The goal funding that a skipped purchase moved.
public struct NativeMovedToGoal: Hashable, Sendable {
    public let allocation: EntityID<FundingAllocation>
    public let amount: Money

    public init(allocation: EntityID<FundingAllocation>, amount: Money) {
        self.allocation = allocation
        self.amount = amount
    }
}

/// One payment: the principal, the fee, and the interest parts.
public struct NativePartPayment: Hashable, Sendable {
    public let day: FinancialDate
    public let principal: Money
    public let fee: Money
    public let interest: Money
    public var total: Money { (try? principal.adding(fee).adding(interest)) ?? principal }
}

public enum NativePayInPartsGap: Error, Hashable, Sendable { case enterFees, enterInterest, otherCurrency }

/// The schedule of the payments, or the reason it is not available.
public struct NativePayInPartsPreview: Hashable, Sendable {
    public let payments: [NativePartPayment]
    /// Price plus fees plus interest.
    public let totalPaid: Money
    /// Total paid minus the price.
    public let extraCost: Money
}

public enum NativePayInPartsSchedule {
    /// Payments from the first day, at the stated interval. Each part is split into whole minor units; the last
    /// payment takes the remainder, so the principal parts add up to the price and the purchase cost counts once.
    public static func preview(
        price: Money, terms: NativePayInParts
    ) throws -> Result<NativePayInPartsPreview, NativePayInPartsGap> {
        guard let fees = terms.fees else { return .failure(.enterFees) }
        guard let interest = terms.interest else { return .failure(.enterInterest) }
        guard fees.currency == price.currency, interest.currency == price.currency else {
            return .failure(.otherCurrency)
        }
        let principal = try split(price, count: terms.count)
        let feeParts = try split(fees, count: terms.count)
        let interestParts = try split(interest, count: terms.count)
        var payments: [NativePartPayment] = []
        for index in 0..<terms.count {
            payments.append(
                .init(
                    day: try day(terms, index: index), principal: principal[index], fee: feeParts[index],
                    interest: interestParts[index]))
        }
        let total = try price.adding(fees).adding(interest)
        return .success(.init(payments: payments, totalPaid: total, extraCost: try total.subtracting(price)))
    }

    private static func day(_ terms: NativePayInParts, index: Int) throws -> FinancialDate {
        switch terms.every {
        case .month: try month(terms.firstPayment, plus: index)
        case .week: try terms.firstPayment.adding(days: index * 7)
        }
    }

    /// Equal parts in whole minor units, with the remainder in the last part: 100.00 in 3 is 33.33, 33.33, 33.34.
    static func split(_ money: Money, count: Int) throws -> [Money] {
        let quantity = try MoneyCalculations.quotient(money, by: ExactDecimal(integer: Int64(count)))
        let policy = try DecimalQuantization(scale: money.currency.minorUnits, rounding: .floor)
        let part = try MoneyCalculations.quantize(quantity, using: policy).money
        var parts = Array(repeating: part, count: count - 1)
        var used = Money(.zero, currency: money.currency)
        for value in parts { used = try used.adding(value) }
        parts.append(try money.subtracting(used))
        return parts
    }

    /// The same day `months` later; a day that the month does not have becomes its last day.
    static func month(_ day: FinancialDate, plus months: Int) throws -> FinancialDate {
        let index = day.year * 12 + day.month - 1 + months
        let year = index / 12
        let month = index % 12 + 1
        var value = min(day.day, 31)
        while value > 28, (try? FinancialDate(year: year, month: month, day: value)) == nil { value -= 1 }
        return try FinancialDate(year: year, month: month, day: value)
    }
}
