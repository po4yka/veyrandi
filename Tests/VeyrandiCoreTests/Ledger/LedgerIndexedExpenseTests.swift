import Foundation
import Testing

@testable import VeyrandiCore

struct LedgerIndexedExpenseTests {
    private let fixture: LedgerExecutionFixture
    private var space: SpaceID { fixture.book.spaceID }
    private var ledger: LedgerFixture { fixture.ledger }

    init() throws { fixture = try LedgerExecutionFixture() }

    private func command(_ event: LedgerEvent, replacing old: LedgerEvent? = nil) throws -> LedgerCommand {
        let expected: [ExpectedLedgerRevision] =
            old.map {
                [.init(target: .event(.init(spaceID: space, id: $0.id)), revision: $0.metadata.revision)]
            } ?? []
        return try LedgerCommand(
            identity: .init(payloadDigest: UUID().uuidString, expectedRevisions: expected),
            operations: [.event(event)], authorDeviceID: UUID(), detailedHistory: true)
    }

    private func compare(_ book: LedgerBook, _ command: LedgerCommand) throws -> LedgerBook {
        let actual = try book.applying(command, at: fixture.instant)
        let full = try book.applying(command, at: fixture.instant, validateCompleteBook: true)
        #expect(actual == full)
        #expect(actual.book.accepted(command))
        let retry = try actual.book.applying(command, at: fixture.instant.addingTimeInterval(1))
        #expect(retry.replayed && retry.result == full.result && retry.book == full.book)
        return actual.book
    }

    private func reschedule(_ event: LedgerEvent, by days: Int) throws -> LedgerEvent {
        try .init(
            id: event.id, metadata: event.metadata,
            dates: .init(financialDate: fixture.day.adding(days: days), recordedAt: fixture.instant),
            content: event.content)
    }

    @Test func changesAcrossTwoPagesPreserveEarlierReadsAndRecentOrder() throws {
        let events = try (0..<128).map { try ledger.expense(String($0 + 1), date: fixture.day) }
        let base = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: events)
        let added = try ledger.expense("129", date: fixture.day)
        let appended = try compare(base, command(added))
        let extended = try compare(appended, command(ledger.expense("130", date: fixture.day)))
        let last = extended.eventRows[127]
        let first = extended.eventRows[128]
        let future = try compare(extended, command(reschedule(last, by: 1), replacing: last))
        let past = try compare(future, command(reschedule(first, by: -1), replacing: first))
        let moved = try compare(past, command(reschedule(past.eventRows[129], by: 0), replacing: past.eventRows[129]))
        #expect(base.events == events && appended.events.count == 129)
        #expect(extended.eventRows[127] == last && extended.eventRows[128] == first)
        #expect(moved.eventRows[127].id == last.id && moved.eventRows[128].id == first.id)
        #expect(moved.revisions.last?.detailedChange != nil)
        let tied = events.dropLast().map(\.id).sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }
        let current = [moved.events[129].id] + tied + [first.id]
        #expect(moved.recentEvents(asOf: fixture.day).map(\.id) == current)
        #expect(try moved.recentEvents(asOf: fixture.day.adding(days: 1)).map(\.id) == [last.id] + current)
        #expect(try moved.recentEvents(asOf: fixture.day.adding(days: -2)).map(\.id).isEmpty)
        let period = try FinancialDateRange(start: fixture.day, end: fixture.day)
        #expect(moved.events(in: period).map(\.id) == Array(current.dropLast()))
        #expect(try moved.eventDates == fixture.day.adding(days: -1)...fixture.day.adding(days: 1))
        #expect(try LedgerBook(spaceID: space).eventDates == nil)
    }

    @Test func changingTheLastExpenseAccountKeepsItsZeroOpening() throws {
        let account = try Account(metadata: ledger.metadata, name: "Other account", type: .bank)
        let unit = try AccountUnit(
            metadata: ledger.metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: ledger.metadata, unit: ledger.unit, amount: Money("0", currency: .eur), date: fixture.day)
        let original = try ledger.expense("15", date: fixture.day)
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account, account], units: [ledger.unit, unit],
            openings: [opening], events: [original])
        let amount = try Money("22", currency: .eur)
        let part = try EventComponent(
            id: original.components[0].id, metadata: ledger.metadata, purpose: .expense, amount: amount)
        let movement = try AccountMovement(
            id: original.movements[0].id, metadata: ledger.metadata, component: original.movements[0].component,
            unit: unit, amount: amount.negated())
        let moved = try LedgerEvent(
            id: original.id, metadata: original.metadata, dates: original.dates,
            content: .init(components: [part], movements: [movement]))
        let updated = try compare(book, command(moved, replacing: original))
        #expect(try updated.balance(for: opening.accountUnit, asOf: fixture.day).basis == .anchored(opening.amount))
    }

    @Test func aSplitCanMoveOnlyAfterItsOldAssignmentIsRemoved() throws {
        let category = try VeyrandiCore.Category(metadata: ledger.metadata, name: "Meals", color: .groceries)
        let original = try ledger.expense("3", date: fixture.day)
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: [original],
            catalog: .init(categories: [category]))
        let splitID = EntityID<ClassificationSplit>()
        func classified(_ event: LedgerEvent) throws -> LedgerEvent {
            let split = try ClassificationSplit(
                id: splitID, metadata: ledger.metadata, component: event.movements[0].component,
                amount: event.components[0].amount, category: .init(spaceID: space, id: category.id))
            return try .init(
                id: event.id, metadata: event.metadata, dates: event.dates,
                content: .init(components: event.components, movements: event.movements, classifications: [split]))
        }
        let added = try ledger.expense("4", date: fixture.day)
        let accepted = try compare(book, command(classified(added)))
        let duplicate = try command(classified(original), replacing: original)
        for full in [false, true] {
            #expect(throws: DomainValidationError.duplicateIdentity) {
                try accepted.applying(duplicate, at: fixture.instant, validateCompleteBook: full)
            }
        }
        let released = try compare(accepted, command(added, replacing: accepted.events[1]))
        let moved = try compare(released, duplicate)
        #expect(moved.events[0].content.classifications.first?.id == splitID)
        #expect(moved.events[1].content.classifications.isEmpty)
    }

    @Test func aLinkedPurchaseCannotMoveAfterItsRefund() throws {
        let purchase = try ledger.expense("10", date: fixture.day)
        let amount = try Money("2", currency: .eur)
        let part = try EventComponent(metadata: ledger.metadata, purpose: .refund, amount: amount)
        let movement = try AccountMovement(
            metadata: ledger.metadata, component: .init(spaceID: space, id: part.id), unit: ledger.unit, amount: amount)
        let allocation = try RefundAllocation(
            refund: movement.component, purchase: purchase.movements[0].component, amount: amount,
            coverageBasis: .init(purchaseMoney: amount))
        let link = try RefundLink(metadata: ledger.metadata, allocation: allocation, received: amount)
        let refund = try LedgerEvent(
            metadata: ledger.metadata, dates: purchase.dates,
            content: .init(components: [part], movements: [movement], annotations: .init(refundLinks: [link])))
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: [purchase, refund])
        let edit = try command(reschedule(purchase, by: 1), replacing: purchase)
        for full in [false, true] {
            #expect(throws: DomainValidationError.invalidValue("refund date")) {
                try book.applying(edit, at: fixture.instant, validateCompleteBook: full)
            }
        }
        #expect(book.refunds(of: purchase.id, component: purchase.components[0].id, earlier: [refund.id]) == [refund])
        #expect(!book.accepted(edit))
    }
}

extension LedgerIndexedExpenseTests {
    @Test func backdatedOverflowReportsTheFirstChronologicalError() throws {
        let zeros = String(repeating: "0", count: 127)
        let first = try ledger.expense("9" + zeros, date: fixture.day)
        let last = try ledger.expense("1" + String(repeating: "0", count: 90), date: fixture.day.adding(days: 2))
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: [first, last])
        let insert = try command(ledger.expense("1" + zeros, date: fixture.day.adding(days: 1)))
        for full in [false, true] {
            #expect(throws: DomainValidationError.outOfRange("decimal")) {
                try book.applying(insert, at: fixture.instant, validateCompleteBook: full)
            }
        }
    }

    @Test func backdatedExpenseChecksEveryIntermediateTotalBeforeCommit() throws {
        let day = try fixture.day.adding(days: 1)
        let cents = try ["0.01", "0.99"].map { try ledger.expense($0, date: day) }
        let opening = try AccountOpening(
            metadata: ledger.metadata, unit: ledger.unit, amount: Money("0", currency: .eur), date: fixture.day)
        let initial = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], openings: [opening], events: cents)
        let large = try ledger.expense("1000000000000000000000000000000000000", date: fixture.day)
        let insert = try command(large)
        let accepted = try compare(initial, command(reschedule(large, by: 2)))
        let saved = try #require(accepted.event(id: large.id))
        let edit = try command(large, replacing: saved)
        for full in [false, true] {
            #expect(throws: DomainValidationError.precisionLoss) {
                try initial.applying(insert, at: fixture.instant, validateCompleteBook: full)
            }
            #expect(throws: DomainValidationError.precisionLoss) {
                try accepted.applying(edit, at: fixture.instant, validateCompleteBook: full)
            }
        }
        let reopened = try LedgerBook(
            spaceID: space, generation: accepted.generation, accounts: accepted.accounts, units: accepted.units,
            openings: accepted.openings, events: accepted.events, execution: accepted.execution)
        #expect(reopened == accepted)
        let ending = try reopened.balance(for: opening.accountUnit, asOf: day.adding(days: 1))
        #expect(ending.basis == .anchored(try Money("-1000000000000000000000000000000000001", currency: .eur)))
        let moved = try compare(reopened, command(reschedule(cents[0], by: 0), replacing: cents[0]))
        let earlier = try moved.balance(for: opening.accountUnit, asOf: fixture.day)
        #expect(earlier.basis == .anchored(try Money("-0.01", currency: .eur)))
    }

    @Test func mixedBookUsesIndexedWritesAndMatchesIndependentDailyBalances() throws {
        let end = try fixture.day.adding(days: 27)
        let budget = try Budget(
            metadata: ledger.metadata, definition: .init(name: "Food", mode: .expenseLimit, currency: .eur))
        let plan = try BudgetPlan.make(
            budget: budget,
            schedule: .init(
                anchor: fixture.day, cycle: .weeks(2), horizon: .init(start: fixture.day, end: end),
                limit: Money("150", currency: .eur), rollover: .init()))
        let debt = try Debt(
            metadata: ledger.metadata,
            definition: .init(name: "Loan", direction: .owed, principal: Money("200", currency: .eur)))
        let borrowing = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let initial = try ledger.expense("23", date: fixture.day.adding(days: 4))
        let base = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], openings: [fixture.opening],
            events: [initial, ledger.expense("2", date: fixture.day), ledger.expense("5", date: fixture.day)],
            planning: .init(budgets: [plan]), capital: .init(debts: [borrowing]))
        let inserted = try ledger.expense("86", date: fixture.day.adding(days: 2))
        let append = try command(inserted)
        #expect(try base.applyingLocalExpense(append, at: fixture.instant) != nil)
        let appended = try compare(base, append)
        let saved = try #require(appended.event(id: inserted.id))
        let edit = try command(reschedule(saved, by: 0), replacing: saved)
        #expect(try appended.applyingLocalExpense(edit, at: fixture.instant) != nil)
        let corrected = try compare(appended, edit)
        let moved = try compare(corrected, command(reschedule(initial, by: -1), replacing: initial))
        for history in [base, appended, corrected, moved] {
            for offset in -1...5 {
                let day = try fixture.day.adding(days: offset)
                let independent = try LedgerBalance.asOf(day, opening: fixture.opening, events: history.events)
                #expect(try history.balance(for: fixture.opening.accountUnit, asOf: day).basis == independent)
                #expect(try history.balances(asOf: day).map(\.basis) == [independent])
            }
        }
    }

    @Test func distributionCashCannotBypassTheReviewedCorrectionRule() throws {
        let event = try ledger.expense("3", date: fixture.day)
        let asset = try Asset(
            metadata: ledger.metadata,
            definition: .init(name: "Fund", kind: .fund, unitName: "Unit", quantityPrecision: 2))
        let action = try CorporateAction(
            metadata: ledger.metadata, asset: .init(spaceID: space, id: asset.id), date: fixture.day,
            kind: .positionDistribution(
                position: .init(spaceID: space, id: .init()), amount: event.components[0].amount,
                cashEvent: .init(spaceID: space, id: event.id)))
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: [event],
            capital: .init(assets: [InvestmentAsset(asset: asset, actions: [action])]))
        let edit = try command(reschedule(event, by: 1), replacing: event)
        #expect(try book.applyingLocalExpense(edit, at: fixture.instant) == nil)
        for full in [false, true] {
            #expect(throws: DomainValidationError.invalidState("distribution cash requires reviewed command")) {
                try book.applying(edit, at: fixture.instant, validateCompleteBook: full)
            }
        }
    }
}

extension LedgerIndexedExpenseTests {
    @Test func metadataReadsRequireTheOriginalSpaceAndTrackCorrections() throws {
        let expense = try ledger.expense("8", date: fixture.day)
        let book = try LedgerBook(
            spaceID: space, accounts: [ledger.account], units: [ledger.unit], events: [expense])
        let other = SpaceID()
        let event = LedgerEntityReference.event(.init(spaceID: space, id: expense.id))
        let account = LedgerEntityReference.account(.init(spaceID: space, id: ledger.account.id))
        #expect(book.metadata(for: .event(.init(spaceID: other, id: expense.id))) == nil)
        #expect(book.metadata(for: .account(.init(spaceID: other, id: ledger.account.id))) == nil)
        #expect(book.metadata(for: event) == expense.metadata)
        #expect(book.metadata(for: account) == ledger.account.metadata)
        let saved = try compare(book, command(reschedule(expense, by: 1), replacing: expense))
        let expectedRevision = try expense.metadata.revision.advanced()
        #expect(saved.metadata(for: event)?.revision == expectedRevision)
        #expect(saved.metadata(for: account) == ledger.account.metadata)
        #expect(book.metadata(for: event) == expense.metadata)
    }
}
