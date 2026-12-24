import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeDebtCourseTests {
    private let day: FinancialDate
    private var scenario: NativeDebtScenario

    init() throws {
        scenario = try NativeDebtScenario(fixture: NativeEntryFixture())
        day = scenario.fixture.day
    }

    private func quantity(_ value: String) throws -> ExactQuantity {
        try MoneyCalculations.quantity(scenario.eur(value))
    }

    private func course(_ id: EntityID<Debt>) throws -> NativeDebtCourse {
        let plan = try scenario.plan(id)
        return try NativeDebtCourse.evaluate(
            plan, position: scenario.position(id, on: day),
            timeline: NativeDebtPaymentTimeline.evaluate(plan, read: scenario.read, cutoff: day), cutoff: day)
    }

    @Test func aPlannedDebtStepsDownToZeroFromWhatIsLeft() throws {
        var scenario = scenario
        let id = try scenario.debt("Loan", principal: "1000", minimum: "250", opened: day.adding(days: -60))
        _ = try scenario.repay(id, principal: "300", on: day.adding(days: -10))
        let course = try Self(scenario).course(id)
        #expect(course.borrowed == (try quantity("1000")))
        #expect(course.repaid == (try quantity("300")))
        #expect(course.recorded.map(\.date) == [try day.adding(days: -10)])
        #expect(course.recorded.map(\.left) == [try quantity("700")])
        #expect(try course.planned.map(\.left) == [quantity("450"), quantity("200"), quantity("0")])
        #expect(course.planned.allSatisfy { $0.date > day })
    }

    @Test func aWaiverLowersTheDebtAndIsNotRepaid() throws {
        var scenario = scenario
        let id = try scenario.debt("Loan", principal: "1000")
        let zero = try scenario.eur("0")
        try scenario.commit(
            NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: .init(), principal: scenario.eur("400"), interest: zero, fees: zero, date: day,
                reason: "Agreed", context: scenario.change()
            ).command)
        let course = try Self(scenario).course(id)
        #expect(course.repaid == (try quantity("0")))
        #expect(course.recorded.map(\.left) == [try quantity("600")])
    }

    @Test func aWaiverAfterTheCutoffIsAPlannedStep() throws {
        var scenario = scenario
        let id = try scenario.debt("Loan", principal: "1000", minimum: "250", opened: day.adding(days: -60))
        let zero = try scenario.eur("0")
        try scenario.commit(
            NativeDebtSettlementChangePreparation.waiver(
                debt: id, settlementID: .init(), principal: scenario.eur("400"), interest: zero, fees: zero, date: day,
                reason: "Agreed", context: scenario.change()
            ).command)
        let cutoff = try day.adding(days: -5)
        let plan = try scenario.plan(id)
        let course = try NativeDebtCourse.evaluate(
            plan, position: scenario.position(id, on: cutoff),
            timeline: NativeDebtPaymentTimeline.evaluate(plan, read: scenario.read, cutoff: cutoff), cutoff: cutoff)
        #expect(course.recorded.isEmpty)
        #expect(course.planned.contains { $0.date == day })
        #expect(course.planned.last?.left == (try quantity("0")))
    }

    @Test func aDebtWithInterestStepsDownToZero() throws {
        var scenario = scenario
        let id = try scenario.debt("Loan", principal: "1000", rate: "0.12", minimum: "250")
        let course = try Self(scenario).course(id)
        #expect(course.planned.count > 3)
        #expect(course.planned.last?.left == (try quantity("0")))
    }

    @Test func aReversedPaymentLeavesNoStep() throws {
        var scenario = scenario
        let id = try scenario.debt("Loan", principal: "1000")
        let settlement = try scenario.repay(id, principal: "300")
        try scenario.commit(
            NativeDebtSettlementChangePreparation.reversal(
                debt: id, settlement: settlement, reason: "Wrong account", context: scenario.change()
            ).command)
        let course = try Self(scenario).course(id)
        #expect(course.recorded.isEmpty)
        #expect(course.repaid == (try quantity("0")))
    }

    @Test func aPlanThatDoesNotClearTheDebtHasNoForecast() throws {
        var scenario = scenario
        let id = try scenario.debt("Loan", principal: "100000", rate: "0.24", minimum: "1")
        #expect(try Self(scenario).course(id).planned.isEmpty)
    }

    @Test func equalPaymentsInConsecutiveMonthsAreOneRun() throws {
        var scenario = scenario
        let id = try scenario.debt("Loan", principal: "1100", minimum: "250")
        let plan = try scenario.plan(id)
        let runs = try #require(
            try NativeDebtPaymentTimeline.evaluate(plan, read: scenario.read, cutoff: day)
        ).runs
        #expect(runs.map(\.count) == [4, 1])
        #expect(try runs.map(\.amount) == [scenario.eur("250"), scenario.eur("100")])
        #expect(runs[0].first < runs[0].last)
        #expect(runs[1].first == runs[1].last)
    }
}

extension NativeDebtCourseTests {
    fileprivate init(_ scenario: NativeDebtScenario) {
        self.scenario = scenario
        day = scenario.fixture.day
    }
}
