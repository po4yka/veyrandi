import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanWorkflowTests {
    let fixture: NativeEntryFixture

    private var linkContext: NativePlanFundingContext {
        .init(cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant)
    }
    let book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func plan(
        status: NativePlanStatus = .active, costs: [NativePlanCost] = [], stages: [NativePlanStage] = [],
        options: [NativePlanOption] = [], estimate: Money? = nil
    ) -> NativePlan {
        NativePlan(
            name: "Move", kind: .relocation, status: status, estimate: estimate, costs: costs, stages: stages,
            options: options, createdAt: fixture.instant, updatedAt: fixture.instant)
    }

    private func figures(_ plan: NativePlan, _ book: LedgerBook) throws -> NativePlanFigures {
        try NativePlanAnalysis.evaluate(
            plan, read: fixture.read(book), cutoff: fixture.day, rates: [], reporting: .eur)
    }

    private func apply(_ commands: [LedgerCommand], to book: LedgerBook) throws -> LedgerBook {
        try commands.reduce(book) { try $0.applying($1, at: fixture.instant).book }
    }

    private func assign(_ plan: NativePlan, _ amount: String, on book: LedgerBook) throws -> LedgerBook {
        var ready = book
        if let command = try NativePlanFundingPreparation.owner(
            plan, read: fixture.read(ready), deviceID: fixture.device, at: fixture.instant)
        {
            ready = try apply([command], to: ready)
        }
        let context = NativePlanFundingContext(
            cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant)
        let prepared = try NativePlanFundingPreparation.assign(
            plan, amount: eur(amount), source: .pool, read: fixture.read(ready), context: context)
        return try apply([prepared.command], to: ready)
    }

    private func unassigned(_ book: LedgerBook) throws -> Money {
        var records = FundingRecords()
        records.targets = book.planning.targets
        records.allocations = book.planning.allocations
        records.uses = book.planning.uses
        let read = try fixture.read(book)
        return try FundingEngine.evaluate(
            read: read.fundingRead(cutoff: fixture.day, reportingCurrency: .eur, records: records),
            currentReadBasis: read.basis
        ).unassigned
    }

    private func expense(_ amount: String, on book: LedgerBook) throws -> (LedgerBook, LedgerEvent) {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let part = try EventComponent(metadata: metadata, purpose: .expense, amount: eur(amount))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: part.id), unit: fixture.sourceUnit,
            amount: eur("-" + amount))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [part], movements: [move]))
        return (try apply([fixture.command("expense \(amount)", [.event(event)])], to: book), event)
    }

    @Test func undoRequiresTheSavedPlanAndLedgerGeneration() throws {
        let original = plan(estimate: try eur("500"))
        var saved = original
        saved.name = "New name"
        let basis = try fixture.read(book).basis
        let edit = NativePlanUndo(before: original, saved: saved, basis: basis)
        var plans = [saved]
        try edit.restore(in: &plans, current: basis, at: fixture.instant)
        #expect(plans == [original])
        #expect(!edit.available(in: plans, current: basis))
        #expect(throws: DomainValidationError.conflict) {
            try edit.restore(in: &plans, current: basis, at: fixture.instant)
        }
        let creation = NativePlanUndo(before: nil, saved: saved, basis: basis)
        plans = [saved]
        let funded = try fixture.read(assign(saved, "300", on: book)).basis
        #expect(!creation.available(in: plans, current: funded))
        #expect(throws: DomainValidationError.conflict) {
            try creation.restore(in: &plans, current: funded, at: fixture.instant)
        }
        #expect(plans == [saved])
        try creation.restore(in: &plans, current: basis, at: fixture.instant)
        #expect(plans.isEmpty)
    }

    @Test func assignmentHoldsPoolMoneyOnceAndShowsTheShortage() throws {
        let plan = plan(estimate: try eur("500"))
        let funded = try assign(plan, "300", on: book)
        let result = try figures(plan, funded)
        #expect(try result.assigned == eur("300"))
        #expect(try result.shortage == eur("200"))
        #expect(try unassigned(funded) == eur("300"))
        #expect(throws: DomainValidationError.outOfRange("funding shortage")) {
            _ = try assign(plan, "301", on: funded)
        }
        #expect(funded.events.count == book.events.count, "An assignment moves no money.")
    }

    @Test func assignmentAboveTheNeedStaysHeldAsExtra() throws {
        let plan = plan(estimate: try eur("100"))
        let result = try figures(plan, assign(plan, "250", on: book))
        #expect(try result.assigned == eur("100"))
        #expect(try result.extra == eur("150"))
        #expect(try result.shortage == eur("0"))
    }

    @Test func releaseReturnsOnlyHeldMoneyToThePool() throws {
        let plan = plan(estimate: try eur("500"))
        let funded = try assign(plan, "300", on: assign(plan, "100", on: book))
        let context = NativePlanFundingContext(
            cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant)
        let prepared = try NativePlanFundingPreparation.release(
            plan, amount: eur("350"), read: fixture.read(funded), context: context)
        let released = try apply([prepared.command], to: funded)
        #expect(try figures(plan, released).assigned == eur("50"))
        #expect(try unassigned(released) == eur("550"))
        #expect(throws: DomainValidationError.self) {
            _ = try NativePlanFundingPreparation.release(
                plan, amount: eur("51"), read: fixture.read(released), context: context)
        }
    }

    @Test func linkedPaymentConsumesTheAssignmentAndLowersStillToPay() throws {
        var plan = plan(estimate: try eur("900"))
        let funded = try assign(plan, "400", on: book)
        let (ledger, event) = try expense("300", on: funded)
        let link = try NativePlanRecords.link(
            .init(event, amount: eur("300"), stage: nil, role: .payment), plan: plan, plans: [plan],
            read: fixture.read(ledger), context: linkContext)
        plan = link.plan
        let consumed = try apply(link.command.map { [$0] } ?? [], to: ledger)
        let result = try figures(plan, consumed)
        #expect(try result.paid == eur("300"))
        #expect(try result.stillToPay == eur("600"))
        #expect(try result.assigned == eur("100"))
        #expect(try result.shortage == eur("500"))
    }

    @Test func aPaymentWhoseRecordWasRemovedIsInactiveAndNamed() throws {
        let stage = NativePlanStage(name: "Deposit", amount: try eur("300"))
        var plan = plan(stages: [stage], estimate: try eur("900"))
        let funded = try assign(plan, "400", on: book)
        let (ledger, event) = try expense("300", on: funded)
        let link = try NativePlanRecords.link(
            .init(event, amount: eur("300"), stage: stage.id, role: .payment), plan: plan, plans: [plan],
            read: fixture.read(ledger), context: linkContext)
        plan = link.plan
        let consumed = try apply(link.command.map { [$0] } ?? [], to: ledger)
        #expect(try figures(plan, consumed).inactivePayments.isEmpty)
        let trash = try LedgerCommand(
            identity: .init(
                payloadDigest: "trash-event",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: fixture.space, id: event.id)), revision: .initial)
                ]),
            operations: [.trashEvents([event.id])], authorDeviceID: fixture.device)
        let removed = try consumed.applying(trash, at: fixture.instant.addingTimeInterval(60)).book
        let result = try figures(plan, removed)
        #expect(result.inactivePayments.map(\.reason) == [.removedRecord])
        #expect(try result.inactivePayments.map(\.amount) == [eur("300")])
        #expect(result.inactivePayments.map(\.recordDate) == [fixture.day])
        #expect(try result.paid == eur("0"))
        #expect(result.paidByStage.isEmpty)
        #expect(result.stillToPay == nil, "Core gives no unpaid cash while a link is inactive.")
        #expect(result.shortage == nil)
        #expect(try result.assigned == eur("400"), "The money stays assigned.")
        let read = try fixture.read(removed)
        let held = try NativePlanFundingPreparation.held(plan, currency: .eur, read: read, cutoff: fixture.day)
        #expect(held == result.assigned)
        let group = try #require(removed.trash.first)
        let restore = try LedgerCommand(
            identity: .init(
                payloadDigest: "restore-event",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: fixture.space, id: event.id)), revision: Revision(1))
                ]),
            operations: [.restore(group.group.id)], authorDeviceID: fixture.device)
        let restored = try removed.applying(restore, at: fixture.instant.addingTimeInterval(120)).book
        #expect(try figures(plan, restored).assigned == eur("100"))
        let release = try NativePlanFundingPreparation.release(plan, amount: held, read: read, context: linkContext)
        let released = try apply([release.command], to: removed)
        #expect(try figures(plan, released).assigned == eur("0"))
        let after = try released.applying(restore, at: fixture.instant.addingTimeInterval(120)).book
        #expect(try figures(plan, after).assigned == eur("0"))
        #expect(try figures(plan, after).paid == eur("300"))
    }

    @Test func firstUnpaidStageSkipsPaidAndFreeStagesAndStatesWhatIsLeft() throws {
        let free = NativePlanStage(name: "Free", amount: try eur("0"))
        let first = NativePlanStage(name: "Booking", amount: try eur("120.50"))
        let second = NativePlanStage(name: "Balance", amount: try eur("200"))
        var plan = plan(stages: [free, first, second])
        var paid: [EntityID<PaymentStage>: Money] = [:]
        func unpaid() throws -> NativePlanRecords.UnpaidStage? {
            try NativePlanRecords.firstUnpaid(plan, paidByStage: paid)
        }
        #expect(try unpaid()?.stage.id == first.id)
        #expect(try unpaid()?.left == eur("120.50"))
        paid[first.id] = try eur("100.25")
        #expect(try unpaid()?.stage.id == first.id)
        #expect(try unpaid()?.left == eur("20.25"))
        paid[first.id] = try eur("120.50")
        #expect(try unpaid()?.stage.id == second.id)
        #expect(try unpaid()?.left == eur("200"))
        plan.stages = [free]
        #expect(try unpaid() == nil)
    }

    @Test func aNewRecordPaysItsStageOnceAndARetryChangesNothing() throws {
        let stage = NativePlanStage(name: "Booking", amount: try eur("300"))
        let plan = plan(stages: [stage])
        let funded = try assign(plan, "400", on: book)
        let (ledger, event) = try expense("300", on: funded)

        let link = try NativePlanRecords.linkNewRecord(
            event.id, payment: .init(plan: plan.id, stage: stage.id), plans: [plan], read: fixture.read(ledger),
            context: linkContext)
        let command = try #require(link.command)
        #expect(link.plan.payments.map(\.amount) == [try eur("300")])
        #expect(link.plan.payments.map(\.stage) == [stage.id])
        #expect(link.plan.payments.map(\.event) == [event.id])
        let consumed = try apply([command], to: ledger)
        #expect(try figures(link.plan, consumed).paid == eur("300"))
        #expect(try figures(link.plan, consumed).assigned == eur("100"))

        let retry = try NativePlanRecords.linkNewRecord(
            event.id, payment: .init(plan: plan.id, stage: stage.id), plans: [plan], read: fixture.read(consumed),
            context: linkContext)
        #expect(retry.command == nil)
        #expect(retry.plan.payments.map(\.amount) == [try eur("300")])

        let again = try NativePlanRecords.linkNewRecord(
            event.id, payment: .init(plan: plan.id, stage: stage.id), plans: [link.plan], read: fixture.read(consumed),
            context: linkContext)
        #expect(again.command == nil)
        #expect(again.plan == link.plan)
    }

    @Test func aNewRecordInAnotherCurrencyDoesNotPayAStage() throws {
        let stage = NativePlanStage(name: "Booking", amount: try Money("300", currency: .usd))
        let plan = plan(stages: [stage])
        let (ledger, event) = try expense("300", on: book)
        #expect(throws: DomainValidationError.conflict) {
            _ = try NativePlanRecords.linkNewRecord(
                event.id, payment: .init(plan: plan.id, stage: stage.id), plans: [plan], read: fixture.read(ledger),
                context: linkContext)
        }
    }

    @Test func firstUnpaidStageSkipsWaivedStagesAndPaymentsInAnotherCurrency() throws {
        let first = NativePlanStage(name: "Booking", amount: try eur("100"))
        let second = NativePlanStage(name: "Balance", amount: try eur("200"))
        var plan = plan(stages: [first, second])
        let paid = [first.id: try Money("50", currency: .usd)]
        #expect(try NativePlanRecords.firstUnpaid(plan, paidByStage: paid)?.left == eur("100"))
        plan.waivedStages = [first.id]
        #expect(try NativePlanRecords.firstUnpaid(plan, paidByStage: paid)?.stage.id == second.id)
    }

    @Test func aSavedLinkConsumesWhatThePlanHoldsOnceOnARetry() throws {
        let stage = NativePlanStage(name: "Booking", amount: try eur("300"))
        let plan = plan(stages: [stage])
        let funded = try assign(plan, "200", on: book)
        let (ledger, event) = try expense("300", on: funded)
        let payment = NativeEntryPlanPayment(plan: plan.id, stage: stage.id)

        let link = try NativePlanRecords.linkNewRecord(
            event.id, payment: payment, plans: [plan], read: fixture.read(ledger), context: linkContext)
        let command = try #require(link.command)
        let retry = try NativePlanRecords.linkNewRecord(
            event.id, payment: payment, plans: [link.plan], read: fixture.read(ledger), context: linkContext)
        #expect(retry.command != nil)
        #expect(retry.plan.payments == link.plan.payments)

        let consumed = try apply([command], to: ledger)
        let done = try NativePlanRecords.linkNewRecord(
            event.id, payment: payment, plans: [link.plan], read: fixture.read(consumed), context: linkContext)
        #expect(done.command == nil)
        #expect(done.plan.payments == link.plan.payments)
        let held = try NativePlanFundingPreparation.held(
            plan, currency: .eur, read: fixture.read(consumed), cutoff: fixture.day)
        #expect(held.amount.isZero)

        let keptBefore = NativePlanRecords.planWithoutNewRecord(
            event.id, payment: payment, plan: link.plan, read: try fixture.read(ledger))
        #expect(keptBefore.payments.isEmpty, "No money moved yet, so the link goes.")
        let keptAfter = NativePlanRecords.planWithoutNewRecord(
            event.id, payment: payment, plan: link.plan, read: try fixture.read(consumed))
        #expect(keptAfter.payments == link.plan.payments, "Consumed money keeps its link.")
    }

    @Test func aNewIncomeDoesNotPayAStage() throws {
        let stage = NativePlanStage(name: "Booking", amount: try eur("300"))
        let plan = plan(stages: [stage])
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let part = try EventComponent(metadata: metadata, purpose: .income, amount: eur("300"))
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: fixture.space, id: part.id),
            unit: fixture.sourceUnit, amount: eur("300"))
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(components: [part], movements: [move]))
        let ledger = try apply([fixture.command("income", [.event(event)])], to: book)
        #expect(throws: DomainValidationError.conflict) {
            _ = try NativePlanRecords.linkNewRecord(
                event.id, payment: .init(plan: plan.id, stage: stage.id), plans: [plan], read: fixture.read(ledger),
                context: linkContext)
        }
    }

    @Test func oneRecordCannotBeLinkedAboveItsAmountAcrossPlans() throws {
        let (ledger, event) = try expense("100", on: book)
        let first = plan(estimate: try eur("90"))
        let second = plan(estimate: try eur("90"))
        let linked = try NativePlanRecords.link(
            .init(event, amount: eur("70"), stage: nil, role: .payment), plan: first, plans: [first, second],
            read: fixture.read(ledger), context: linkContext
        ).plan
        #expect(throws: DomainValidationError.outOfRange("plan actual allocation")) {
            _ = try NativePlanRecords.link(
                .init(event, amount: eur("31"), stage: nil, role: .payment), plan: second, plans: [linked, second],
                read: fixture.read(ledger), context: linkContext)
        }
    }

    @Test func completionNeedsFulfilmentAndSettledStages() throws {
        let cost = NativePlanCost(name: "Item", price: try eur("100"))
        let stage = NativePlanStage(name: "Payment", amount: try eur("100"))
        var plan = plan(costs: [cost], stages: [stage])
        var check = try NativePlanLifecycle.completion(plan, read: fixture.read(book), cutoff: fixture.day)
        #expect(!check.canComplete)
        #expect(check.missingCosts == [cost.id])
        #expect(check.unsettledStages == [stage.id])
        #expect(throws: DomainValidationError.invalidState("plan completion")) {
            _ = try NativePlanLifecycle.complete(
                plan, read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        }
        plan.fulfilledCosts = [cost.id]
        plan.waivedStages = [stage.id]
        check = try NativePlanLifecycle.completion(plan, read: fixture.read(book), cutoff: fixture.day)
        #expect(check.canComplete)
        let done = try NativePlanLifecycle.complete(
            plan, read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(done.status == .completed)
        #expect(done.history.last?.status == .completed)
    }

    @Test func paidStageSettlesAndCompletionAccepts() throws {
        let cost = NativePlanCost(name: "Item", price: try eur("100"))
        let stage = NativePlanStage(name: "Payment", amount: try eur("100"))
        var plan = plan(costs: [cost], stages: [stage])
        plan.fulfilledCosts = [cost.id]
        let (ledger, event) = try expense("100", on: book)
        plan = try NativePlanRecords.link(
            .init(event, amount: eur("100"), stage: stage.id, role: .payment), plan: plan, plans: [plan],
            read: fixture.read(ledger), context: linkContext
        ).plan
        #expect(try NativePlanLifecycle.completion(plan, read: fixture.read(ledger), cutoff: fixture.day).canComplete)
    }

    @Test func holdCancelAndReopenRecordReasonsAndKeepRecords() throws {
        let (ledger, event) = try expense("40", on: book)
        var plan = plan(estimate: try eur("100"))
        plan = try NativePlanRecords.link(
            .init(event, amount: eur("40"), stage: nil, role: .payment), plan: plan, plans: [plan],
            read: fixture.read(ledger), context: linkContext
        ).plan
        let later = fixture.instant.addingTimeInterval(60)
        let held = try NativePlanLifecycle.transition(plan, to: .onHold, reason: "Later", at: later)
        #expect(held.history.last == .init(status: .onHold, reason: "Later", at: later))
        let cancelled = try NativePlanLifecycle.transition(held, to: .cancelled, reason: "Changed", at: later)
        #expect(cancelled.payments == plan.payments, "A cancel keeps payments.")
        #expect(try figures(cancelled, ledger).paid == eur("40"))
        #expect(try figures(cancelled, ledger).nextAction == nil)
        let reopened = try NativePlanLifecycle.transition(cancelled, to: .active, reason: nil, at: later)
        #expect(reopened.status == .active)
        #expect(reopened.payments == plan.payments, "A reopen creates no payment.")
        #expect(reopened.history.count == 3)
    }

    @Test func optionsCompareOverOneHorizonAndChoosingRevisesTheEstimate() throws {
        let repair = NativePlanOption(
            name: "Repair",
            costs: [
                .init(name: "Work", price: try eur("100")),
                .init(name: "Upkeep", price: try eur("10"), frequency: .monthly),
            ])
        let replace = NativePlanOption(
            name: "Replace",
            costs: [
                .init(name: "Unit", price: try eur("200")),
                .init(name: "Upkeep", price: try eur("2"), frequency: .monthly),
            ])
        let plan = plan(options: [repair, replace])
        let result = try NativePlanComparison.compare(
            plan, read: fixture.read(book), cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(result.horizonMonths == 12)
        #expect(try result.rows.map(\.total) == [eur("220"), eur("224")])
        #expect(try result.difference == eur("-4"))
        #expect(result.complete)
        let chosen = try NativePlanComparison.choose(replace.id, in: plan, at: fixture.instant)
        #expect(try figures(chosen, book).cost.cash == eur("224"))
        #expect(chosen.payments == plan.payments)
    }

    @Test func missingOptionPriceQualifiesTheComparison() throws {
        let plan = plan(options: [
            .init(name: "Known", costs: [.init(name: "A", price: try eur("100"))]),
            .init(name: "Unknown", costs: [.init(name: "B", price: nil)]),
        ])
        let result = try NativePlanComparison.compare(
            plan, read: fixture.read(book), cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(!result.complete)
        #expect(result.difference == nil)
        #expect(try result.rows.map(\.total) == [eur("100"), nil])
    }

}

extension NativePlanWorkflowTests {
    private func day(_ offset: Int) throws -> FinancialDate { try fixture.day.adding(days: offset) }

    @Test func movingAPaymentAfterAReceiptClearsTheDeficitInTheScenarioOnly() throws {
        let stage = NativePlanStage(name: "Purchase", amount: try eur("90"), dueDate: try day(10))
        let target = plan(stages: [stage], estimate: try eur("90"))
        let other = plan(stages: [.init(name: "Bill", amount: try eur("530"), dueDate: try day(5))])
        let receipt = NativePlanScenarioReceipt(name: "Pay", amount: try eur("50"), date: try day(20))
        func run(_ scenario: NativePlanScenario) throws -> NativePlanScenarioResult {
            try NativePlanScenarioRun.evaluate(
                scenario, plan: target, plans: [target, other], read: fixture.read(book),
                market: .init(cutoff: fixture.day, rates: [], reporting: .eur))
        }
        let saved = try run(.init(name: "As saved", floor: eur("0"), receipts: [receipt]))
        #expect(try saved.start == eur("600"))
        #expect(try saved.minimum == eur("-20"))
        #expect(try saved.shortfall == eur("20"))
        #expect(try saved.end == eur("30"))
        #expect(saved.complete)
        let moved = try run(
            .init(name: "Later", floor: eur("0"), stageDates: [stage.id: day(25)], receipts: [receipt]))
        #expect(try moved.minimum == eur("30"))
        #expect(try moved.shortfall == eur("0"))
        #expect(target.stages[0].dueDate == (try day(10)), "A scenario changes no saved date.")
    }

    @Test func undatedReceiptOrStageLeavesTheScenarioIncomplete() throws {
        let stage = NativePlanStage(name: "Open", amount: try eur("10"))
        let target = plan(stages: [stage])
        let undatedStage = try NativePlanScenarioRun.evaluate(
            .init(name: "A", floor: eur("0")), plan: target, plans: [target], read: fixture.read(book),
            market: .init(cutoff: fixture.day, rates: [], reporting: .eur))
        #expect(!undatedStage.complete)
        let dated = plan(stages: [.init(name: "Dated", amount: try eur("10"), dueDate: try day(1))])
        let undatedReceipt = try NativePlanScenarioRun.evaluate(
            .init(name: "B", floor: eur("0"), receipts: [.init(name: "Pay", amount: eur("5"), date: nil)]),
            plan: dated, plans: [dated], read: fixture.read(book),
            market: .init(cutoff: fixture.day, rates: [], reporting: .eur))
        #expect(!undatedReceipt.complete)
        #expect(try undatedReceipt.end == eur("590"), "An undated receipt never adds to the path.")
    }

    @Test func aStagePaidByARecordInTheTrashIsUnpaidInAScenario() throws {
        let stage = NativePlanStage(name: "Purchase", amount: try eur("90"), dueDate: try day(10))
        var target = plan(stages: [stage], estimate: try eur("90"))
        let (ledger, event) = try expense("90", on: book)
        target = try NativePlanRecords.link(
            .init(event, amount: eur("90"), stage: stage.id, role: .payment), plan: target, plans: [target],
            read: fixture.read(ledger), context: linkContext
        ).plan
        let trash = try LedgerCommand(
            identity: .init(
                payloadDigest: "trash-paid-stage",
                expectedRevisions: [
                    .init(target: .event(.init(spaceID: fixture.space, id: event.id)), revision: .initial)
                ]),
            operations: [.trashEvents([event.id])], authorDeviceID: fixture.device)
        let removed = try ledger.applying(trash, at: fixture.instant.addingTimeInterval(60)).book
        let result = try NativePlanScenarioRun.evaluate(
            .init(name: "Now", floor: eur("0")), plan: target, plans: [target], read: fixture.read(removed),
            market: .init(cutoff: fixture.day, rates: [], reporting: .eur))
        #expect(try result.start == eur("600"))
        #expect(try result.end == eur("510"))
    }

    @Test func applyingAScenarioRevisesStageDatesAndOptionOnly() throws {
        let stage = NativePlanStage(name: "Purchase", amount: try eur("90"), dueDate: try day(10))
        let option = NativePlanOption(name: "Option")
        let target = plan(stages: [stage], options: [option])
        let applied = try NativePlanScenarioRun.apply(
            .init(name: "Later", floor: eur("0"), stageDates: [stage.id: day(25)], option: option.id),
            to: target, at: fixture.instant)
        #expect(applied.stages[0].dueDate == (try day(25)))
        #expect(applied.selectedOption == option.id)
        #expect(applied.payments.isEmpty)
    }
}

extension NativePlanWorkflowTests {
    @Test func aReserveForAnItemBoughtWithoutARecordIsAllExtra() throws {
        var plan = plan(estimate: try eur("500"))
        plan.kind = .purchase
        plan.wishlist = .boughtWithoutRecord
        let result = try figures(plan, assign(plan, "100", on: book))
        #expect(try result.stillToPay == eur("0"))
        #expect(try result.assigned == eur("0"))
        #expect(try result.extra == eur("100"))
        #expect(try result.shortage == eur("0"))
    }
}
