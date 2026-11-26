import Foundation
public import VeyrandiCore

public struct NativeTripCurrencyBalance: Hashable, Sendable {
    public let currency: Currency
    public let paid: [Money]
    public let share: [Money]
    public let net: [Money]
    public let transfers: [NativeTripTransfer]
    public let settled: Money

    public var isSettled: Bool { transfers.isEmpty }

    public let owed: Money

    public var settledShare: Double? {
        let total = (owed.amount.decimalValue as NSDecimalNumber).doubleValue
        guard total > 0 else { return nil }
        return min(1, (settled.amount.decimalValue as NSDecimalNumber).doubleValue / total)
    }
}

public enum NativeTripBalance {
    public static func balances(
        _ trip: NativeOverviewTrip, ledger: LedgerBook, today: FinancialDate
    ) throws -> [NativeTripCurrencyBalance] {
        let sharing = trip.extras.sharing
        guard sharing.isShared else { return [] }
        let count = sharing.members.count
        var paid: [String: [ExactDecimal]] = [:]
        var share: [String: [ExactDecimal]] = [:]
        var currencies: [String: Currency] = [:]
        for event in ledger.events
        where event.metadata.state.hasFinancialEffect && trip.linkedEventIDs.contains(event.id.rawValue)
            && !event.content.annotations.excludedFromReports && event.dates.financialDate <= today
        {
            for (currency, amount) in try spending(event) where !amount.isZero {
                let code = currency.code
                currencies[code] = currency
                var paidRow = paid[code] ?? Array(repeating: .zero, count: count)
                let payer = sharing.payers[event.id.rawValue] ?? 0
                paidRow[payer] = try paidRow[payer].adding(amount)
                paid[code] = paidRow
                var shareRow = share[code] ?? Array(repeating: .zero, count: count)
                for (index, part) in try split(Money(amount, currency: currency), count: count).enumerated() {
                    shareRow[index] = try shareRow[index].adding(part.amount)
                }
                share[code] = shareRow
            }
        }
        for amount in sharing.settlements.flatMap(\.transfers).map(\.amount)
        where currencies[amount.currency.code] == nil {
            currencies[amount.currency.code] = amount.currency
            paid[amount.currency.code] = Array(repeating: .zero, count: count)
            share[amount.currency.code] = Array(repeating: .zero, count: count)
        }
        return try currencies.keys.sorted().compactMap { code in
            guard let currency = currencies[code], let paidRow = paid[code], let shareRow = share[code] else {
                return nil
            }
            return try balance(currency, paid: paidRow, share: shareRow, settlements: sharing.settlements)
        }
    }

    private static func balance(
        _ currency: Currency, paid: [ExactDecimal], share: [ExactDecimal], settlements: [NativeTripSettlement]
    ) throws -> NativeTripCurrencyBalance {
        var net = try zip(paid, share).map { try $0.subtracting($1) }
        for transfer in settlements.flatMap(\.transfers) where transfer.amount.currency == currency {
            net[transfer.from] = try net[transfer.from].adding(transfer.amount.amount)
            net[transfer.recipient] = try net[transfer.recipient].subtracting(transfer.amount.amount)
        }
        let money = { (value: ExactDecimal) in Money(value, currency: currency) }
        let open = try transfers(net, currency: currency)
        let settled = try settledTotal(settlements, currency: currency)
        return .init(
            currency: currency, paid: paid.map(money), share: share.map(money), net: net.map(money),
            transfers: open, settled: money(settled),
            owed: money(try open.reduce(settled) { try $0.adding($1.amount.amount) }))
    }

    private static func settledTotal(_ settlements: [NativeTripSettlement], currency: Currency) throws -> ExactDecimal {
        try settlements.flatMap(\.transfers).filter { $0.amount.currency == currency }
            .reduce(ExactDecimal.zero) { try $0.adding($1.amount.amount) }
    }

    static func spending(_ event: LedgerEvent) throws -> [(Currency, ExactDecimal)] {
        var totals: [String: (Currency, ExactDecimal)] = [:]
        for component in event.components {
            let signed: ExactDecimal? =
                switch component.purpose {
                case .expense, .fee, .retainedDeposit: component.amount.amount
                case .refund: try component.amount.amount.negated()
                default: nil
                }
            guard let signed else { continue }
            let code = component.amount.currency.code
            let current = totals[code]?.1 ?? .zero
            totals[code] = (component.amount.currency, try current.adding(signed))
        }
        return totals.keys.sorted().compactMap { totals[$0] }
    }

    static func split(_ money: Money, count: Int) throws -> [Money] {
        let scale = money.currency.minorUnits
        let units = try money.amount.scaledByPowerOfTen(scale)
        guard let signed = Int64(units.canonicalString), signed != .min else {
            throw DomainValidationError.outOfRange("trip split")
        }
        let total = abs(signed)
        let sign: Int64 = signed < 0 ? -1 : 1
        let base = total / Int64(count)
        let remainder = Int(total - base * Int64(count))
        return try (0..<count).map { index in
            let minor = sign * (base + (index < remainder ? 1 : 0))
            return Money(try ExactDecimal(integer: minor).scaledByPowerOfTen(-scale), currency: money.currency)
        }
    }

    static func transfers(_ net: [ExactDecimal], currency: Currency) throws -> [NativeTripTransfer] {
        var values = net
        var result: [NativeTripTransfer] = []
        while let pair = nextPair(values) {
            let (debtor, creditor) = pair
            let owed = try values[debtor].negated()
            let amount = min(owed, values[creditor])
            result.append(try .init(from: debtor, recipient: creditor, amount: Money(amount, currency: currency)))
            values[debtor] = try values[debtor].adding(amount)
            values[creditor] = try values[creditor].subtracting(amount)
        }
        return result
    }

    private static func nextPair(_ values: [ExactDecimal]) -> (Int, Int)? {
        guard let debtor = values.indices.min(by: { values[$0] < values[$1] }),
            let creditor = values.indices.max(by: { values[$0] < values[$1] }),
            values[debtor].isNegative, values[creditor] > .zero
        else { return nil }
        return (debtor, creditor)
    }
}
