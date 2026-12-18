import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativePlanAnalysisTests {
    let fixture: NativeEntryFixture
    let read: FinancialEngineRead

    init() throws {
        fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        read = try fixture.read(book)
    }

    private func eur(_ text: String) throws -> Money { try Money(text, currency: .eur) }

    private func plan(
        costs: [NativePlanCost] = [], stages: [NativePlanStage] = [], estimate: Money? = nil
    ) -> NativePlan {
        NativePlan(
            name: "Move", kind: .relocation, status: .active, estimate: estimate, costs: costs, stages: stages,
            createdAt: fixture.instant, updatedAt: fixture.instant)
    }

    private func figures(_ value: NativePlan, read: FinancialEngineRead? = nil) throws -> NativePlanFigures {
        try NativePlanAnalysis.evaluate(value, read: read ?? self.read, cutoff: fixture.day, rates: [], reporting: .eur)
    }

    @Test func quantityTimesPriceAndSeparateDeliveryAddUp() throws {
        let delivery = NativePlanCost(name: "Delivery", kind: .delivery, price: try eur("20"))
        let item = NativePlanCost(name: "Phone", quantity: 2, price: try eur("100"))
        #expect(try figures(plan(costs: [item, delivery])).cost.cash == eur("220"))
        var included = delivery
        included.includedInPrice = true
        let result = try figures(plan(costs: [item, included])).cost
        #expect(try result.cash == eur("200"))
        #expect(result.complete)
    }

    @Test func convertedLinesAreSummedExactlyAndRoundedOnce() throws {
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("1.0855"),
            provenance: .init(source: "Manual", date: fixture.day, manualOverride: true))
        let costs = try [NativePlanCost(name: "One", price: eur("10.01")), .init(name: "Two", price: eur("10.01"))]
        let result = try NativePlanAnalysis.evaluate(
            plan(costs: costs), read: read, cutoff: fixture.day, rates: [rate], reporting: .usd)
        #expect(try result.cost.cash == Money("21.73", currency: .usd))
    }

    @Test func refundableDepositNeedsCashButIsNotConsumed() throws {
        let result = try figures(
            plan(
                costs: [
                    .init(name: "Transport", price: eur("400")), .init(name: "Service", price: eur("250")),
                ],
                stages: [.init(name: "Deposit", kind: .deposit, amount: eur("600"), refundable: true)])
        ).cost
        #expect(try result.cash == eur("1250"))
        #expect(try result.consumed == eur("650"))
        #expect(try result.refundable == eur("600"))
    }

    @Test func unknownPriceKeepsTheKnownAmountAndIsNeverComplete() throws {
        let result = try figures(
            plan(costs: [.init(name: "Known", price: eur("70")), .init(name: "Unknown", price: nil)])
        )
        #expect(try result.cost.cash == eur("70"))
        #expect(!result.cost.complete)
        #expect(result.nextAction == .setPrice)
        let unknown = try figures(plan())
        #expect(unknown.cost.cash == nil)
        #expect(!unknown.cost.complete)
    }

    @Test func statedEstimateIsTheCostOfAPlanWithNoCosts() throws {
        let result = try figures(plan(estimate: eur("90")))
        #expect(try result.cost.cash == eur("90"))
        #expect(result.cost.complete)
        #expect(try result.stillToPay == eur("90"))
        #expect(result.shortage == result.stillToPay)
    }

    @Test func nextActionAndRecordPaymentSkipWaivedStages() throws {
        let tomorrow = try fixture.day.adding(days: 1)
        let waived = NativePlanStage(name: "First", amount: try eur("90"), dueDate: tomorrow)
        var value = plan(stages: [waived], estimate: waived.amount)
        value.waivedStages.insert(waived.id)
        #expect(try figures(value).nextAction != .pay(stage: waived.id, day: tomorrow))
        #expect(try NativePlanRecords.firstUnpaid(value, paidByStage: [:]) == nil)
        let later = try tomorrow.adding(days: 1)
        let open = NativePlanStage(name: "Second", amount: try eur("45"), dueDate: later)
        value.stages.append(open)
        #expect(try figures(value).nextAction == .pay(stage: open.id, day: later))
        #expect(try NativePlanRecords.firstUnpaid(value, paidByStage: [:])?.stage == open)
    }

    @Test func requiredAndOptionalCostsAreSeparateFigures() throws {
        let result = try figures(
            plan(costs: [
                .init(name: "Item", price: eur("100")), .init(name: "Case", required: false, price: eur("15")),
            ])
        ).cost
        #expect(try result.required == eur("100"))
        #expect(try result.optional == eur("15"))
        #expect(try result.cash == eur("115"))
    }

    @Test func missingRateQualifiesTheEstimateInsteadOfDroppingToZero() throws {
        let result = try figures(
            plan(costs: [
                .init(name: "Local", price: eur("100")),
                .init(name: "Foreign", price: Money("50", currency: .usd)),
            ])
        ).cost
        #expect(!result.complete)
        #expect(try result.cash == eur("100"))
    }

    @Test func portfolioCountsActiveAndOnHoldAndQualifiesAMissingPrice() throws {
        func make(_ status: NativePlanStatus, _ estimate: Money?) -> NativePlan {
            NativePlan(
                name: "P", kind: .purchase, status: status, estimate: estimate, createdAt: fixture.instant,
                updatedAt: fixture.instant)
        }
        let priced = [make(.active, try eur("10.50")), make(.onHold, try eur("2")), make(.cancelled, try eur("99"))]
        func portfolio(_ plans: [NativePlan]) throws -> NativePlanPortfolio {
            try NativePlanAnalysis.portfolio(plans, read: read, cutoff: fixture.day, rates: [], reporting: .eur)
        }
        let result = try portfolio(priced)
        #expect(result.count == 2)
        #expect(try result.estimated == eur("12.50"))
        #expect(!result.partial)
        #expect(result.plans.count == 3)
        #expect(try portfolio(priced + [make(.active, nil)]).partial)
        let mixed = try portfolio([make(.active, try eur("1")), make(.active, Money("1", currency: .usd))])
        #expect(mixed.partial, "A missing rate never adds another currency as if it were converted.")
        #expect(try mixed.estimated == eur("1"))
        #expect(try portfolio([]).estimated == eur("0"))
    }

    @Test func portfolioNamesTheDraftsItLeavesOutWithTheirAmount() throws {
        func make(_ status: NativePlanStatus, _ estimate: Money?) -> NativePlan {
            NativePlan(
                name: "P", kind: .purchase, status: status, estimate: estimate, createdAt: fixture.instant,
                updatedAt: fixture.instant)
        }
        func portfolio(_ plans: [NativePlan]) throws -> NativePlanPortfolio {
            try NativePlanAnalysis.portfolio(plans, read: read, cutoff: fixture.day, rates: [], reporting: .eur)
        }
        let waiting = try portfolio([make(.draft, try eur("1200"))])
        #expect(waiting.count == .zero)
        #expect(try waiting.estimated == eur("0"))
        #expect(waiting.drafts == 1)
        #expect(try waiting.draftsEstimated == eur("1200"))
        let mixed = try portfolio([
            make(.active, try eur("10")), make(.draft, try eur("5")), make(.draft, try eur("7")),
        ])
        #expect(try mixed.estimated == eur("10"))
        #expect(try mixed.stillToPay == eur("10"))
        #expect(mixed.drafts == 2)
        #expect(try mixed.draftsEstimated == eur("12"))
        let unpriced = try portfolio([make(.draft, try eur("5")), make(.draft, nil)])
        #expect(unpriced.drafts == 2)
        #expect(unpriced.draftsEstimated == nil, "A draft without a price gives no sum.")
        let foreign = try portfolio([make(.draft, try eur("5")), make(.draft, Money("5", currency: .usd))])
        #expect(foreign.draftsEstimated == nil, "A draft without a rate is never added as if it were converted.")
        let accepted = try portfolio([make(.active, try eur("1"))])
        #expect(accepted.drafts == 0)
        #expect(accepted.draftsEstimated == nil, "With no drafts there is no draft amount.")
    }
}

struct NativePlanDatedDepositTests {
    @Test func paymentsAndSettlementsUseTheirFinancialDatesAndLiveRecords() throws {
        let data = try NativePlanDepositLinkTests()
        let source = data.fixture
        let tomorrow = try source.day.adding(days: 1)
        let command = try NativeDeposit.prepare(
            .returned, of: data.deposit, amount: source.eur("100"), on: tomorrow, book: data.ledger,
            stamp: (source.device, source.later), operationID: UUID())
        let ledger = try data.ledger.applying(command, at: source.later).book
        let returned = try #require(ledger.events.first { $0.dates.financialDate == tomorrow })
        let plan = try data.link(data.deposit, "400", .payment, to: data.plan)
        let linked = try NativePlanRecords.link(
            .init(returned, amount: source.eur("100"), stage: data.stage.id, role: .depositReturned),
            plan: plan, plans: [plan], read: source.base.read(ledger),
            context: .init(cutoff: tomorrow, timeZoneIdentifier: "UTC", deviceID: source.device, at: source.later)
        ).plan
        func figures(on day: FinancialDate, in book: LedgerBook) throws -> NativePlanFigures {
            try NativePlanAnalysis.evaluate(
                linked, read: source.base.read(book), cutoff: day, rates: [], reporting: .eur)
        }
        let before = try figures(on: source.day.adding(days: -1), in: ledger)
        #expect(try before.paid == source.eur("0"))
        #expect(before.paidByStage.isEmpty)
        #expect(try NativePlanRecords.firstUnpaid(linked, paidByStage: before.paidByStage)?.left == source.eur("600"))
        #expect(try before.exposure == source.eur("0"))
        let now = try figures(on: source.day, in: ledger)
        #expect(try now.paid == source.eur("400"))
        #expect(try now.paidByStage[data.stage.id] == source.eur("400"))
        #expect(try now.exposure == source.eur("400"))
        #expect(try figures(on: tomorrow, in: ledger).exposure == source.eur("300"))
        let trash = try LedgerCommand(
            identity: .init(
                payloadDigest: "trash return",
                expectedRevisions: [
                    .init(target: .event(source.reference(returned)), revision: returned.metadata.revision)
                ]),
            operations: [.trashEvents([returned.id])], authorDeviceID: source.device)
        let after = try figures(on: tomorrow, in: ledger.applying(trash, at: source.later).book)
        #expect(try after.exposure == source.eur("400"))
        #expect(after.inactivePayments.map(\.reason) == [.removedRecord])
    }

    @Test func missingPaymentRateWithholdsTotalsEvenWhenAnotherPaymentHasARate() throws {
        let source = try NativeRecordFixture()
        let foreign = try source.event(.expense, "25")
        let metadata = try source.metadata
        let account = try Account(metadata: metadata, name: "USD", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: .init(spaceID: source.space, id: account.id), currency: .usd)
        let amount = try Money("10", currency: .usd)
        let part = try EventComponent(metadata: metadata, purpose: .expense, amount: amount)
        let move = try AccountMovement(
            metadata: metadata, component: .init(spaceID: source.space, id: part.id), unit: unit,
            amount: amount.negated())
        let local = try LedgerEvent(
            metadata: metadata, dates: foreign.dates, content: .init(components: [part], movements: [move]))
        let command = try source.base.command("local", [.account(account), .unit(unit), .event(local)])
        let read = try source.base.read(source.book([foreign]).applying(command, at: source.later).book)
        let context = NativePlanFundingContext(
            cutoff: source.day, timeZoneIdentifier: "UTC", deviceID: source.device, at: source.later)
        var plan = NativePlan(
            name: "Move", kind: .relocation, status: .active, estimate: try Money("100", currency: .usd),
            createdAt: source.base.instant, updatedAt: source.base.instant)
        for (draft, share) in [(foreign, try source.eur("25")), (local, amount)] {
            let event = try source.current(draft, in: read.ledger)
            plan = try NativePlanRecords.link(
                .init(event, amount: share, stage: nil, role: .payment), plan: plan, plans: [plan],
                read: read, context: context
            ).plan
            let summary = try NativePlanAnalysis.portfolio(
                [plan], read: read, cutoff: source.day, rates: [], reporting: .usd)
            let detail = try #require(summary.plans[plan.id])
            #expect(detail.paid == nil)
            #expect(detail.stillToPay == nil)
            #expect(detail.shortage == nil)
            #expect(detail.nextAction == nil)
            #expect(summary.partial)
        }
        let rate = try ExchangeRateBasis(
            pair: .init(source: .eur, destination: .usd), rate: ExactDecimal("2"),
            provenance: .init(source: "Manual", date: source.day, manualOverride: true))
        let summary = try NativePlanAnalysis.portfolio(
            [plan], read: read, cutoff: source.day, rates: [rate], reporting: .usd)
        #expect(!summary.partial)
        #expect(try summary.paid == Money("60", currency: .usd))
        #expect(try summary.stillToPay == Money("40", currency: .usd))
    }

    @Test func unconvertedDepositIsUnavailableInBothThePlanAndThePortfolio() throws {
        let data = try NativePlanDepositLinkTests()
        let plan = try data.link(data.deposit, "400", .payment, to: data.plan)
        let summary = try NativePlanAnalysis.portfolio(
            [plan], read: data.fixture.base.read(data.ledger), cutoff: data.fixture.day, rates: [], reporting: .usd)
        let detail = try #require(summary.plans[plan.id])
        #expect(detail.exposure == nil)
        #expect(detail.stillToPay == nil)
        #expect(summary.exposure == nil)
        #expect(summary.partial)
    }
}
