import Foundation

private extension Money {
    var fitsAtMinorUnitScale: Bool {
        amount.decimalValue < Decimal(sign: .plus, exponent: 38 - currency.minorUnits, significand: 1)
    }
}

struct LedgerMonetaryIndex: Hashable, Sendable {
    private var units: [EntityID<AccountUnit>: Money] = [:]
    private var components: [Currency: Money] = [:]
    private let known: Set<EntityID<AccountUnit>>
    private var history: [EntityID<AccountUnit>: LedgerBalanceHistory] = [:]

    init(units: [AccountUnit] = []) {
        known = Set(units.map(\.id))
    }

    var canBatchExpenseAmounts: Bool {
        units.values.allSatisfy(\.fitsAtMinorUnitScale) && components.values.allSatisfy(\.fitsAtMinorUnitScale)
    }

    func canIsolateAmounts(of expense: LedgerEvent) -> Bool {
        units[expense.movements[0].accountUnit.id]?.fitsAtMinorUnitScale != false
            && components[expense.components[0].amount.currency]?.fitsAtMinorUnitScale != false
    }

    mutating func start(_ opening: AccountOpening) throws {
        let id = opening.accountUnit.id
        history[id] = LedgerBalanceHistory(opening: opening)
        try add(opening.amount, to: id)
    }

    private mutating func add(_ amount: Money, to unit: EntityID<AccountUnit>) throws {
        guard !amount.isZero else { return }
        let magnitude = amount.isNegative ? amount.negated() : amount
        units[unit] = try (units[unit] ?? Money(.zero, currency: amount.currency)).adding(magnitude)
    }

    mutating func remove(_ event: LedgerEvent) throws {
        for movement in event.movements {
            let id = movement.accountUnit.id
            let amount = movement.amount
            let remaining = try units[id]?.subtracting(amount.isNegative ? amount.negated() : amount)
            units[id] = remaining?.isZero == true ? nil : remaining
            if event.affectsBalance {
                try history[id]?.change(by: amount.negated(), on: event.dates.financialDate)
            }
        }
        for component in event.components {
            let currency = component.amount.currency
            let remaining = try components[currency]?.subtracting(component.amount)
            components[currency] = remaining?.isZero == true ? nil : remaining
        }
    }

    mutating func add(_ event: LedgerEvent) throws {
        for movement in event.movements {
            let id = movement.accountUnit.id
            try add(movement.amount, to: id)
            if event.affectsBalance {
                try history[id]?.change(by: movement.amount, on: event.dates.financialDate)
            }
        }
        for component in event.components {
            let amount = component.amount
            components[amount.currency] = try (components[amount.currency] ?? Money(.zero, currency: amount.currency))
                .adding(amount)
        }
    }

    func balance(for unit: ScopedReference<AccountUnit>, asOf cutoff: FinancialDate) throws -> LedgerUnitBalance {
        guard known.contains(unit.id) else { throw DomainValidationError.missingReference("balance unit") }
        guard let history = history[unit.id] else {
            return .init(unit: unit, cutoff: cutoff, basis: .unavailableOpening, deficit: nil)
        }
        guard let money = history.amount(asOf: cutoff) else {
            return .init(unit: unit, cutoff: cutoff, basis: .unknownBeforeOpening, deficit: nil)
        }
        let deficit = money.isNegative ? money.negated() : Money(.zero, currency: money.currency)
        return .init(unit: unit, cutoff: cutoff, basis: .anchored(money), deficit: deficit)
    }
}

private struct LedgerBalanceHistory: Hashable, Sendable {
    private struct Closing: Hashable, Sendable {
        let date: FinancialDate
        var amount: Money
    }

    let opening: AccountOpening
    private var closings: [Closing] = []

    init(opening: AccountOpening) { self.opening = opening }

    private func firstAfter(_ day: FinancialDate) -> Int {
        if let last = closings.last, day >= last.date { return closings.count }
        var low = 0
        var high = closings.count
        while low < high {
            let middle = low + (high - low) / 2
            if closings[middle].date <= day { low = middle + 1 } else { high = middle }
        }
        return low
    }

    func amount(asOf day: FinancialDate) -> Money? {
        guard day >= opening.date else { return nil }
        let next = firstAfter(day)
        return next == 0 ? opening.amount : closings[next - 1].amount
    }

    mutating func change(by delta: Money, on day: FinancialDate) throws {
        guard day >= opening.date, !delta.isZero else { return }
        let next = firstAfter(day)
        let old = next == 0 ? opening.amount : closings[next - 1].amount
        let updated = try old.adding(delta)
        for position in next..<closings.count {
            closings[position].amount = try closings[position].amount.adding(delta)
        }
        if next == 0 || closings[next - 1].date != day {
            closings.insert(.init(date: day, amount: updated), at: next)
        } else if updated == (next == 1 ? opening.amount : closings[next - 2].amount) {
            closings.remove(at: next - 1)
        } else {
            closings[next - 1].amount = updated
        }
    }
}
