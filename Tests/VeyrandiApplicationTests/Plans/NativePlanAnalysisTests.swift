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
        // Each line is 10.865855 USD: 21.73171 rounds to 21.73, and two rounded lines would give 21.74.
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
}
