public import VeyrandiCore

extension NativeLifeBook {
    /// The book of a restored space. Each reference to a record, a component, an account unit, or a category moves to
    /// its restored identity. A reference that the restore did not keep is dropped, so it never attaches to an
    /// unrelated record: a category becomes nil, a checkout or an allocation leaves the book, and a bought wishlist
    /// state becomes wanted, because bought needs a confirmed record.
    public func restoring(from source: SpaceID, using restored: LedgerRestoredBook) throws -> Self {
        guard restored.book.spaceID != source else { throw DomainValidationError.scopeMismatch }
        let map = NativeLifeRestoreMap(source: source, restored: restored)
        let book = Self(
            shoppingLists: shoppingLists.map(map.list), weekendWindows: weekendWindows.map(map.window),
            businesses: businesses.map(map.business), plans: plans.map(map.plan))
        try book.validate()
        return book
    }
}

struct NativeLifeRestoreMap {
    let source: SpaceID
    let restored: LedgerRestoredBook

    func id<Entity: DomainEntity>(_ value: EntityID<Entity>) -> EntityID<Entity>? {
        let reference = ScopedReference<Entity>(spaceID: source, id: value)
        guard restored.identityBindings[EntityPointer(reference)] != nil else { return nil }
        return try? restored.reference(for: reference).id
    }

    func list(_ value: NativeShoppingList) -> NativeShoppingList {
        var copy = value
        copy.items = value.items.map { item in
            var item = item
            item.category = item.category.flatMap { id($0) }
            return item
        }
        copy.pendingCheckout = value.pendingCheckout.flatMap(checkout)
        copy.checkouts = value.checkouts.compactMap(checkout)
        return copy
    }

    func checkout(_ value: NativeShoppingCheckout) -> NativeShoppingCheckout? {
        guard let event = id(value.eventID), let unit = id(value.unit) else { return nil }
        return .init(
            id: value.id, operationID: value.operationID, eventID: event, amount: value.amount, unit: unit,
            date: value.date, estimate: value.estimate, state: value.state, createdAt: value.createdAt)
    }

    func window(_ value: NativeWeekendWindow) -> NativeWeekendWindow {
        var copy = value
        copy.category = value.category.flatMap { id($0) }
        return copy
    }

    func business(_ value: NativeBusiness) -> NativeBusiness {
        var copy = value
        copy.allocations = value.allocations.compactMap { allocation in
            guard let event = id(allocation.event) else { return nil }
            var mapped = allocation
            mapped.event = event
            if let component = allocation.component {
                guard let restoredComponent = id(component) else { return nil }
                mapped.component = restoredComponent
            }
            return mapped
        }
        return copy
    }

    func plan(_ value: NativePlan) -> NativePlan {
        var copy = value
        copy.category = value.category.flatMap { id($0) }
        if case .bought(let event) = value.wishlist {
            copy.wishlist = id(event).map { .bought(event: $0) } ?? .wanted
        }
        // A funding owner that the restore did not keep has no ledger record, so its identity stays free to create.
        copy.fundingTarget = id(value.fundingTarget) ?? value.fundingTarget
        // A payment link needs its record; a link without one leaves the plan.
        copy.payments = value.payments.compactMap { payment in
            guard let event = id(payment.event), let component = id(payment.component) else { return nil }
            return .init(
                id: payment.id, event: event, component: component, amount: payment.amount, stage: payment.stage,
                role: payment.role)
        }
        return copy
    }
}
