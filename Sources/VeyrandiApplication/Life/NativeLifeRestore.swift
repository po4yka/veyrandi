public import VeyrandiCore

extension NativeLifeBook {
    public func restoring(from source: SpaceID, using restored: LedgerRestoredBook) throws -> Self {
        guard restored.book.spaceID != source else { throw DomainValidationError.scopeMismatch }
        return try mapping(NativeRelatedLinks(space: source, restoration: restored))
    }

    public func resolvingLinks(in book: LedgerBook) throws -> Self {
        var valid = try mapping(NativeRelatedLinks(book: book))
        let units = Set(book.units.map(\.id))
        for (index, list) in shoppingLists.enumerated() {
            if let pending = list.pendingCheckout, units.contains(pending.unit),
                !book.execution.purgedEventIDs.contains(pending.eventID)
            {
                valid.shoppingLists[index].pendingCheckout = pending
            }
        }
        return valid
    }

    private func mapping(_ map: NativeRelatedLinks) throws -> Self {
        let book = Self(
            shoppingLists: shoppingLists.map(map.list), weekendWindows: weekendWindows.map(map.window),
            plans: plans.map(map.plan), planTemplates: planTemplates.map(map.template), jobs: jobs.map(map.job),
            habits: habits.map(map.habit), ownedItems: ownedItems.map(map.ownedItem))
        try book.validate()
        return book
    }
}

extension NativeRelatedLinks {
    func link(_ value: NativeLifeRecordLink) -> NativeLifeRecordLink? {
        guard let event = id(value.event), let component = id(value.component), owner(of: component) == event
        else {
            return nil
        }
        return .init(event: event, component: component)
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
        copy.goal = value.goal.flatMap { id($0) }
        return copy
    }

    func plan(_ value: NativePlan) -> NativePlan {
        var copy = value
        copy.category = value.category.flatMap { id($0) }
        if case .bought(let event) = value.wishlist {
            copy.wishlist = id(event).map { .bought(event: $0) } ?? .wanted
        }
        copy.fundingTarget = id(value.fundingTarget) ?? value.fundingTarget
        copy.payments = value.payments.compactMap { payment in
            guard let link = link(.init(event: payment.event, component: payment.component)) else { return nil }
            return .init(
                id: payment.id, event: link.event, component: link.component, amount: payment.amount,
                stage: payment.stage,
                role: payment.role)
        }
        return copy
    }

    func template(_ value: NativePlanTemplate) -> NativePlanTemplate {
        var copy = value
        copy.category = value.category.flatMap { id($0) }
        return copy
    }

    func job(_ value: NativeJob) -> NativeJob {
        var copy = value
        copy.receipts = value.receipts.compactMap(link)
        return copy
    }

    func habit(_ value: NativeHabit) -> NativeHabit {
        var copy = value
        copy.occurrences = value.occurrences.map { occurrence in
            var mapped = occurrence
            if case .consumed(let actual?) = occurrence.outcome {
                mapped.outcome = .consumed(actual: id(actual))
            }
            return mapped
        }
        return copy
    }

    func ownedItem(_ value: NativeOwnedItem) -> NativeOwnedItem {
        var copy = value
        copy.purchase = value.purchase.flatMap(link)
        return copy
    }
}
