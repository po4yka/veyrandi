struct LedgerAmountBounds: Hashable, Sendable {
    private var units: [EntityID<AccountUnit>: Money] = [:]
    private var components: [Currency: Money] = [:]

    mutating func add(_ amount: Money, to unit: EntityID<AccountUnit>) throws {
        let magnitude = amount.isNegative ? try amount.negated() : amount
        units[unit] = try (units[unit] ?? Money(.zero, currency: amount.currency)).adding(magnitude)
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
