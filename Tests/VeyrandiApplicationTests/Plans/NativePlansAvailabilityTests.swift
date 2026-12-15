import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlansAvailabilityTests {
    let fixture: NativeEntryFixture
    let book: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
    }

    private var context: NativePlanFundingContext {
        .init(cutoff: fixture.day, timeZoneIdentifier: "UTC", deviceID: fixture.device, at: fixture.instant)
    }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func plan(
        costs: [NativePlanCost] = [], stages: [NativePlanStage] = [], options: [NativePlanOption] = [],
        estimate: Money? = nil
    ) -> NativePlan {
        NativePlan(
            name: "Move", kind: .relocation, status: .active, estimate: estimate, costs: costs, stages: stages,
            options: options, createdAt: fixture.instant, updatedAt: fixture.instant)
    }

    private var brokenPlan: NativePlan {
        plan(costs: [.init(name: "Broken", quantity: -1, price: try? eur("5"))])
    }

    private func funded(_ target: NativePlan, _ amount: String) throws -> LedgerBook {
        var ready = book
        if let command = try NativePlanFundingPreparation.owner(
            target, read: fixture.read(ready), deviceID: fixture.device, at: fixture.instant)
        {
            ready = try ready.applying(command, at: fixture.instant).book
        }
        let prepared = try NativePlanFundingPreparation.assign(
            target, amount: eur(amount), source: .pool, read: fixture.read(ready), context: context)
        return try ready.applying(prepared.command, at: fixture.instant).book
    }

    @Test func evaluatedFiguresMatchTheThrowingCallOrAreNilForAnInvalidPlan() throws {
        let target = plan(costs: [.init(name: "Phone", price: try eur("100"))])
        let read = try fixture.read(book)
        let figures = try #require(
            NativePlanAnalysis.figures(target, read: read, cutoff: fixture.day, rates: [], reporting: .eur))
        #expect(try figures.cost.cash == eur("100"))
        let broken = NativePlanAnalysis.figures(
            brokenPlan, read: read, cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(broken == nil)
    }

    @Test func portfolioCountsActivePlansOrIsNilWhenOnePlanFails() throws {
        let read = try fixture.read(book)
        let first = plan(costs: [.init(name: "Phone", price: try eur("100"))])
        let second = plan(costs: [.init(name: "Desk", price: try eur("50"))])
        let portfolio = try #require(
            NativePlanAnalysis.portfolioResult(
                [first, second], read: read, cutoff: fixture.day, rates: [], reporting: .eur))
        #expect(portfolio.count == 2)
        #expect(try portfolio.estimated == eur("150"))
        let broken = NativePlanAnalysis.portfolioResult(
            [first, brokenPlan], read: read, cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(broken == nil)
    }

    @Test func comparisonListsEachOptionOrIsNilForAnInvalidPlan() throws {
        let cheap = NativePlanOption(name: "Cheap", costs: [.init(name: "Unit", price: try eur("500"))])
        let dear = NativePlanOption(name: "Dear", costs: [.init(name: "Unit", price: try eur("5000"))])
        let read = try fixture.read(book)
        let comparison = try #require(
            NativePlanComparison.result(
                plan(options: [cheap, dear]), read: read, cutoff: fixture.day, rates: [], reporting: .eur))
        #expect(comparison.rows.map(\.name) == ["Cheap", "Dear"])
        let bad = try eur("1")
        let broken = NativePlanComparison.result(
            plan(options: [NativePlanOption(name: "Bad", costs: [.init(name: "Unit", quantity: -1, price: bad)])]),
            read: read, cutoff: fixture.day, rates: [], reporting: .eur)
        #expect(broken == nil)
    }

    @Test func heldMoneyFollowsTheAssignmentAndZeroIsNotPositive() throws {
        let target = plan(estimate: try eur("500"))
        let ready = try funded(target, "300")
        let readyRead = try fixture.read(ready)
        let three = try eur("300")
        #expect(
            NativePlanFundingPreparation.heldAmount(target, currency: .eur, read: readyRead, cutoff: fixture.day)
                == three)
        #expect(
            NativePlanFundingPreparation.heldPositive(target, currency: .eur, read: readyRead, cutoff: fixture.day)
                == three)
        let bookRead = try fixture.read(book)
        let zero = try eur("0")
        #expect(
            NativePlanFundingPreparation.heldAmount(target, currency: .eur, read: bookRead, cutoff: fixture.day)
                == zero)
        #expect(
            NativePlanFundingPreparation.heldPositive(target, currency: .eur, read: bookRead, cutoff: fixture.day)
                == nil)
    }

    @Test func foreignReserveNeedsARateButCanBeReleasedInItsOwnCurrency() throws {
        var target = plan(estimate: try eur("500"))
        let ready = try funded(target, "300")
        let read = try fixture.read(ready)
        target.estimate = try Money("500", currency: .usd)
        let summary = try NativePlanAnalysis.portfolio(
            [target], read: read, cutoff: fixture.day, rates: [], reporting: .usd)
        let figures = try #require(summary.plans[target.id])
        #expect(summary.partial)
        #expect(figures.assigned == nil)
        #expect(figures.extra == nil)
        #expect(figures.shortage == nil)
        let reserves = try NativePlanFundingPreparation.heldBalances(
            target, currency: .usd, read: read, cutoff: fixture.day)
        #expect(try reserves == [eur("300")])
        let release = try NativePlanFundingPreparation.releaseBalances(
            target, amounts: reserves, read: read, context: context)
        let released = try ready.applying(release.command, at: fixture.instant).book
        let after = try NativePlanAnalysis.portfolio(
            [target], read: fixture.read(released), cutoff: fixture.day, rates: [], reporting: .usd)
        #expect(!after.partial)
        #expect(after.plans[target.id]?.shortage == target.estimate)
    }

    @Test func releasingNeedsHeldMoney() throws {
        let target = plan(estimate: try eur("500"))
        let ready = try funded(target, "300")
        let prepared = NativePlanFundingPreparation.releasePrepared(
            target, amount: try eur("100"), read: try fixture.read(ready), context: context)
        #expect(prepared != nil)
        let unfunded = NativePlanFundingPreparation.releasePrepared(
            target, amount: try eur("100"), read: try fixture.read(book), context: context)
        #expect(unfunded == nil)
    }

    @Test func unassignedMoneyMatchesTheFundingEngine() throws {
        let target = plan(estimate: try eur("500"))
        let ready = try funded(target, "300")
        let read = try fixture.read(ready)
        let before = try #require(
            NativePlanFundingPreparation.unassigned(read: try fixture.read(book), cutoff: fixture.day, currency: .eur))
        let after = try #require(
            NativePlanFundingPreparation.unassigned(read: read, cutoff: fixture.day, currency: .eur))
        #expect(try before.subtracting(after) == eur("300"))
    }

    @Test func completionReportsTheOpenStagesOrIsNilForAnInvalidPlan() throws {
        let stage = NativePlanStage(name: "Payment", amount: try eur("100"))
        let target = NativePlan(
            name: "Move", kind: .relocation, status: .active,
            costs: [.init(name: "Extra", required: false, price: try eur("100"))], stages: [stage],
            createdAt: fixture.instant, updatedAt: fixture.instant)
        let read = try fixture.read(book)
        let check = try #require(NativePlanLifecycle.completionResult(target, read: read, cutoff: fixture.day))
        #expect(check.unsettledStages == [stage.id])
        #expect(NativePlanLifecycle.completionResult(brokenPlan, read: read, cutoff: fixture.day) == nil)
    }

    @Test func firstUnpaidStageSkipsPaidStages() throws {
        let paid = NativePlanStage(name: "Deposit", amount: try eur("100"))
        let open = NativePlanStage(name: "Final", amount: try eur("200"))
        let target = plan(stages: [paid, open])
        let found = NativePlanRecords.firstUnpaidStage(
            target, paidByStage: [paid.id: try eur("100"), open.id: try eur("50")])
        #expect(found?.stage.id == open.id)
        #expect(found?.left == (try eur("150")))
        let settled = NativePlanRecords.firstUnpaidStage(
            target, paidByStage: [paid.id: try eur("100"), open.id: try eur("200")])
        #expect(settled == nil)
    }

    @Test func linkingNeedsAKnownPlanAndRecord() throws {
        let stage = NativePlanStage(name: "Final", amount: try eur("200"))
        let target = plan(stages: [stage])
        let link = NativePlanRecords.newRecordLink(
            .init(), payment: .init(plan: target.id, stage: stage.id), plans: [target], read: try fixture.read(book),
            context: context)
        #expect(link == nil)
    }

    @Test func scenarioResultNeedsARateForAForeignFloor() throws {
        let option = NativePlanOption(name: "Cheap", costs: [.init(name: "Unit", price: try eur("500"))])
        let target = NativePlan(
            name: "Move", kind: .relocation, status: .active, targetDate: try fixture.day.adding(days: 10),
            options: [option], selectedOption: option.id, createdAt: fixture.instant, updatedAt: fixture.instant)
        let market = NativePlanScenarioMarket(cutoff: fixture.day, rates: [], reporting: .eur)
        let read = try fixture.read(book)
        let saved = try #require(
            NativePlanScenarioRun.result(
                .init(name: "Saved", floor: try eur("0")), plan: target, plans: [target], read: read, market: market))
        #expect(saved.complete)
        let foreign = NativePlanScenarioRun.result(
            .init(name: "Dollar", floor: try Money("22", currency: .usd)), plan: target, plans: [target], read: read,
            market: market)
        #expect(foreign == nil)
    }

    @Test func duplicatingAndTemplatingNeedAValidName() throws {
        let source = plan(costs: [.init(name: "Phone", price: try eur("100"))])
        let copy = try #require(NativePlanTemplates.duplicated(source, name: "Copy", at: fixture.instant))
        #expect(copy.name == "Copy")
        #expect(copy.id != source.id)
        #expect(NativePlanTemplates.duplicated(source, name: " ", at: fixture.instant) == nil)
        let template = NativePlanTemplate(name: "Phone", kind: .purchase, estimate: try eur("100"))
        let created = try #require(NativePlanTemplates.created(from: template, at: fixture.instant))
        #expect(created.name == "Phone")
        #expect(created.estimate == (try eur("100")))
        let nameless = NativePlanTemplate(name: " ", kind: .purchase)
        #expect(NativePlanTemplates.created(from: nameless, at: fixture.instant) == nil)
    }

    @Test func filtersAreValidOnlyWhenTheRangeIsOrdered() throws {
        let later = try fixture.day.adding(days: 3)
        #expect(NativePlanDiscovery.Filters(from: fixture.day, through: later).isValid)
        #expect(NativePlanDiscovery.Filters().isValid)
        #expect(!NativePlanDiscovery.Filters(from: later, through: fixture.day).isValid)
    }

    @Test func purchaseTotalAddsFeesInTheSameCurrencyOnly() throws {
        let priced = NativePlanPurchase(quantity: 2, price: try eur("10"), fees: try eur("1"), feesIncluded: false)
        #expect(priced.availableTotal() == (try eur("21")))
        let mixed = NativePlanPurchase(
            quantity: 2, price: try eur("10"), fees: try Money("1", currency: .usd), feesIncluded: false)
        #expect(mixed.availableTotal() == nil)
    }

    @Test func stagesTotalSumsOneCurrencyOnly() throws {
        let one = NativePlanStage(name: "One", amount: try eur("10"))
        let two = NativePlanStage(name: "Two", amount: try eur("5"))
        #expect(plan(stages: [one, two]).stagesTotal == (try eur("15")))
        #expect(plan().stagesTotal == nil)
        let dollars = NativePlanStage(name: "Dollars", amount: try Money("5", currency: .usd))
        #expect(plan(stages: [one, dollars]).stagesTotal == nil)
    }
}
