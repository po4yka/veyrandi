import Foundation
import VeyrandiApplication
import VeyrandiCore

struct LifeWireItem: Codable {
    let id: UUID
    let name: String
    let quantity: String
    let unit: String
    let unitPrice: PurchaseWireMoney?
    let discount: PurchaseWireMoney?
    let taxPercent: String?
    let inBasket: Bool
    let category: UUID?
    let removed: Bool

    init(_ value: NativeShoppingItem) {
        id = value.id; name = value.name; quantity = value.quantity.canonicalString; unit = value.unit
        unitPrice = value.unitPrice.map(PurchaseWireMoney.init); discount = value.discount.map(PurchaseWireMoney.init)
        taxPercent = value.taxPercent?.canonicalString; inBasket = value.inBasket
        category = value.category?.rawValue; removed = value.removed
    }

    func value() throws -> NativeShoppingItem {
        try .init(
            id: id, name: name, quantity: ExactDecimal(quantity), unit: unit, unitPrice: unitPrice?.value(),
            discount: discount?.value(), taxPercent: taxPercent.map { try ExactDecimal($0) }, inBasket: inBasket,
            category: category.map { .init($0) }, removed: removed)
    }
}

struct LifeWireCheckout: Codable {
    let id: UUID
    let operationID: UUID
    let eventID: UUID
    let amount: PurchaseWireMoney
    let unit: UUID
    let date: LedgerWireDay
    let estimate: PurchaseWireMoney?
    /// `pending`, `recorded`, or `reversed`.
    let state: String
    let reason: String?
    let reversedAt: Date?
    let createdAt: Date

    init(_ value: NativeShoppingCheckout) {
        id = value.id; operationID = value.operationID; eventID = value.eventID.rawValue
        amount = .init(value.amount); unit = value.unit.rawValue; date = .init(value.date)
        estimate = value.estimate.map(PurchaseWireMoney.init); createdAt = value.createdAt
        switch value.state {
        case .pending: state = "pending"; reason = nil; reversedAt = nil
        case .recorded: state = "recorded"; reason = nil; reversedAt = nil
        case .reversed(let text, let instant): state = "reversed"; reason = text; reversedAt = instant
        }
    }

    func value() throws -> NativeShoppingCheckout {
        let state: NativeShoppingCheckout.State
        switch (self.state, reason, reversedAt) {
        case ("pending", nil, nil): state = .pending
        case ("recorded", nil, nil): state = .recorded
        case ("reversed", let reason?, let instant?): state = .reversed(reason: reason, at: instant)
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: id, operationID: operationID, eventID: .init(eventID), amount: amount.value(), unit: .init(unit),
            date: date.value(), estimate: estimate?.value(), state: state, createdAt: createdAt)
    }
}

struct LifeWireList: Codable {
    let id: UUID
    let name: String
    let note: String?
    let currency: String
    let items: [LifeWireItem]
    let pendingCheckout: LifeWireCheckout?
    let checkouts: [LifeWireCheckout]
    let archived: Bool
    let createdAt: Date

    init(_ value: NativeShoppingList) {
        id = value.id; name = value.name; note = value.note; currency = value.currency.code
        items = value.items.map(LifeWireItem.init); pendingCheckout = value.pendingCheckout.map(LifeWireCheckout.init)
        checkouts = value.checkouts.map(LifeWireCheckout.init); archived = value.archived; createdAt = value.createdAt
    }

    func value() throws -> NativeShoppingList {
        try .init(
            id: id, name: name, note: note, currency: Currency(code: currency), items: items.map { try $0.value() },
            pendingCheckout: pendingCheckout?.value(), checkouts: checkouts.map { try $0.value() }, archived: archived,
            createdAt: createdAt)
    }
}

struct LifeWireWindow: Codable {
    let id: UUID
    let name: String
    let start: LedgerWireDay
    let end: LedgerWireDay
    let budget: PurchaseWireMoney?
    let category: UUID?
    let archived: Bool

    init(_ value: NativeWeekendWindow) {
        id = value.id; name = value.name; start = .init(value.dates.start); end = .init(value.dates.end)
        budget = value.budget.map(PurchaseWireMoney.init); category = value.category?.rawValue
        archived = value.archived
    }

    func value() throws -> NativeWeekendWindow {
        try .init(
            id: id, name: name, dates: .init(start: start.value(), end: end.value()), budget: budget?.value(),
            category: category.map { .init($0) }, archived: archived)
    }
}

struct LifeWireAllocation: Codable {
    let id: UUID
    let event: UUID
    let component: UUID?
    let client: UUID?
    let purpose: String
    let amount: PurchaseWireMoney
    let classification: String
    let label: String?

    init(_ value: NativeBusinessAllocation) {
        id = value.id; event = value.event.rawValue; component = value.component?.rawValue; client = value.client
        purpose = value.purpose.rawValue; amount = .init(value.amount)
        classification = value.classification.rawValue; label = value.label
    }

    func value() throws -> NativeBusinessAllocation {
        guard let purpose = BusinessPurpose(rawValue: purpose),
            let classification = NativeBusinessAllocation.Classification(rawValue: classification)
        else { throw LedgerPersistenceError.invalidArchive }
        return try .init(
            id: id, event: .init(event), component: component.map { .init($0) }, client: client, purpose: purpose,
            amount: amount.value(), classification: classification, label: label)
    }
}

struct LifeWireClient: Codable {
    let id: UUID
    let name: String
}

struct LifeWireBusiness: Codable {
    let id: UUID
    let name: String
    let currency: String
    let clients: [LifeWireClient]
    let allocations: [LifeWireAllocation]
    let archived: Bool

    init(_ value: NativeBusiness) {
        id = value.id; name = value.name; currency = value.currency.code
        clients = value.clients.map { .init(id: $0.id, name: $0.name) }
        allocations = value.allocations.map(LifeWireAllocation.init); archived = value.archived
    }

    func value() throws -> NativeBusiness {
        try .init(
            id: id, name: name, currency: Currency(code: currency),
            clients: clients.map { .init(id: $0.id, name: $0.name) }, allocations: allocations.map { try $0.value() },
            archived: archived)
    }
}

struct LifeWirePlan: Codable {
    let id: UUID
    let name: String
    let kind: String
    let status: String
    let archived: Bool
    let targetDate: LedgerWireDay?
    let estimate: PurchaseWireMoney?
    let category: UUID?
    let note: String?
    /// `wanted`, `postponed`, `removed`, `bought`, or nil for a plan without a wishlist state.
    let wishlist: String?
    let boughtEvent: UUID?
    let structure: LifeWirePlanStructure
    let createdAt: Date
    let updatedAt: Date

    init(_ value: NativePlan) {
        structure = .init(value)
        id = value.id; name = value.name; kind = value.kind.rawValue; status = value.status.rawValue
        archived = value.archived; targetDate = value.targetDate.map(LedgerWireDay.init)
        estimate = value.estimate.map(PurchaseWireMoney.init); category = value.category?.rawValue
        note = value.note; createdAt = value.createdAt; updatedAt = value.updatedAt
        switch value.wishlist {
        case nil: wishlist = nil; boughtEvent = nil
        case .wanted: wishlist = "wanted"; boughtEvent = nil
        case .postponed: wishlist = "postponed"; boughtEvent = nil
        case .removed: wishlist = "removed"; boughtEvent = nil
        case .bought(let event): wishlist = "bought"; boughtEvent = event.rawValue
        }
    }

    func value() throws -> NativePlan {
        guard let kind = PlanKind(rawValue: kind), let status = NativePlanStatus(rawValue: status),
            let priority = NativePlanPriority(rawValue: structure.priority)
        else { throw LedgerPersistenceError.invalidArchive }
        let state: NativeWishlistState?
        switch (wishlist, boughtEvent) {
        case (nil, nil): state = nil
        case ("wanted", nil): state = .wanted
        case ("postponed", nil): state = .postponed
        case ("removed", nil): state = .removed
        case ("bought", let event?): state = .bought(event: .init(event))
        default: throw LedgerPersistenceError.invalidArchive
        }
        return try .init(
            id: id, name: name, kind: kind, status: status, archived: archived, targetDate: targetDate?.value(),
            estimate: estimate?.value(), category: category.map { .init($0) }, note: note, wishlist: state,
            costs: structure.costs.map { try $0.value() }, stages: structure.stages.map { try $0.value() },
            options: structure.options.map { try $0.value() },
            selectedOption: structure.selectedOption.map { .init($0) },
            horizonMonths: structure.horizonMonths, payments: structure.payments.map { try $0.value() },
            fundingTarget: .init(structure.fundingTarget), history: structure.history.map { try $0.value() },
            fulfilledCosts: Set(structure.fulfilledCosts.map { .init($0) }),
            waivedStages: Set(structure.waivedStages.map { .init($0) }),
            scenarios: structure.scenarios.map { try $0.value() }, quote: structure.quote.value(),
            revisions: structure.revisions.map { try $0.value() }, priority: priority, createdAt: createdAt,
            updatedAt: updatedAt)
    }
}

/// The stored and archived form of the life book. Decoding builds typed values and then validates the whole book.
struct LifeWireBook: Codable {
    let shoppingLists: [LifeWireList]
    let weekendWindows: [LifeWireWindow]
    let businesses: [LifeWireBusiness]
    let plans: [LifeWirePlan]
    let planTemplates: [LifeWirePlanTemplate]
    let jobs: [LifeWireJob]
    let habits: [LifeWireHabit]
    let ownedItems: [LifeWireOwnedItem]
    let revision: Int

    init(_ value: NativeLifeBook) {
        shoppingLists = value.shoppingLists.map(LifeWireList.init)
        weekendWindows = value.weekendWindows.map(LifeWireWindow.init)
        businesses = value.businesses.map(LifeWireBusiness.init); plans = value.plans.map(LifeWirePlan.init)
        planTemplates = value.planTemplates.map(LifeWirePlanTemplate.init)
        jobs = value.jobs.map(LifeWireJob.init); habits = value.habits.map(LifeWireHabit.init)
        ownedItems = value.ownedItems.map(LifeWireOwnedItem.init)
        revision = value.revision
    }

    func value() throws -> NativeLifeBook {
        let book = try NativeLifeBook(
            shoppingLists: shoppingLists.map { try $0.value() }, weekendWindows: weekendWindows.map { try $0.value() },
            businesses: businesses.map { try $0.value() }, plans: plans.map { try $0.value() },
            planTemplates: planTemplates.map { try $0.value() }, jobs: jobs.map { try $0.value() },
            habits: habits.map { try $0.value() }, ownedItems: ownedItems.map { try $0.value() }, revision: revision)
        try book.validate()
        return book
    }
}
