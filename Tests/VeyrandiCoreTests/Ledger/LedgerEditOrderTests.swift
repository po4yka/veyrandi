import Foundation
import Testing
import VeyrandiCore

/// List order and book equality depend on creation order, not on edit history (F64).
@Suite("Ledger edit order")
struct LedgerEditOrderTests {
    let ledger: LedgerFixture
    let day: FinancialDate
    let instant = Date(timeIntervalSince1970: 100)
    let accounts: [Account]
    let units: [AccountUnit]
    let openings: [AccountOpening]
    let events: [LedgerEvent]
    let categories: [VeyrandiCore.Category]
    let counterparties: [Counterparty]
    let created: LedgerBook

    init() throws {
        let ledger = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let metadata = ledger.metadata
        let space = metadata.spaceID
        let second = try Account(metadata: metadata, name: "Second", type: .bank)
        let units = [
            ledger.unit,
            try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: second.id), currency: .eur),
        ]
        let openings = try zip(units, ["100", "50"]).map { unit, amount in
            try AccountOpening(metadata: metadata, unit: unit, amount: Money(amount, currency: .eur), date: day)
        }
        let events = try ["20", "5"].map { try ledger.expense($0, date: day) }
        let categories = try ["First", "Second"].map {
            try VeyrandiCore.Category(
                metadata: metadata, name: $0,
                color: .housing)
        }
        let counterparties = try ["First", "Second"].map { try Counterparty(metadata: metadata, name: $0) }
        let accounts = [ledger.account, second]
        let operations: [LedgerCommandOperation] =
            accounts.map { .account($0) } + units.map { .unit($0) } + openings.map { .opening($0) }
            + events.map { .event($0) } + categories.map { .category($0) } + counterparties.map { .counterparty($0) }
        self.ledger = ledger
        self.day = day
        self.accounts = accounts
        self.units = units
        self.openings = openings
        self.events = events
        self.categories = categories
        self.counterparties = counterparties
        created = try LedgerBook(spaceID: space).applying(
            LedgerCommand(
                identity: CommandIdentity(payloadDigest: "create"), operations: operations, authorDeviceID: UUID()),
            at: instant
        ).book
    }

    private typealias Update = (LedgerEntityReference, LedgerCommandOperation)

    private func edit(_ book: LedgerBook, _ label: String, _ updates: [Update]) throws -> LedgerBook {
        try book.applying(
            LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: label,
                    expectedRevisions: updates.map { .init(target: $0.0, revision: .initial) }),
                operations: updates.map(\.1), authorDeviceID: UUID()),
            at: instant.addingTimeInterval(1)
        ).book
    }

    private func replacement(of event: LedgerEvent, amount: String) throws -> LedgerEvent {
        try LedgerEvent(
            id: event.id, metadata: event.metadata, dates: event.dates,
            content: ledger.expense(amount, date: day).content)
    }

    @Test("Editing the first record of each kind keeps list order")
    func editKeepsOrder() throws {
        let space = ledger.metadata.spaceID
        let account = try Account(id: accounts[0].id, metadata: accounts[0].metadata, name: "Renamed", type: .cash)
        let unit = try AccountUnit(
            id: units[0].id, metadata: units[0].metadata, account: units[0].account, currency: .eur)
        let opening = try AccountOpening(
            id: openings[0].id, metadata: openings[0].metadata, unit: units[0],
            amount: Money("120", currency: .eur), date: day)
        let category = try Category(
            id: categories[0].id, metadata: categories[0].metadata, name: "Renamed",
            color: .housing)
        let counterparty = try Counterparty(
            id: counterparties[0].id, metadata: counterparties[0].metadata, name: "Renamed")
        let edited = try edit(
            created, "edit-first",
            [
                (.account(.init(spaceID: space, id: account.id)), .account(account)),
                (.unit(.init(spaceID: space, id: unit.id)), .unit(unit)),
                (.opening(.init(spaceID: space, id: opening.id)), .opening(opening)),
                (.event(.init(spaceID: space, id: events[0].id)), .event(replacement(of: events[0], amount: "15"))),
                (.category(.init(spaceID: space, id: category.id)), .category(category)),
                (.counterparty(.init(spaceID: space, id: counterparty.id)), .counterparty(counterparty)),
            ])
        #expect(edited.accounts.map(\.id) == accounts.map(\.id))
        #expect(edited.units.map(\.id) == units.map(\.id))
        #expect(edited.openings.map(\.id) == openings.map(\.id))
        #expect(edited.events.map(\.id) == events.map(\.id))
        #expect(edited.catalog.categories.map(\.id) == categories.map(\.id))
        #expect(edited.catalog.counterparties.map(\.id) == counterparties.map(\.id))
        #expect(edited.accounts[0].name == "Renamed")
        #expect(edited.catalog.counterparties[0].name == "Renamed")
        let balances = try edited.balances(asOf: day)
        #expect(balances.map(\.unit.id) == units.map(\.id))
    }

    @Test("Trash and restore keep event positions")
    func trashKeepsPositions() throws {
        let space = ledger.metadata.spaceID
        let target = LedgerEntityReference.event(.init(spaceID: space, id: events[0].id))
        let removed = try edit(created, "trash-first", [(target, .trashEvents([events[0].id]))])
        #expect(removed.events.map(\.id) == events.map(\.id))
        let group = try #require(removed.trash.first).group.id
        let restore = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "restore-first", expectedRevisions: [.init(target: target, revision: Revision(1))]),
            operations: [.restore(group)], authorDeviceID: UUID())
        let restored = try removed.applying(restore, at: instant.addingTimeInterval(2)).book
        #expect(restored.events.map(\.id) == events.map(\.id))
    }

    @Test("The order of two independent edits does not change the book lists")
    func editOrderDoesNotMatter() throws {
        let space = ledger.metadata.spaceID
        let replacements = try events.map { try replacement(of: $0, amount: "7") }
        func step(_ book: LedgerBook, _ index: Int) throws -> LedgerBook {
            let target = LedgerEntityReference.event(.init(spaceID: space, id: events[index].id))
            return try edit(book, "edit-\(index)", [(target, .event(replacements[index]))])
        }
        let forward = try step(step(created, 0), 1)
        let backward = try step(step(created, 1), 0)
        #expect(forward.events == backward.events)
        #expect(forward.events.map(\.id) == events.map(\.id))
    }
}
