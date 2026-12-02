import Testing
import VeyrandiCore

@Suite("Financial independence delay")
struct IndependenceDelayTests {
    private func inputs(
        spending: Double = 24_000, saving: Double = 20_000, savings: Double = 100_000, rate: Double = 0.04,
        real: Double = 0
    ) -> IndependenceInputs {
        IndependenceInputs(spending: spending, saving: saving, savings: savings, withdrawalRate: rate, realReturn: real)
    }

    @Test func oneTimeCostWithZeroRealReturn() throws {
        let delay = try IndependenceEngine.delay(inputs: inputs(), cost: .once(2_000)).get()
        #expect(delay.without.target == 600_000)
        #expect(delay.without.years == 25)
        #expect(abs(delay.years - 0.1) < 1e-12)
    }

    @Test func costLeavesSavingsAboveTheTarget() throws {
        let delay = try IndependenceEngine.delay(inputs: inputs(savings: 650_000), cost: .once(2_000)).get()
        #expect(delay.with.target == 600_000)
        #expect(delay.without.years == 0)
        #expect(delay.with.years == 0)
        #expect(delay.years == 0)
    }

    @Test func costTakesSavingsBelowTheTarget() throws {
        let delay = try IndependenceEngine.delay(inputs: inputs(savings: 650_000), cost: .once(60_000)).get()
        #expect(delay.without.years == 0)
        #expect(delay.years == 0.5)
    }

    @Test func reachableTargetAtANegativeReturn() throws {
        let delay = try IndependenceEngine.delay(
            inputs: inputs(spending: 4, saving: 20, savings: 100, real: -0.1), cost: .once(10)
        ).get()
        #expect(delay.without.target == 100)
        #expect(delay.without.years == 0)
        #expect(abs(delay.years - 0.904_610) < 1e-5)
    }

    @Test func positiveReturnMatchesTheYearByYearBalance() throws {
        let scenario = try IndependenceEngine.scenario(inputs(savings: 0, real: 0.05)).get()
        var balance = 0.0
        var years = 0
        while balance < 600_000 {
            balance = balance * 1.05 + 20_000
            years += 1
        }
        #expect(scenario.years > Double(years - 1) && scenario.years <= Double(years))
    }

    @Test func yearlyCostRaisesSpendingAndLowersSaving() throws {
        let delay = try IndependenceEngine.delay(inputs: inputs(), cost: .yearly(1_000)).get()
        #expect(delay.with.target == 625_000)
        #expect(delay.with.years == 525_000.0 / 19_000)
        #expect(delay.years == 525_000.0 / 19_000 - 25)
    }

    @Test func invalidWithdrawalRateHasNoTarget() {
        #expect(IndependenceEngine.delay(inputs: inputs(rate: 0), cost: .once(2_000)) == .failure(.noWithdrawalRate))
    }

    @Test func targetReachedOnlyInTheLimitIsUnavailable() {
        let limit = inputs(spending: 8, saving: 20, savings: 0, real: -0.1)
        #expect(IndependenceEngine.scenario(limit) == .failure(.unreachable))
        #expect(IndependenceEngine.delay(inputs: limit, cost: .once(1)) == .failure(.unreachable))
    }

    @Test func noPositiveSavingIsUnavailable() {
        #expect(IndependenceEngine.delay(inputs: inputs(saving: 0), cost: .once(2_000)) == .failure(.noSaving))
    }

    @Test func recurringCostThatTakesAllSavingIsUnavailable() {
        #expect(IndependenceEngine.delay(inputs: inputs(), cost: .yearly(20_000)) == .failure(.noSaving))
    }

    @Test func oneTimeCostThatMakesTheWithCostScenarioUnreachable() throws {
        let negative = inputs(spending: 10, saving: 20, savings: 260, real: -0.1)
        let without = try IndependenceEngine.scenario(negative).get()
        #expect(without.target == 250 && without.years == 0)
        #expect(IndependenceEngine.delay(inputs: negative, cost: .once(20)) == .failure(.unreachable))
    }

    @Test(arguments: [
        (
            IndependenceInputs(spending: .nan, saving: 1, savings: 0, withdrawalRate: 0.04, realReturn: 0),
            IndependenceGap.notFinite
        ),
        (
            IndependenceInputs(spending: -1, saving: 1, savings: 0, withdrawalRate: 0.04, realReturn: 0),
            .negativeSpending
        ),
        (IndependenceInputs(spending: 1, saving: -1, savings: 0, withdrawalRate: 0.04, realReturn: 0), .noSaving),
        (
            IndependenceInputs(spending: 1, saving: 1, savings: 0, withdrawalRate: -0.04, realReturn: 0),
            .noWithdrawalRate
        ),
        (
            IndependenceInputs(spending: 1, saving: 1, savings: 0, withdrawalRate: 0.04, realReturn: -1),
            .returnAtOrBelowTotalLoss
        ),
        (
            IndependenceInputs(spending: 1, saving: 1, savings: .infinity, withdrawalRate: 0.04, realReturn: 0),
            .notFinite
        ),
    ])
    func invalidInputsAreUnavailable(inputs: IndependenceInputs, gap: IndependenceGap) {
        #expect(IndependenceEngine.delay(inputs: inputs, cost: .once(1)) == .failure(gap))
    }

    @Test func invalidCostIsUnavailable() {
        #expect(IndependenceEngine.delay(inputs: inputs(), cost: .once(-1)) == .failure(.negativeCost))
        #expect(IndependenceEngine.delay(inputs: inputs(), cost: .yearly(.nan)) == .failure(.notFinite))
    }
}
