import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeLifeBookTests {
    static let instant = Date(timeIntervalSince1970: 1_792_000_000)

    static func item(
        price: String? = "10.00", quantity: String = "2", discount: String? = nil, tax: String? = nil
    ) throws -> NativeShoppingItem {
        try NativeShoppingItem(
            name: "Synthetic apples", quantity: ExactDecimal(quantity), unit: "pieces",
            unitPrice: price.map { try Money($0, currency: .eur) },
            discount: discount.map { try Money($0, currency: .eur) }, taxPercent: tax.map { try ExactDecimal($0) })
    }

    static func checkout(state: NativeShoppingCheckout.State = .recorded) throws -> NativeShoppingCheckout {
        try NativeShoppingCheckout(
            operationID: UUID(), eventID: .init(), amount: Money("19.80", currency: .eur), unit: .init(),
            date: FinancialDate(year: 2026, month: 10, day: 10), estimate: Money("19.80", currency: .eur),
            state: state, createdAt: instant)
    }

    @Test func emptyBookAndAFullBookAreValid() throws {
        try NativeLifeBook.empty.validate()
        #expect(NativeLifeBook.empty.revision == 0)
        let saturday = try FinancialDate(year: 2026, month: 10, day: 10)
        let client = NativeBusinessClient(name: "Synthetic client")
        let book = NativeLifeBook(
            shoppingLists: [
                .init(
                    name: "Weekly shop", currency: .eur,
                    items: [try Self.item(discount: "2.00", tax: "10"), try Self.item(price: nil)],
                    checkouts: [try Self.checkout()], createdAt: Self.instant)
            ],
            weekendWindows: [
                .init(
                    name: "First weekend", dates: try .init(start: saturday, end: saturday.adding(days: 1)),
                    budget: try Money("50.00", currency: .eur))
            ],
            businesses: [
                .init(
                    name: "Synthetic studio", currency: .eur, clients: [client],
                    allocations: [
                        .init(
                            event: .init(), client: client.id, purpose: .income,
                            amount: try Money("120.00", currency: .eur), classification: .taxable, label: "=SUM(A1)")
                    ])
            ],
            plans: [
                .init(
                    name: "New bike", kind: .purchase, wishlist: .wanted, createdAt: Self.instant,
                    updatedAt: Self.instant),
                .init(
                    name: "Move flat", kind: .relocation, status: .onHold, createdAt: Self.instant,
                    updatedAt: Self.instant),
            ])
        try book.validate()
    }

    @Test func invalidContentIsRejected() throws {
        func rejects(_ change: (inout NativeLifeBook) throws -> Void) throws {
            var book = NativeLifeBook.empty
            book.shoppingLists = [.init(name: "List", currency: .eur, createdAt: Self.instant)]
            book.plans = [.init(name: "Plan", kind: .purchase, createdAt: Self.instant, updatedAt: Self.instant)]
            book.businesses = [.init(name: "Studio", currency: .eur)]
            try book.validate()
            try change(&book)
            #expect(throws: DomainValidationError.self) { try book.validate() }
        }
        try rejects { $0.shoppingLists[0].name = String(repeating: "a", count: 81) }
        try rejects { $0.shoppingLists[0].name = "  " }
        try rejects { $0.shoppingLists.append($0.shoppingLists[0]) }
        try rejects { $0.shoppingLists[0].items = [try Self.item(discount: "20.01")] }
        try rejects { $0.shoppingLists[0].items = [try Self.item(quantity: "0")] }
        try rejects { $0.shoppingLists[0].items = [try Self.item(tax: "100.5")] }
        try rejects { $0.shoppingLists[0].items = [try Self.item(price: "-1")] }
        try rejects {
            var item = try Self.item()
            item.unitPrice = try Money("1", currency: .usd)
            $0.shoppingLists[0].items = [item]
        }
        try rejects { $0.shoppingLists[0].checkouts = [try Self.checkout(state: .pending)] }
        try rejects { $0.shoppingLists[0].pendingCheckout = try Self.checkout(state: .recorded) }
        try rejects { $0.shoppingLists[0].checkouts = [try Self.checkout(), try Self.checkout()] }
        try rejects {
            $0.shoppingLists[0].checkouts = [try Self.checkout(state: .reversed(reason: " ", at: Self.instant))]
        }
        try rejects {
            $0.plans.append(
                .init(
                    name: "Trip", kind: .event, wishlist: .postponed, createdAt: Self.instant,
                    updatedAt: Self.instant))
        }
        try rejects { $0.plans[0].estimate = try Money("-1", currency: .eur) }
        try rejects { $0.plans[0].updatedAt = Self.instant.addingTimeInterval(-1) }
        try rejects {
            $0.businesses[0].allocations = [
                .init(event: .init(), purpose: .expense, amount: try Money("0", currency: .eur))
            ]
        }
        try rejects {
            $0.businesses[0].allocations = [
                .init(event: .init(), client: UUID(), purpose: .expense, amount: try Money("1", currency: .eur))
            ]
        }
        try rejects {
            $0.businesses[0].allocations = [
                .init(event: .init(), purpose: .expense, amount: try Money("1", currency: .usd))
            ]
        }
    }

    @Test func zeroPriceIsKnownAndAnUnknownPriceAllowsNoDiscountCheck() throws {
        var book = NativeLifeBook.empty
        book.shoppingLists = [
            .init(
                name: "List", currency: .eur,
                items: [try Self.item(price: "0"), try Self.item(price: nil, discount: "5")],
                createdAt: Self.instant)
        ]
        try book.validate()
        #expect(book.shoppingLists[0].items[0].unitPrice?.isZero == true)
        #expect(book.shoppingLists[0].items[1].unitPrice == nil)
    }

    @Test func restoreMovesReferencesAndDropsUnkeptOnes() throws {
        let fixture = try NativeEntryFixture()
        let event = try fixture.transfer()
        var ledger = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        ledger = try ledger.applying(fixture.command("life-restore", [.event(event)]), at: fixture.instant).book
        let rebuilt = try LedgerRestore.rebuild(ledger, destination: SpaceID())
        func mapped<Entity: DomainEntity>(_ id: EntityID<Entity>) throws -> EntityID<Entity> {
            try rebuilt.reference(for: ScopedReference(spaceID: fixture.space, id: id)).id
        }
        let component = try #require(event.components.first)
        let unit = fixture.sourceUnit.id
        let kept = try NativeShoppingCheckout(
            operationID: UUID(), eventID: event.id, amount: Money("12", currency: .eur), unit: unit,
            date: fixture.day, estimate: nil, state: .reversed(reason: "Duplicate", at: fixture.instant),
            createdAt: fixture.instant)
        let lost = try NativeShoppingCheckout(
            operationID: UUID(), eventID: .init(), amount: Money("12", currency: .eur), unit: unit,
            date: fixture.day, estimate: nil, state: .recorded, createdAt: fixture.instant)
        var item = try Self.item()
        item.category = .init()
        let book = NativeLifeBook(
            shoppingLists: [
                .init(
                    name: "List", currency: .eur, items: [item], pendingCheckout: nil, checkouts: [kept, lost],
                    createdAt: fixture.instant)
            ],
            weekendWindows: [
                .init(name: "Weekend", dates: try .init(start: fixture.day, end: fixture.day), category: .init())
            ],
            businesses: [
                .init(
                    name: "Studio", currency: .eur,
                    allocations: [
                        .init(
                            event: event.id, component: component.id, purpose: .income,
                            amount: try Money("10", currency: .eur)),
                        .init(event: .init(), purpose: .income, amount: try Money("10", currency: .eur)),
                    ])
            ],
            plans: [
                .init(
                    name: "Bike", kind: .purchase, wishlist: .bought(event: event.id), createdAt: fixture.instant,
                    updatedAt: fixture.instant),
                .init(
                    name: "Lamp", kind: .purchase, category: .init(), wishlist: .bought(event: .init()),
                    createdAt: fixture.instant, updatedAt: fixture.instant),
            ],
            revision: 7)
        try book.validate()
        let restored = try book.restoring(from: fixture.space, using: rebuilt)
        try restored.validate()
        #expect(restored.revision == 0)
        let list = try #require(restored.shoppingLists.first)
        #expect(list.items.first?.category == nil)
        #expect(list.checkouts.count == 1)
        #expect(list.checkouts.first?.eventID == (try mapped(event.id)))
        #expect(list.checkouts.first?.unit == (try mapped(unit)))
        #expect(list.checkouts.first?.state == .reversed(reason: "Duplicate", at: fixture.instant))
        #expect(restored.weekendWindows.first?.category == nil)
        let allocations = try #require(restored.businesses.first?.allocations)
        #expect(allocations.count == 1)
        #expect(allocations.first?.event == (try mapped(event.id)))
        #expect(allocations.first?.component == (try mapped(component.id)))
        #expect(restored.plans[0].wishlist == .bought(event: try mapped(event.id)))
        #expect(restored.plans[1].wishlist == .wanted)
        #expect(restored.plans[1].category == nil)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try book.restoring(from: rebuilt.book.spaceID, using: rebuilt)
        }
    }
}
