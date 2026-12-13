struct LedgerAmountBounds: Hashable, Sendable {
    private var units: [EntityID<AccountUnit>: Money] = [:]
    private var components: [Currency: Money] = [:]

    mutating func add(_ amount: Money, to unit: EntityID<AccountUnit>) throws {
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
        }
        for component in event.components {
            let currency = component.amount.currency
            let remaining = try components[currency]?.subtracting(component.amount)
            components[currency] = remaining?.isZero == true ? nil : remaining
        }
    }

    mutating func add(_ event: LedgerEvent) throws {
        for movement in event.movements { try add(movement.amount, to: movement.accountUnit.id) }
        for component in event.components {
            let amount = component.amount
            components[amount.currency] = try (components[amount.currency] ?? Money(.zero, currency: amount.currency))
                .adding(amount)
        }
    }
}
