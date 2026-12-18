import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePurchasePlanTests {
    let fixture: NativeEntryFixture
    let book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private var context: NativePlanFundingContext {
        .init(cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant)
    }

    private func wait(_ price: String = "240", days: Int = 7) throws -> NativePurchaseWait {
        try NativePurchaseWait(
            name: "Desk", price: eur(price), startedAt: fixture.instant, tierDays: days, timeZoneIdentifier: "UTC")
    }

    private func decided(_ outcome: NativeWaitOutcome, from start: NativePurchaseWait) throws -> NativePurchaseWait {
        var value = start
        try value.decide(outcome, desire: nil, at: fixture.instant)
        return value
    }

    private func expense(_ amount: String, note: String? = nil) throws -> (LedgerBook, LedgerEvent) {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let part = try EventComponent(metadata: metadata, purpose: .expense, amount: eur(amount))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: part.id), unit: fixture.sourceUnit,
            amount: eur("-" + amount))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [part], movements: [move], annotations: .init(note: note)))
        let next = try book.applying(fixture.command("expense \(amount)", [.event(event)]), at: fixture.instant).book
        return (next, event)
    }

    private func synced(_ wait: NativePurchaseWait, into life: inout NativeLifeBook, ledger: LedgerBook? = nil) throws
        -> NativePlan
    {
        _ = try NativePurchasePlans.sync(wait, in: &life, read: fixture.read(ledger ?? book), context: context)
        return try #require(life.plans.first { $0.id == wait.plan })
    }

    @Test func aWaitCreatesOnePurchasePlanWithTheLastPrice() throws {
        var life = NativeLifeBook.empty
        let start = try wait()
        let plan = try synced(start, into: &life)
        #expect(plan.kind == .purchase)
        #expect(plan.name == "Desk")
        #expect(try plan.estimate == eur("240"))
        #expect(plan.wishlist == .wanted)
        #expect(plan.status == .draft)
        _ = try synced(start, into: &life)
        #expect(life.plans.count == 1)
    }

    @Test func aSkipCancelsThePlanAndAReopenBringsItBack() throws {
        var life = NativeLifeBook.empty
        let start = try wait()
        _ = try synced(start, into: &life)
        var skipped = try decided(.skipped, from: start)
        let plan = try synced(skipped, into: &life)
        #expect(plan.status == .cancelled)
        #expect(plan.wishlist == .removed)
        #expect(plan.history.count == 1)
        _ = try synced(skipped, into: &life)
        #expect(life.plans[0].history.count == 1)

        try skipped.reopen()
        #expect(skipped.outcome == nil)
        #expect(skipped.decidedAt == nil)
        let open = try synced(skipped, into: &life)
        #expect(open.status == .draft)
        #expect(open.wishlist == .wanted)
    }

    @Test func aWaitWithMovedFundingOrARecordDoesNotReopen() throws {
        var moved = try decided(.skipped, from: wait())
        moved.movedToGoal = .init(allocation: .init(), amount: try eur("10"))
        #expect(throws: DomainValidationError.self) { try moved.reopen() }
        var bought = try decided(.bought(event: .init()), from: wait())
        #expect(throws: DomainValidationError.self) { try bought.reopen() }
        var open = try wait()
        #expect(throws: DomainValidationError.self) { try open.reopen() }
    }

    @Test func boughtWithoutARecordCountsAsBoughtWithNothingLeftToPay() throws {
        var life = NativeLifeBook.empty
        let noRecord = try decided(.bought(event: nil), from: wait(days: 0))
        let plan = try synced(noRecord, into: &life)
        #expect(plan.status == .active)
        #expect(plan.wishlist == .boughtWithoutRecord)
        #expect(plan.payments.isEmpty)
        let figures = try NativePlanAnalysis.evaluate(
            plan, read: fixture.read(book), cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(try figures.cost.cash == eur("240"))
        #expect(try figures.stillToPay == eur("0"), "A bought item has nothing left to pay.")
        #expect(figures.nextAction == nil, "A bought item asks for no payment and is not all paid.")
        let summary = try NativePlanAnalysis.portfolio(
            [plan], read: fixture.read(book), cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(try summary.estimated == eur("240"), "The cost of a bought item stays in the total.")
        #expect(try summary.stillToPay == eur("0"))
        let (ledger, event) = try expense("240")
        let linked = try synced(decided(.bought(event: event.id), from: noRecord), into: &life, ledger: ledger)
        #expect(linked.wishlist == .bought(event: event.id), "A record added later links the plan.")
    }

    @Test func aConfirmedRecordLinksThePlanOnceAndCompletesIt() throws {
        var life = NativeLifeBook.empty
        let (ledger, event) = try expense("250")
        let bought = try decided(.bought(event: event.id), from: wait())
        let plan = try synced(bought, into: &life, ledger: ledger)
        #expect(plan.wishlist == .bought(event: event.id))
        #expect(plan.payments.map(\.event) == [event.id])
        #expect(try plan.payments.first?.amount == eur("250"))
        #expect(plan.status == .completed)
        let again = try synced(bought, into: &life, ledger: ledger)
        #expect(again.payments.count == 1)
        #expect(again.history == plan.history)
    }

    @Test func aRecordConfirmedAfterASkipBringsThePlanBackAsBought() throws {
        var life = NativeLifeBook.empty
        let (ledger, event) = try expense("240")
        var skipped = try decided(.skipped, from: wait())
        _ = try synced(skipped, into: &life, ledger: ledger)
        try skipped.decide(.bought(event: event.id), desire: nil, at: fixture.instant)
        let plan = try synced(skipped, into: &life, ledger: ledger)
        #expect(plan.status == .completed)
        #expect(plan.wishlist == .bought(event: event.id))
    }

    @Test func aSkipOfACompletedPlanKeepsItCompleted() throws {
        var life = NativeLifeBook.empty
        let (ledger, event) = try expense("240")
        let start = try wait()
        let completed = try synced(decided(.bought(event: event.id), from: start), into: &life, ledger: ledger)
        #expect(completed.status == .completed)
        for outcome in [NativeWaitOutcome.skipped, .removed] {
            let plan = try synced(decided(outcome, from: start), into: &life, ledger: ledger)
            #expect(plan.status == .completed && plan.wishlist == .removed)
            #expect(plan.history == completed.history && plan.payments == completed.payments)
        }
    }

    @Test func aDecisionOnAPlanOnHoldFollowsThePlanTransitions() throws {
        let (ledger, event) = try expense("240")
        let start = try wait()
        func held() throws -> NativeLifeBook {
            var life = NativeLifeBook.empty
            var plan = try synced(start, into: &life)
            plan = try NativePlanLifecycle.transition(plan, to: .active, reason: nil, at: fixture.instant)
            life.plans[0] = try NativePlanLifecycle.transition(plan, to: .onHold, reason: nil, at: fixture.instant)
            return life
        }
        var skipped = try held()
        #expect(try synced(decided(.skipped, from: start), into: &skipped).status == .cancelled)
        var bought = try held()
        let plan = try synced(decided(.bought(event: event.id), from: start), into: &bought, ledger: ledger)
        #expect(plan.status == .completed && plan.wishlist == .bought(event: event.id))
    }

    @Test func aDecisionOnAnExistingPlanKeepsItsContents() throws {
        var life = NativeLifeBook(
            plans: [
                .init(
                    name: "Standing desk", kind: .purchase, status: .active, note: "Oak",
                    createdAt: fixture.instant, updatedAt: fixture.instant)
            ])
        let start = try NativePurchaseWait(
            plan: life.plans[0].id, name: "Desk", price: eur("240"), startedAt: fixture.instant, tierDays: 7,
            timeZoneIdentifier: "UTC")
        let plan = try synced(start, into: &life)
        #expect(life.plans.count == 1)
        #expect(plan.name == "Standing desk")
        #expect(plan.note == "Oak")
        #expect(plan.status == .active)
    }

    @Test func openWaitsNameTheirPlansAndWholeDaysLeft() throws {
        let start = try wait()
        let decidedWait = try decided(.skipped, from: wait())
        let book = NativePurchaseBook(waits: [start, decidedWait])
        #expect(NativePurchasePlans.waiting(book).map(\.plan) == [start.plan])
        #expect(NativePurchasePlans.decision(for: decidedWait.plan, in: book)?.id == decidedWait.id)
        #expect(start.daysLeft(at: fixture.instant) == 7)
        #expect(start.daysLeft(at: fixture.instant.addingTimeInterval(6.5 * 86_400)) == 1)
        #expect(start.daysLeft(at: start.endsAt) == 0)
    }

    @Test func aRecordWithTheNameOfAWaitMatchesUntilTheOwnerSaysNotThis() throws {
        var open = try wait()
        let (ledger, event) = try expense("240", note: "desk")
        var book = NativePurchaseBook(waits: [open])
        #expect(try NativeWaitDecisions.matches(for: event.id, book: book, ledger: ledger).map(\.id) == [open.id])
        open.rejected.insert(event.id)
        book.waits = [open]
        #expect(try NativeWaitDecisions.matches(for: event.id, book: book, ledger: ledger).isEmpty)
    }

    @Test func twoWaitsShowAsTwoMatchesAndAConfirmedRecordLeavesBoth() throws {
        let first = try wait()
        let second = try wait()
        let (ledger, event) = try expense("240", note: "Desk")
        var book = NativePurchaseBook(waits: [first, second])
        #expect(try NativeWaitDecisions.matches(for: event.id, book: book, ledger: ledger).count == 2)
        book.waits[0] = try decided(.bought(event: event.id), from: first)
        #expect(try NativeWaitDecisions.matches(for: event.id, book: book, ledger: ledger).isEmpty)
        #expect(NativeWaitDecisions.confirmed(event.id, in: book)?.id == first.id)
    }

    @Test func aWaitThatAlreadyNamesARecordMatchesNoOtherRecord() throws {
        let (ledger, record) = try expense("240", note: "Desk")
        let bought = try decided(.bought(event: EntityID()), from: wait())
        let book = NativePurchaseBook(waits: [bought])
        #expect(try NativeWaitDecisions.matches(for: record.id, book: book, ledger: ledger).isEmpty)
        let noRecord = NativePurchaseBook(waits: [try decided(.bought(event: nil), from: wait())])
        #expect(try NativeWaitDecisions.matches(for: record.id, book: noRecord, ledger: ledger).count == 1)
    }

    @Test func aRemovedWaitOrAFarPriceIsNoMatch() throws {
        let (ledger, event) = try expense("300", note: "Desk")
        let far = NativePurchaseBook(waits: [try wait()])
        #expect(try NativeWaitDecisions.matches(for: event.id, book: far, ledger: ledger).isEmpty)
        let (near, record) = try expense("240", note: "Desk")
        let removed = NativePurchaseBook(waits: [try decided(.removed, from: wait())])
        #expect(try NativeWaitDecisions.matches(for: record.id, book: removed, ledger: near).isEmpty)
    }

    private func terms(
        every: NativePartsInterval = .month, first: FinancialDate, fee: String = "24", interest: String = "0"
    ) throws -> NativePayInParts {
        try NativePayInParts(count: 4, firstPayment: first, fees: eur(fee), interest: eur(interest), every: every)
    }

    private let names = NativeInstallmentNames(
        fees: "Fees", interest: "Interest", payment: { "Payment \($0) of \($1)" })

    private func bike(plan: UUID = UUID(), price: String = "600") throws -> NativePurchaseWait {
        try NativePurchaseWait(
            plan: plan, name: "Bike", price: eur(price), startedAt: fixture.instant, tierDays: 0,
            timeZoneIdentifier: "UTC")
    }

    private func installment(_ terms: NativePayInParts, price: String = "600") throws -> NativePlan {
        try NativePurchasePlans.installmentPlan(
            for: bike(price: price), terms: terms, names: names, at: fixture.instant)
    }

    @Test func savedPartsKeepThePriceOnceAndThePaymentsAsStages() throws {
        let first = try FinancialDate(year: 2026, month: 11, day: 5)
        let plan = try installment(try terms(first: first))
        #expect(plan.kind == .purchase)
        #expect(plan.status == .active)
        #expect(plan.stages.count == 4)
        #expect(try plan.stages.allSatisfy { try $0.amount == eur("156") })
        #expect(
            plan.stages.compactMap(\.dueDate) == [
                first, try .init(year: 2026, month: 12, day: 5), try .init(year: 2027, month: 1, day: 5),
                try .init(year: 2027, month: 2, day: 5),
            ])
        #expect(plan.stages.map(\.name).first == "Payment 1 of 4")
        #expect(plan.targetDate == plan.stages.last?.dueDate)
        let figures = try NativePlanAnalysis.evaluate(
            plan, read: fixture.read(book), cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(try figures.cost.cash == eur("624"))
    }

    @Test func aZeroCostAddsNoCostAndTheLastPaymentTakesTheRemainder() throws {
        let first = try FinancialDate(year: 2026, month: 11, day: 5)
        let terms = try NativePayInParts(count: 3, firstPayment: first, fees: eur("0"), interest: eur("0"))
        let plan = try installment(terms, price: "100")
        #expect(plan.costs.count == 1)
        #expect(try plan.stages.map(\.amount) == [eur("33.33"), eur("33.33"), eur("33.34")])
    }

    @Test func anExistingPlanTakesTheSavedPartsAndKeepsItsOtherFacts() throws {
        let first = try FinancialDate(year: 2026, month: 11, day: 5)
        let existing = NativePlan(
            name: "Bike", kind: .purchase, estimate: try eur("600"), note: "Blue", createdAt: fixture.instant,
            updatedAt: fixture.instant)
        var life = NativeLifeBook(plans: [existing])
        let saved = try NativePurchasePlans.installmentPlan(
            for: bike(plan: existing.id), terms: terms(first: first), names: names, at: fixture.instant)
        try NativePurchasePlans.adopt(saved, in: &life, at: fixture.instant)
        #expect(life.plans.count == 1)
        #expect(life.plans[0].note == "Blue")
        #expect(life.plans[0].stages.count == 4)
        #expect(life.plans[0].estimate == nil)
        #expect(life.plans[0].status == .active)
    }

    @Test func weeklyPartsKeepTheAnchorDay() throws {
        let first = try FinancialDate(year: 2026, month: 12, day: 29)
        let plan = try installment(try terms(every: .week, first: first))
        #expect(
            plan.stages.compactMap(\.dueDate) == [
                first, try .init(year: 2027, month: 1, day: 5), try .init(year: 2027, month: 1, day: 12),
                try .init(year: 2027, month: 1, day: 19),
            ])
    }

    @Test func partsWithoutAStatedCostSaveNoPlan() throws {
        let first = try FinancialDate(year: 2026, month: 11, day: 5)
        let terms = try NativePayInParts(count: 4, firstPayment: first, fees: eur("24"), interest: nil)
        #expect(throws: NativePayInPartsGap.enterInterest) { try installment(terms) }
    }

    @Test func theForecastSeesEachUnpaidPaymentOnceAndNotAPaidOne() throws {
        let first = try fixture.day.adding(days: 3)
        var plan = try installment(try terms(first: first))
        let market = NativePlanScenarioMarket(cutoff: fixture.day, rates: [], reporting: .eur)
        let scenario = NativePlanScenario(name: "As saved", floor: try eur("0"))
        let before = try NativePlanScenarioRun.evaluate(
            scenario, plan: plan, plans: [plan], read: fixture.read(book), market: market)
        #expect(before.complete)
        #expect(try before.end == before.start.subtracting(eur("624")))

        let (ledger, event) = try expense("156")
        let payment = NativeEntryPlanPayment(plan: plan.id, stage: plan.stages[0].id)
        plan = try NativePlanRecords.linkNewRecord(
            event.id, payment: payment, plans: [plan], read: fixture.read(ledger), context: context
        ).plan
        let after = try NativePlanScenarioRun.evaluate(
            scenario, plan: plan, plans: [plan], read: fixture.read(ledger), market: market)
        #expect(after.end == before.end)
        let figures = try NativePlanAnalysis.evaluate(
            plan, read: fixture.read(ledger), cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(
            try NativePlanRecords.firstUnpaid(plan, paidByStage: figures.paidByStage)?.stage.id == plan.stages[1].id)
    }
}
