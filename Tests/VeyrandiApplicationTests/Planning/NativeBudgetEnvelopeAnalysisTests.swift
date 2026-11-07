import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeBudgetEnvelopeAnalysisTests {
    @Test func figuresUseCapacityAfterMovesAndExactSpending() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan { [try fixture.move($0, from: fixture.groceries, to: fixture.eatingOut, "5")] }
        let read = try fixture.read(fixture.book([plan]))
        let figures = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: fixture.september(plan), read: read, cutoff: fixture.today)
        #expect(figures.map(\.name) == ["Groceries", "Eating out", "Transport"])
        #expect(figures.map(\.limit) == [try fixture.eur("250"), try fixture.eur("120"), try fixture.eur("30")])
        #expect(figures.map(\.capacity) == [try fixture.eur("245"), try fixture.eur("125"), try fixture.eur("30")])
        #expect(figures.map(\.spent) == [try fixture.eur("243.10"), try fixture.eur("168.40"), try fixture.eur("0")])
        #expect(
            figures.map(\.remaining) == [try fixture.eur("1.90"), try fixture.eur("-43.40"), try fixture.eur("30")])
        #expect(figures.map(\.isOver) == [false, true, false])
    }

    @Test func spendingOutsideThePeriodOrAfterTheCutoffDoesNotCount() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let events =
            try fixture.spending() + [
                try fixture.event("50", fixture.groceries, 10, 2), try fixture.event("7", fixture.groceries, 9, 28),
            ]
        let read = try fixture.read(fixture.book([plan], events: events))
        let figures = try NativeBudgetEnvelopeAnalysis.envelopes(
            plan, period: fixture.september(plan), read: read, cutoff: fixture.today)
        #expect(figures.first?.spent == (try fixture.eur("243.10")))
    }

    @Test func aPlanThatTheReadDoesNotHoldIsAConflict() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan()
        let read = try fixture.read(fixture.book([]))
        #expect(throws: DomainValidationError.conflict) {
            try NativeBudgetEnvelopeAnalysis.envelopes(
                plan, period: fixture.september(plan), read: read, cutoff: fixture.today)
        }
        #expect(NativeBudgetEnvelopeAnalysis.currentPeriod(plan, today: fixture.today) == (try fixture.september(plan)))
    }

    @Test func availableCategoriesAreActiveExpenseCategoriesByName() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let read = try fixture.read(fixture.book([]))
        let options = NativeBudgetEnvelopeCategories.available(read: read, excluding: [fixture.groceries.id])
        #expect(options.map(\.name) == ["Coffee", "Eating out", "Transport"])
        #expect(options.map(\.id) == [fixture.coffee.id, fixture.eatingOut.id, fixture.transport.id])
    }

    @Test func aParentAndItsChildCannotBothBeEnvelopes() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let bakery = try VeyrandiCore.Category(
            metadata: fixture.metadata, name: "Bakery",
            parent: .init(
                spaceID: fixture.space,
                id: fixture.groceries.id), color: .housing)
        let start = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: fixture.eur("1000"), date: fixture.day(8, 1))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit], openings: [start],
            catalog: .init(categories: fixture.categories + [bakery]))
        let read = try fixture.read(book)
        let options = { (used: Set<EntityID<VeyrandiCore.Category>>) in
            NativeBudgetEnvelopeCategories.available(read: read, excluding: used).map(\.name)
        }
        #expect(options([fixture.groceries.id]) == ["Coffee", "Eating out", "Transport"])
        #expect(options([bakery.id]) == ["Coffee", "Eating out", "Transport"])
        #expect(options([]) == ["Bakery", "Coffee", "Eating out", "Groceries", "Transport"])
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .eur
        input.envelopes = [.init(categoryID: fixture.groceries.id), .init(categoryID: bakery.id)]
        let amounts = NativeBudgetAmounts(
            limit: try fixture.eur("1"),
            envelopes: [
                input.envelopes[0].ruleID: try fixture.eur("250"), input.envelopes[1].ruleID: try fixture.eur("50"),
            ])
        #expect(throws: DomainValidationError.invalidValue("budget envelope category")) {
            try NativeBudgetPreparation.prepare(
                input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func anEnvelopeLimitMustBeAboveZero() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let read = try fixture.read(fixture.book([]))
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .eur
        input.envelopes = [.init(categoryID: fixture.groceries.id)]
        let rule = input.envelopes[0].ruleID
        #expect(throws: DomainValidationError.outOfRange("budget envelope limit")) {
            try NativeBudgetPreparation.prepare(
                input, amounts: .init(limit: try fixture.eur("1"), envelopes: [rule: try fixture.eur("0")]),
                read: read, deviceID: fixture.device, at: fixture.instant)
        }
        let cent = try NativeBudgetPreparation.prepare(
            input, amounts: .init(limit: try fixture.eur("1"), envelopes: [rule: try fixture.eur("0.01")]),
            read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(cent.plan.schedule.limit == (try fixture.eur("0.01")))
    }

    @Test func confirmedMovesSetTheLowestLimitOfTheirSource() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan {
            [
                try fixture.move($0, from: fixture.groceries, to: fixture.eatingOut, "50"),
                try fixture.move($0, from: fixture.transport, to: fixture.groceries, "20"),
            ]
        }
        let read = try fixture.read(fixture.book([plan]))
        var edit = try NativeBudgetInput(editing: plan)
        let ids = edit.envelopes.map(\.ruleID)
        let minimums = try NativeBudgetPreparation.envelopeMinimums(edit)
        #expect(minimums == [ids[0]: try fixture.eur("30"), ids[2]: try fixture.eur("20")])
        func amounts(_ groceries: String) throws -> NativeBudgetAmounts {
            .init(
                limit: try fixture.eur("0"),
                envelopes: [
                    ids[0]: try fixture.eur(groceries), ids[1]: try fixture.eur("120"), ids[2]: try fixture.eur("30"),
                ])
        }
        #expect(throws: DomainValidationError.outOfRange("budget envelope capacity")) {
            try NativeBudgetPreparation.prepare(
                edit, amounts: amounts("29.99"), read: read, deviceID: fixture.device, at: fixture.instant)
        }
        let lowest = try NativeBudgetPreparation.prepare(
            edit, amounts: amounts("30"), read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(lowest.plan.limitMoves.count == 2)
        edit.envelopes.remove(at: 2)
        #expect(try NativeBudgetPreparation.envelopeMinimums(edit) == [ids[0]: fixture.eur("50")])
        edit.anchor = try fixture.day(9, 2)
        #expect(try NativeBudgetPreparation.envelopeMinimums(edit).isEmpty)
    }

    @Test func envelopesBuildRulesAndTheExactTotal() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let read = try fixture.read(fixture.book([]))
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .eur
        input.envelopes = [.init(categoryID: fixture.groceries.id), .init(categoryID: fixture.eatingOut.id)]
        let amounts = NativeBudgetAmounts(
            limit: try fixture.eur("1"),
            envelopes: [
                input.envelopes[0].ruleID: try fixture.eur("250.10"), input.envelopes[1].ruleID: try fixture.eur("120"),
            ])
        let prepared = try NativeBudgetPreparation.prepare(
            input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.plan.schedule.limit == (try fixture.eur("370.10")))
        #expect(prepared.plan.rules.map(\.id) == input.envelopes.map(\.ruleID))
        #expect(prepared.plan.rules.map(\.rank) == [0, 1])
        #expect(prepared.plan.rules.map(\.limit) == [try fixture.eur("250.10"), try fixture.eur("120")])
        let content = NativePlanningDraftContent.budget(
            input, limitText: "", capText: "", envelopeTexts: [input.envelopes[0].ruleID: "250.10"])
        try content.requireMatchingReview(prepared.command)
        var reordered = input
        reordered.envelopes.reverse()
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraftContent.budget(reordered, limitText: "", capText: "")
                .requireMatchingReview(prepared.command)
        }
        let saved = try fixture.applying(prepared, to: read, at: fixture.instant)
        let edit = try NativeBudgetInput(editing: prepared.plan)
        #expect(edit.envelopes == input.envelopes)
        #expect(saved.ledger.planning.budgets == [prepared.plan])
    }

    @Test func everyEnvelopeNeedsAnEntryAmountInTheBudgetCurrency() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let read = try fixture.read(fixture.book([]))
        var input = NativeBudgetInput(
            spaceID: fixture.space, anchor: try fixture.day(9, 1), horizonEnd: try fixture.day(10, 31))
        input.name = "Household"; input.currency = .eur
        input.envelopes = [.init(categoryID: fixture.groceries.id)]
        let rule = input.envelopes[0].ruleID
        let cases: [(NativeBudgetAmounts, DomainValidationError)] = [
            (.init(limit: try fixture.eur("1")), .missingReference("budget envelope limit")),
            (.init(limit: try fixture.eur("1"), envelopes: [rule: try Money("5", currency: .usd)]), .currencyMismatch),
            (.init(limit: try fixture.eur("1"), envelopes: [rule: try fixture.eur("1.001")]), .precisionLoss),
            (
                .init(limit: try fixture.eur("1"), envelopes: [rule: try fixture.eur("-1")]),
                .outOfRange("budget envelope limit")
            ),
        ]
        for (amounts, error) in cases {
            #expect(throws: error) {
                try NativeBudgetPreparation.prepare(
                    input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
            }
        }
    }

    @Test func editingKeepsMovesOfRemainingEnvelopesAndDropsOthers() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let plan = try fixture.plan { [try fixture.move($0, from: fixture.groceries, to: fixture.eatingOut, "5")] }
        let read = try fixture.read(fixture.book([plan]))
        var edit = try NativeBudgetInput(editing: plan)
        let ids = edit.envelopes.map(\.ruleID)
        let amounts = NativeBudgetAmounts(
            limit: try fixture.eur("0"),
            envelopes: [ids[0]: try fixture.eur("250"), ids[1]: try fixture.eur("130"), ids[2]: try fixture.eur("30")])
        let kept = try NativeBudgetPreparation.prepare(
            edit, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(kept.plan.limitMoves.map(\.id) == plan.limitMoves.map(\.id))
        #expect(kept.plan.schedule.limit == (try fixture.eur("410")))
        edit.envelopes.remove(at: 1)
        let dropped = try NativeBudgetPreparation.prepare(
            edit, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(dropped.plan.limitMoves.isEmpty)
        #expect(dropped.plan.rules.map(\.rank) == [0, 1])
        #expect(dropped.plan.schedule.limit == (try fixture.eur("280")))
        edit.envelopes = []
        let single = try NativeBudgetPreparation.prepare(
            edit, amounts: .init(limit: try fixture.eur("300")), read: read, deviceID: fixture.device,
            at: fixture.instant)
        #expect(single.plan.rules.isEmpty)
        #expect(single.plan.schedule.limit == (try fixture.eur("300")))
    }

    @Test func archivedBudgetsLeaveTheBarRows() throws {
        let fixture = try NativeBudgetEnvelopeFixture()
        let active = try fixture.plan()
        let read = try fixture.read(fixture.book([active]))
        let removal = try NativeBudgetRemoval.prepareRemove(
            budgetID: active.budget.id, read: read, deviceID: fixture.device, operationID: UUID(), at: fixture.instant)
        let removed = try fixture.applying(removal.prepared, to: read, at: fixture.instant)
        #expect(NativeBudgetBarShares.rows(read: read, today: fixture.today).keys.contains(active.budget.id))
        #expect(NativeBudgetBarShares.rows(read: removed, today: fixture.today).isEmpty)
    }
}
