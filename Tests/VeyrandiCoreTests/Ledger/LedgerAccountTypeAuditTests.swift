import Foundation
import Testing
import VeyrandiCore

@Suite("Historical account type audit regressions")
struct LedgerAccountTypeAuditTests {
    @Test("An anchored account cannot change its economic type")
    func anchoredAccountTypeIsStable() throws {
        let fixture = try LedgerFixture()
        let day = try FinancialDate(year: 2026, month: 10, day: 3)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur), date: day)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit], openings: [opening])
        let replacement = try Account(
            id: fixture.account.id, metadata: fixture.metadata, name: "Updated", type: .credit)
        let command = try edit(replacement, fixture: fixture)
        #expect(throws: DomainValidationError.invalidState("historical account type")) {
            try book.applying(command, at: Date(timeIntervalSince1970: 100))
        }
        #expect(book.accounts == [fixture.account])
    }

    @Test("A unit without history can change account type")
    func unusedAccountCanChangeType() throws {
        let fixture = try LedgerFixture()
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit])
        let replacement = try Account(
            id: fixture.account.id, metadata: fixture.metadata, name: "Updated", type: .credit)
        let application = try book.applying(edit(replacement, fixture: fixture), at: Date(timeIntervalSince1970: 100))
        #expect(application.book.accounts.first?.type == .credit)
    }

    private func edit(_ account: Account, fixture: LedgerFixture) throws -> LedgerCommand {
        try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "synthetic-account-edit",
                expectedRevisions: [
                    .init(target: .account(fixture.unit.account), revision: fixture.metadata.revision)
                ]),
            operations: [.account(account)], authorDeviceID: UUID())
    }

    @Test("Historical ownership cannot bypass the type guard", arguments: [false, true])
    func historicalUnitCannotBeReparented(includeTypeEdit: Bool) throws {
        let fixture = try LedgerExecutionFixture()
        let other = try Account(metadata: fixture.ledger.metadata, name: "Other", type: .bank)
        let moved = try AccountUnit(
            id: fixture.ledger.unit.id, metadata: fixture.ledger.metadata,
            account: .init(spaceID: fixture.book.spaceID, id: other.id), currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts + [other],
            units: fixture.book.units, openings: fixture.book.openings)
        let replacement = try Account(
            id: fixture.ledger.account.id, metadata: fixture.ledger.metadata, name: "Updated", type: .credit)
        var operations: [LedgerCommandOperation] = [.unit(moved)]
        var expected = [ExpectedLedgerRevision(target: .unit(fixture.opening.accountUnit), revision: .initial)]
        if includeTypeEdit {
            operations.append(.account(replacement))
            expected.append(.init(target: .account(fixture.ledger.unit.account), revision: .initial))
        }
        let command = try LedgerCommand(
            identity: CommandIdentity(payloadDigest: "reparent-history", expectedRevisions: expected),
            operations: operations, authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("historical unit account")) {
            try book.applying(command, at: fixture.instant)
        }
        #expect(book.units == fixture.book.units)
    }

    @Test("Corrected movements retain pre-command unit ownership protection")
    func correctedMovementCannotReleaseHistoricalOwnership() throws {
        let fixture = try LedgerExecutionFixture()
        let other = try Account(metadata: fixture.ledger.metadata, name: "Other", type: .bank)
        let destination = try Account(metadata: fixture.ledger.metadata, name: "Destination", type: .cash)
        let otherUnit = try AccountUnit(
            metadata: fixture.ledger.metadata, account: .init(spaceID: fixture.book.spaceID, id: other.id),
            currency: .eur)
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let movement = try AccountMovement(
            id: event.movements[0].id, metadata: fixture.ledger.metadata,
            component: event.movements[0].component, unit: otherUnit, amount: event.movements[0].amount)
        let corrected = try LedgerEvent(
            id: event.id, metadata: fixture.ledger.metadata, dates: event.dates,
            content: .init(components: event.components, movements: [movement]))
        let moved = try AccountUnit(
            id: fixture.ledger.unit.id, metadata: fixture.ledger.metadata,
            account: .init(spaceID: fixture.book.spaceID, id: destination.id), currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts + [other, destination],
            units: fixture.book.units + [otherUnit], events: [event])
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "correct-then-reparent",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: book.spaceID, id: event.id)), revision: .initial),
                    .init(target: .unit(fixture.opening.accountUnit), revision: .initial),
                ]), operations: [.event(corrected), .unit(moved)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("historical unit account")) {
            try book.applying(command, at: fixture.instant)
        }
    }

    @Test("Unused unit ownership remains editable")
    func unusedUnitCanBeReparented() throws {
        let fixture = try LedgerFixture()
        let other = try Account(metadata: fixture.metadata, name: "Other", type: .bank)
        let moved = try AccountUnit(
            id: fixture.unit.id, metadata: fixture.metadata,
            account: .init(spaceID: fixture.metadata.spaceID, id: other.id), currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account, other], units: [fixture.unit])
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "reparent-unused",
                expectedRevisions: [
                    .init(target: .unit(.init(spaceID: book.spaceID, id: moved.id)), revision: .initial)
                ]), operations: [.unit(moved)], authorDeviceID: UUID())
        let application = try book.applying(command, at: Date(timeIntervalSince1970: 100))
        #expect(application.book.units.first?.account == moved.account)
    }
}

/// A unit keeps its currency and an opening keeps its unit once they have history (F48, F70).
extension LedgerAccountTypeAuditTests {
    private struct HistoryScenario {
        let fixture: LedgerExecutionFixture
        let event: LedgerEvent
        let book: LedgerBook
        let usdUnit: AccountUnit

        init() throws {
            fixture = try LedgerExecutionFixture()
            event = try fixture.ledger.expense("20", date: fixture.day)
            book = try LedgerBook(
                spaceID: fixture.book.spaceID, accounts: fixture.book.accounts, units: fixture.book.units,
                openings: fixture.book.openings, events: [event])
            usdUnit = try AccountUnit(
                id: fixture.ledger.unit.id, metadata: fixture.ledger.metadata, account: fixture.ledger.unit.account,
                currency: .usd)
        }

        var usdOpening: AccountOpening {
            get throws {
                try AccountOpening(
                    id: fixture.opening.id, metadata: fixture.ledger.metadata, unit: usdUnit,
                    amount: Money("100", currency: .usd), date: fixture.day)
            }
        }

        var usdEvent: LedgerEvent {
            get throws {
                let component = try EventComponent(
                    id: event.components[0].id, metadata: fixture.ledger.metadata, purpose: .expense,
                    amount: Money("20", currency: .usd))
                let movement = try AccountMovement(
                    id: event.movements[0].id, metadata: fixture.ledger.metadata,
                    component: event.movements[0].component, unit: usdUnit, amount: Money("-20", currency: .usd))
                return try LedgerEvent(
                    id: event.id, metadata: fixture.ledger.metadata, dates: event.dates,
                    content: .init(components: [component], movements: [movement]))
            }
        }

        func command(_ label: String, _ operations: [LedgerCommandOperation]) throws -> LedgerCommand {
            let space = book.spaceID
            let targets: [LedgerEntityReference] = [
                .unit(.init(spaceID: space, id: usdUnit.id)), .opening(.init(spaceID: space, id: fixture.opening.id)),
                .event(.init(spaceID: space, id: event.id)),
            ]
            return try LedgerCommand(
                identity: CommandIdentity(
                    payloadDigest: label,
                    expectedRevisions: targets.filter { target in
                        operations.contains { $0.matches(target) }
                    }.map { .init(target: $0, revision: .initial) }),
                operations: operations, authorDeviceID: UUID())
        }
    }

    @Test("A unit with history cannot change currency even when its opening and events change with it")
    func historicalUnitCurrency() throws {
        let scenario = try HistoryScenario()
        let command = try scenario.command(
            "currency-rewrite", [.unit(scenario.usdUnit), .opening(scenario.usdOpening), .event(scenario.usdEvent)])
        #expect(throws: DomainValidationError.invalidState("historical unit currency")) {
            try scenario.book.applying(command, at: scenario.fixture.instant)
        }
        #expect(scenario.book.units == scenario.fixture.book.units)
    }

    @Test("A unit without history can change currency")
    func unusedUnitCurrency() throws {
        let fixture = try LedgerFixture()
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit])
        let usd = try AccountUnit(
            id: fixture.unit.id, metadata: fixture.metadata, account: fixture.unit.account, currency: .usd)
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "currency-unused",
                expectedRevisions: [
                    .init(target: .unit(.init(spaceID: book.spaceID, id: usd.id)), revision: .initial)
                ]),
            operations: [.unit(usd)], authorDeviceID: UUID())
        let application = try book.applying(command, at: Date(timeIntervalSince1970: 100))
        #expect(application.book.units.first?.currency == .usd)
    }

    @Test("An existing opening cannot move to another unit")
    func historicalOpeningUnit() throws {
        let fixture = try LedgerExecutionFixture()
        let otherAccount = try Account(metadata: fixture.ledger.metadata, name: "Other", type: .bank)
        let other = try AccountUnit(
            metadata: fixture.ledger.metadata, account: .init(spaceID: fixture.book.spaceID, id: otherAccount.id),
            currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts + [otherAccount],
            units: fixture.book.units + [other], openings: fixture.book.openings)
        let moved = try AccountOpening(
            id: fixture.opening.id, metadata: fixture.ledger.metadata, unit: other,
            amount: Money("100", currency: .eur), date: fixture.day)
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "move-opening",
                expectedRevisions: [
                    .init(target: .opening(.init(spaceID: book.spaceID, id: moved.id)), revision: .initial)
                ]), operations: [.opening(moved)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("historical opening unit")) {
            try book.applying(command, at: fixture.instant)
        }
    }

    @Test(
        "Pre-command history reports the history error in both operation orders",
        arguments: [false, true])
    func currencyErrorIsIndependentOfOrder(openingFirst: Bool) throws {
        let fixture = try LedgerExecutionFixture()
        let usd = try AccountUnit(
            id: fixture.ledger.unit.id, metadata: fixture.ledger.metadata, account: fixture.ledger.unit.account,
            currency: .usd)
        let opening = try AccountOpening(
            id: fixture.opening.id, metadata: fixture.ledger.metadata, unit: usd,
            amount: Money("100", currency: .usd), date: fixture.day)
        let operations: [LedgerCommandOperation] =
            openingFirst ? [.opening(opening), .unit(usd)] : [.unit(usd), .opening(opening)]
        let space = fixture.book.spaceID
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "order",
                expectedRevisions: [
                    .init(target: .unit(.init(spaceID: space, id: usd.id)), revision: .initial),
                    .init(target: .opening(.init(spaceID: space, id: opening.id)), revision: .initial),
                ]), operations: operations, authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("historical unit currency")) {
            try fixture.book.applying(command, at: fixture.instant)
        }
    }

    @Test("Moving the movement away in an earlier operation does not release the unit")
    func movedMovementKeepsPreCommandProtection() throws {
        let fixture = try LedgerExecutionFixture()
        let otherAccount = try Account(metadata: fixture.ledger.metadata, name: "Other", type: .bank)
        let other = try AccountUnit(
            metadata: fixture.ledger.metadata, account: .init(spaceID: fixture.book.spaceID, id: otherAccount.id),
            currency: .eur)
        let event = try fixture.ledger.expense("20", date: fixture.day)
        let book = try LedgerBook(
            spaceID: fixture.book.spaceID, accounts: fixture.book.accounts + [otherAccount],
            units: fixture.book.units + [other], events: [event])
        let movement = try AccountMovement(
            id: event.movements[0].id, metadata: fixture.ledger.metadata, component: event.movements[0].component,
            unit: other, amount: event.movements[0].amount)
        let moved = try LedgerEvent(
            id: event.id, metadata: fixture.ledger.metadata, dates: event.dates,
            content: .init(components: event.components, movements: [movement]))
        let usd = try AccountUnit(
            id: fixture.ledger.unit.id, metadata: fixture.ledger.metadata, account: fixture.ledger.unit.account,
            currency: .usd)
        let space = book.spaceID
        let command = try LedgerCommand(
            identity: CommandIdentity(
                payloadDigest: "move-then-currency",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: space, id: event.id)), revision: .initial),
                    .init(target: .unit(.init(spaceID: space, id: usd.id)), revision: .initial),
                ]), operations: [.event(moved), .unit(usd)], authorDeviceID: UUID())
        #expect(throws: DomainValidationError.invalidState("historical unit currency")) {
            try book.applying(command, at: fixture.instant)
        }
    }
}

extension LedgerCommandOperation {
    fileprivate func matches(_ target: LedgerEntityReference) -> Bool {
        switch (self, target) {
        case (.unit(let value), .unit(let reference)): value.id == reference.id
        case (.opening(let value), .opening(let reference)): value.id == reference.id
        case (.event(let value), .event(let reference)): value.id == reference.id
        default: false
        }
    }
}
