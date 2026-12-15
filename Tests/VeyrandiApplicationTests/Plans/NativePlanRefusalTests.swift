import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct NativePlanRefusalTests {
    let fixture: NativeEntryFixture
    let book: LedgerBook

    private var context: NativePlanFundingContext {
        .init(cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant)
    }

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func plan(stages: [NativePlanStage] = [], estimate: Money? = nil) -> NativePlan {
        NativePlan(
            name: "Move", kind: .relocation, status: .active, estimate: estimate, stages: stages,
            createdAt: fixture.instant, updatedAt: fixture.instant)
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
        let command = try fixture.command("expense \(amount)", [.event(event)])
        return (try book.applying(command, at: fixture.instant).book, event)
    }

    @Test func aPaymentCandidateMustHaveAnUnlinkedShare() throws {
        let (first, whole) = try expense("100", on: book)
        let (ledger, partial) = try expense("50", on: first)
        var target = plan(estimate: try eur("150"))
        target = try NativePlanRecords.link(
            .init(whole, amount: eur("100"), stage: nil, role: .payment), plan: target, plans: [target],
            read: fixture.read(ledger), context: context
        ).plan
        target = try NativePlanRecords.link(
            .init(partial, amount: eur("20"), stage: nil, role: .payment), plan: target, plans: [target],
            read: fixture.read(ledger), context: context
        ).plan
        var life = NativeLifeBook()
        life.plans = [target]
        let payments = NativePlanRecords.candidates(
            plan: target, book: life, read: ledger, stage: nil, role: .payment, today: fixture.day)
        #expect(payments.map(\.event) == [partial.id], "A record that is fully linked is not offered again.")
        let outcomes = NativePlanRecords.candidates(
            plan: target, book: life, read: ledger, stage: nil, role: .depositRetained, today: fixture.day)
        #expect(outcomes.isEmpty, "An ordinary expense cannot settle a deposit.")
    }

    @Test func aWaivedStageCannotReceiveANewPayment() throws {
        let (ledger, event) = try expense("10", on: book)
        let stage = NativePlanStage(name: "Balance", amount: try eur("10"))
        var target = plan(stages: [stage])
        target.waivedStages.insert(stage.id)
        let choices = NativePlanRecords.candidates(
            plan: target, book: .init(plans: [target]), read: ledger, stage: stage.id, role: .payment,
            today: fixture.day)
        #expect(choices.isEmpty)
        #expect(throws: DomainValidationError.invalidValue("plan payment component")) {
            try NativePlanRecords.link(
                .init(event, amount: eur("10"), stage: stage.id, role: .payment), plan: target, plans: [target],
                read: fixture.read(ledger), context: context)
        }
    }

    @Test func aDepositOutcomeNeedsARefundableStage() throws {
        let (ledger, event) = try expense("100", on: book)
        let stage = NativePlanStage(name: "Final payment", amount: try eur("100"))
        let target = plan(stages: [stage])
        #expect(throws: DomainValidationError.invalidValue("deposit outcome stage")) {
            _ = try NativePlanRecords.link(
                .init(event, amount: eur("10"), stage: stage.id, role: .depositRetained), plan: target,
                plans: [target], read: fixture.read(ledger), context: context)
        }
        #expect(throws: DomainValidationError.missingReference("deposit outcome stage")) {
            _ = try NativePlanRecords.link(
                .init(event, amount: eur("10"), stage: nil, role: .depositRetained), plan: target,
                plans: [target], read: fixture.read(ledger), context: context)
        }
    }

    @Test func aPlanMustNameOnlyItsOwnOptionsAndStages() throws {
        let unknownStage = EntityID<PaymentStage>()
        var wrongOption = plan()
        wrongOption.selectedOption = .init()
        #expect(throws: DomainValidationError.missingReference("selected plan option")) {
            try NativePlanRules.validate(wrongOption)
        }
        var wrongPayment = plan()
        wrongPayment.payments = [
            .init(event: .init(), component: .init(), amount: try eur("1"), stage: unknownStage, role: .payment)
        ]
        #expect(throws: DomainValidationError.missingReference("plan payment stage")) {
            try NativePlanRules.validate(wrongPayment)
        }
        var wrongHorizon = plan()
        wrongHorizon.scenarios = [.init(name: "Long", horizonMonths: 25, floor: try eur("0"))]
        #expect(throws: DomainValidationError.outOfRange("plan scenario horizon")) {
            try NativePlanRules.validate(wrongHorizon)
        }
        var wrongScenarioOption = plan()
        var scenario = NativePlanScenario(name: "Other", floor: try eur("0"))
        scenario.option = .init()
        wrongScenarioOption.scenarios = [scenario]
        #expect(throws: DomainValidationError.missingReference("scenario plan option")) {
            try NativePlanRules.validate(wrongScenarioOption)
        }
        var wrongScenarioStage = plan()
        wrongScenarioStage.scenarios = [
            .init(name: "Moved", floor: try eur("0"), stageDates: [unknownStage: fixture.day])
        ]
        #expect(throws: DomainValidationError.missingReference("scenario plan stage")) {
            try NativePlanRules.validate(wrongScenarioStage)
        }
    }

    @Test func aPlanWithoutCostsOrAnOptionUsesItsStatedEstimate() throws {
        var target = plan(estimate: try eur("10"))
        #expect(target.usesStatedEstimate)
        target.costs = [.init(name: "Service", price: try eur("5"))]
        #expect(!target.usesStatedEstimate)
    }

    @Test func aPlanCannotMoveToItsOwnStatusOrCompleteWithoutChecks() throws {
        let target = plan(stages: [.init(name: "Open", amount: try eur("10"))])
        #expect(throws: DomainValidationError.invalidState("plan transition")) {
            _ = try NativePlanLifecycle.transition(target, to: .active, reason: nil, at: fixture.instant)
        }
        #expect(throws: DomainValidationError.invalidState("plan transition")) {
            _ = try NativePlanLifecycle.transition(target, to: .completed, reason: nil, at: fixture.instant)
        }
        #expect(throws: DomainValidationError.invalidState("plan completion")) {
            _ = try NativePlanLifecycle.complete(
                target, read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        }
    }

    @Test(arguments: [NativePlanStatus.completed, .cancelled])
    func aClosedPlanCanOnlyBeReopened(closed: NativePlanStatus) throws {
        var target = plan()
        target.status = closed
        for status in [NativePlanStatus.onHold, .cancelled, .completed] where status != closed {
            #expect(throws: DomainValidationError.invalidState("plan transition")) {
                _ = try NativePlanLifecycle.transition(target, to: status, reason: nil, at: fixture.instant)
            }
        }
        #expect(throws: DomainValidationError.invalidState("plan transition")) {
            _ = try NativePlanLifecycle.complete(
                target, read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        }
        for status in [NativePlanStatus.active, .draft] {
            #expect(
                try NativePlanLifecycle.transition(target, to: status, reason: nil, at: fixture.instant).status
                    == status)
        }
    }

    @Test func anUnpaidStageBlocksCompletionWhenEachCostIsOptional() throws {
        let stage = NativePlanStage(name: "Payment", amount: try eur("100"))
        let target = NativePlan(
            name: "Move", kind: .relocation, status: .active,
            costs: [.init(name: "Extra", required: false, price: try eur("100"))], stages: [stage],
            createdAt: fixture.instant, updatedAt: fixture.instant)
        let check = try NativePlanLifecycle.completion(target, read: fixture.read(book), cutoff: fixture.day)
        #expect(check.unsettledStages == [stage.id])
        #expect(!check.canComplete)
    }

    private func run(_ scenario: NativePlanScenario, _ target: NativePlan, rates: [ExchangeRateBasis] = [])
        throws -> NativePlanScenarioResult
    {
        try NativePlanScenarioRun.evaluate(
            scenario, plan: target, plans: [target], read: fixture.read(book),
            market: .init(cutoff: fixture.day, rates: rates, reporting: .eur))
    }

    @Test func anOptionWithoutStagesIsDueOnTheTargetDate() throws {
        let cheap = NativePlanOption(name: "Cheap", costs: [.init(name: "Unit", price: try eur("500"))])
        let dear = NativePlanOption(name: "Dear", costs: [.init(name: "Unit", price: try eur("5000"))])
        var target = NativePlan(
            name: "Move", kind: .relocation, status: .active, targetDate: try fixture.day.adding(days: 10),
            options: [cheap, dear], selectedOption: cheap.id, createdAt: fixture.instant, updatedAt: fixture.instant)
        let saved = try run(.init(name: "Saved", floor: eur("0")), target)
        #expect(try saved.end == eur("100"))
        #expect(saved.complete)
        let other = try run(.init(name: "Dear", floor: eur("0"), option: dear.id), target)
        #expect(try other.minimum == eur("-4400"))
        #expect(try other.shortfall == eur("4400"))
        target.targetDate = nil
        let undated = try run(.init(name: "Undated", floor: eur("0")), target)
        #expect(!undated.complete)
        #expect(try undated.end == eur("600"))
    }

    @Test func aFloorInAnotherCurrencyIsConvertedOrRefused() throws {
        let target = plan(stages: [
            .init(name: "Bill", amount: try eur("590"), dueDate: try fixture.day.adding(days: 5))
        ])
        let scenario = NativePlanScenario(name: "Floor", floor: try Money("22", currency: .usd))
        #expect(throws: DomainValidationError.missingReference("scenario floor rate")) { _ = try run(scenario, target) }
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.5"),
            provenance: .init(source: "Manual", date: fixture.day, manualOverride: true))
        #expect(try run(scenario, target, rates: [rate]).shortfall == eur("1"))
    }

    @Test func aReviewedPlanUseNeedsAKnownTimeZone() throws {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let use = try FundingUse(
            metadata: metadata, allocation: .init(spaceID: fixture.space, id: .init()), money: eur("1"),
            kind: .released(confirmedProtectedRelease: true))
        let read = try fixture.read(book)
        #expect(throws: DomainValidationError.invalidValue("funding financial timezone")) {
            _ = try ReviewedPlanFundingUse(
                basis: read.basis, cutoff: fixture.day, currency: .eur, use: use, timeZoneIdentifier: "Not/AZone")
        }
    }
}
