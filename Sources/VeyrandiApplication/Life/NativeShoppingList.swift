public import Foundation
public import VeyrandiCore

public struct NativeShoppingItem: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var quantity: ExactDecimal
    public var unit: String
    public var unitPrice: Money?
    public var discount: Money?
    public var taxPercent: ExactDecimal?
    public var inBasket: Bool
    public var category: EntityID<VeyrandiCore.Category>?

    public init(
        id: UUID = UUID(), name: String, quantity: ExactDecimal = .one, unit: String = "pieces",
        unitPrice: Money? = nil, discount: Money? = nil, taxPercent: ExactDecimal? = nil, inBasket: Bool = false,
        category: EntityID<VeyrandiCore.Category>? = nil
    ) {
        self.id = id
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.unitPrice = unitPrice
        self.discount = discount
        self.taxPercent = taxPercent
        self.inBasket = inBasket
        self.category = category
    }
}

public struct NativeShoppingCheckout: Hashable, Sendable, Identifiable {
    public enum State: Hashable, Sendable {
        case pending
        case recorded
        case reversed(reason: String, at: Date)  // swiftlint:disable:this identifier_name
    }

    public let id: UUID
    public let operationID: UUID
    public let eventID: EntityID<LedgerEvent>
    public var amount: Money
    public var unit: EntityID<AccountUnit>
    public var date: FinancialDate
    public var estimate: Money?
    public var state: State
    public let createdAt: Date

    public init(
        id: UUID = UUID(), operationID: UUID = UUID(), eventID: EntityID<LedgerEvent> = .init(), amount: Money,
        unit: EntityID<AccountUnit>, date: FinancialDate, estimate: Money? = nil, state: State = .pending,
        createdAt: Date
    ) {
        self.id = id
        self.operationID = operationID
        self.eventID = eventID
        self.amount = amount
        self.unit = unit
        self.date = date
        self.estimate = estimate
        self.state = state
        self.createdAt = createdAt
    }
}

public struct NativeShoppingList: Hashable, Sendable, Identifiable {
    public let id: UUID
    public var name: String
    public var note: String?
    public var currency: Currency
    public var items: [NativeShoppingItem]
    public var pendingCheckout: NativeShoppingCheckout?
    public var checkouts: [NativeShoppingCheckout]
    public var archived: Bool
    public let createdAt: Date

    public init(
        id: UUID = UUID(), name: String, note: String? = nil, currency: Currency, items: [NativeShoppingItem] = [],
        pendingCheckout: NativeShoppingCheckout? = nil, checkouts: [NativeShoppingCheckout] = [],
        archived: Bool = false, createdAt: Date
    ) {
        self.id = id
        self.name = name
        self.note = note
        self.currency = currency
        self.items = items
        self.pendingCheckout = pendingCheckout
        self.checkouts = checkouts
        self.archived = archived
        self.createdAt = createdAt
    }

    public var recordedCheckout: NativeShoppingCheckout? { checkouts.last { $0.state == .recorded } }
}
