import Foundation
import Testing
import VeyrandiCore

/// Deposit scenarios through `DepositEngine.evaluate`, with hand-computed expectations.
struct DepositScenarioTests {
    struct Scenario {
        let metadata: RecordMetadata
        let agreement: DepositAgreement
        let input: DepositCalculationInput

        func evaluate(
            cutoff: FinancialDate, closeEarly: Bool = false
        ) throws -> FinancialCalculationResult<DepositScenario> {
            let context = try CapitalCalculationFixture.context(metadata: metadata, cutoff: cutoff)
            return try DepositEngine.evaluate(
                input, context: context, currentBasis: context.basis, closeEarly: closeEarly)
        }
    }

    /// A deposit of `principal` USD opened on 2026-01-01 with the given terms as `(start, end, policy)`.
    static func scenario(
        principal: String = "1000", terms: [(start: FinancialDate, end: FinancialDate, policy: DepositPolicy)],
        maturity: FinancialDate, cashFlows: [DepositCashFlow] = []
    ) throws -> Scenario {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let agreement = try DepositAgreement(
            metadata: metadata, accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
            principal: Money(principal, currency: .usd))
        let records = try terms.map {
            try DepositTerms(
                metadata: metadata, agreement: ScopedReference(spaceID: metadata.spaceID, id: agreement.id),
                effective: FinancialDateRange(start: $0.start, end: $0.end), policy: $0.policy)
        }
        let input = try DepositCalculationInput(
            agreement: agreement, opened: CapitalCalculationFixture.date(), maturity: maturity, terms: records,
            cashFlows: cashFlows)
        return Scenario(metadata: metadata, agreement: agreement, input: input)
    }

    /// One term over `[opened, maturity]`, with the maturity on the given day of January 2026.
    static func scenario(
        principal: String = "1000", policy: DepositPolicy, maturityDay: Int = 10, cashFlows: [DepositCashFlow] = []
    ) throws -> Scenario {
        let maturity = try CapitalCalculationFixture.date(maturityDay)
        return try scenario(
            principal: principal, terms: [(CapitalCalculationFixture.date(), maturity, policy)], maturity: maturity,
            cashFlows: cashFlows)
    }

    private func day(_ day: Int, month: Int = 1, year: Int = 2026) throws -> FinancialDate {
        try CapitalCalculationFixture.date(day, month: month, year: year)
    }

    @Test func closeEarlyAtOrAfterMaturityIsNotAnEarlyClose() throws {
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), earlyWithdrawal: .fee(Money("5", currency: .usd)))
        let scenario = try Self.scenario(policy: policy)
        for cutoff in [10, 12] {
            let value = try #require(
                scenario.evaluate(cutoff: CapitalCalculationFixture.date(cutoff), closeEarly: true).value)
            #expect(value.earlyClose == false)
            #expect(value.earlyFee.value == .zero)
            // 1000 at 0.365 earns 1 a day for the 9 days from day 1 to day 10, and nothing is deducted.
            #expect(value.terminal.value == (try exact("1009")))
        }
        let early = try #require(
            scenario.evaluate(cutoff: CapitalCalculationFixture.date(4), closeEarly: true).value)
        #expect(early.earlyClose == true)
        #expect(early.earlyFee.value == (try exact("5")))
        // 3 days of interest less the fee of 5.
        #expect(early.terminal.value == (try exact("998")))
    }

    @Test func replacementRateChargesNoFeeAndLowersTheTerminalValue() throws {
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), earlyWithdrawal: .replacementAnnualRate(ExactDecimal("0.0365")))
        let value = try #require(
            Self.scenario(policy: policy).evaluate(cutoff: day(3), closeEarly: true).value)
        // 2 days at the replacement rate 0.0365: 1000 * 0.0001 * 2 = 0.2.
        #expect(value.earlyClose)
        #expect(value.earlyFee.value == .zero)
        #expect(value.terminal.value == (try exact("1000.2")))
    }

    @Test func prohibitedEarlyCloseThrowsOnlyWhenClosingEarly() throws {
        let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"), earlyWithdrawal: .prohibited)
        let scenario = try Self.scenario(policy: policy)
        #expect(throws: DomainValidationError.invalidState("early withdrawal prohibited")) {
            try scenario.evaluate(cutoff: day(4), closeEarly: true)
        }
        let value = try #require(scenario.evaluate(cutoff: day(4)).value)
        #expect(value.terminal.value == (try exact("1003")))
    }

    @Test func withdrawalAboveTheBalanceFails() throws {
        let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let flow = try DepositCashFlow(date: day(3), money: Money("-1001", currency: .usd))
        let scenario = try Self.scenario(policy: policy, cashFlows: [flow])
        #expect(throws: DomainValidationError.outOfRange("deposit withdrawal balance")) {
            try scenario.evaluate(cutoff: day(5))
        }
    }

    @Test func partialWithdrawalLowersTheBalanceFromItsDate() throws {
        let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let flow = try DepositCashFlow(date: day(3), money: Money("-400", currency: .usd))
        let value = try #require(
            Self.scenario(policy: policy, cashFlows: [flow]).evaluate(cutoff: day(5)).value)
        // 2 days on 1000 earn 2.0, then 2 days on 600 earn 1.2.
        #expect(value.principal.value == (try exact("600")))
        #expect(value.grossInterest.value == (try exact("3.2")))
        #expect(value.terminal.value == (try exact("603.2")))
    }

    @Test func rateChangeInTheMiddleSplitsTheAccrual() throws {
        let first = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let second = try DepositPolicy(annualRate: ExactDecimal("0.73"))
        let scenario = try Self.scenario(
            terms: [(day(1), day(3), first), (day(4), day(10), second)], maturity: day(10))
        let value = try #require(scenario.evaluate(cutoff: day(6)).value)
        // 3 days at 1.0 a day, then 2 days at 2.0 a day.
        #expect(value.grossInterest.value == (try exact("7")))
        #expect(value.terminal.value == (try exact("1007")))
    }

    @Test func gapBetweenRateIntervalsFails() throws {
        let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let scenario = try Self.scenario(terms: [(day(1), day(3), policy)], maturity: day(10))
        #expect(throws: DomainValidationError.missingReference("deposit rate interval")) {
            try scenario.evaluate(cutoff: day(6))
        }
    }

    @Test func weeklyCapitalizationCompoundsOnTheChosenWeekday() throws {
        // 2026-01-01 is a Thursday (weekday 4), so interest joins the balance on Jan 8 and Jan 15.
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), interest: .compound(capitalization: .weekly(every: 1, weekdays: [4])))
        let scenario = try Self.scenario(principal: "10000", policy: policy, maturityDay: 15)
        let value = try #require(scenario.evaluate(cutoff: day(15)).value)
        // Week 1: 10000 * 0.001 * 7 = 70. Week 2: 10070 * 0.001 * 7 = 70.49.
        #expect(value.grossInterest.value == (try exact("140.49")))
        #expect(value.terminal.value == (try exact("10140.49")))
    }

    @Test func yearlyCapitalizationCompoundsOnTheAnniversary() throws {
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.1"), interest: .compound(capitalization: .yearly(every: 1, month: 1, day: 1)))
        let maturity = try day(1, year: 2028)
        let scenario = try Self.scenario(
            principal: "10000", terms: [(day(1), maturity, policy)], maturity: maturity)
        let value = try #require(scenario.evaluate(cutoff: maturity).value)
        // 365 days a year at 0.1 on actual/365: 1000, then 1100 on the capitalized 11000.
        #expect(value.grossInterest.value == (try exact("2100")))
        #expect(value.terminal.value == (try exact("12100")))
    }

    @Test func monthlyDay31CapitalizesOnTheLastDayOfShortMonths() throws {
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), interest: .compound(capitalization: .monthly(every: 1, day: 31)))
        let maturity = try day(31, month: 3)
        let scenario = try Self.scenario(
            principal: "1000000", terms: [(day(1), maturity, policy)], maturity: maturity)
        let value = try #require(scenario.evaluate(cutoff: day(2, month: 3)).value)
        // 1000 a day. Jan: 30 days = 30000 joins on Jan 31. Feb: 28 * 1030 = 28840 joins on Feb 28 (the clamp).
        // Mar 1 and Mar 2 then earn 2 * 1058.84 = 2117.68.
        #expect(value.grossInterest.value == (try exact("60957.68")))
        #expect(value.terminal.value == (try exact("1060957.68")))
    }

    @Test func cashFlowCountIsLimitedTo4096() throws {
        let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let flow = try DepositCashFlow(date: day(3), money: Money("1", currency: .usd))
        let tooMany = Array(repeating: flow, count: 4097)
        #expect(throws: DomainValidationError.outOfRange("deposit cash flows")) {
            _ = try Self.scenario(policy: policy, cashFlows: tooMany)
        }
    }

    @Test func manyCashFlowsOnOneDateAddUpLikeTheirSum() throws {
        let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let flow = try DepositCashFlow(date: day(3), money: Money("1", currency: .usd))
        let scenario = try Self.scenario(policy: policy, cashFlows: Array(repeating: flow, count: 4096))
        let value = try #require(scenario.evaluate(cutoff: day(5)).value)
        // 2 days on 1000 earn 2.0, then 2 days on 1000 + 4096 = 5096 earn 10.192.
        #expect(value.principal.value == (try exact("5096")))
        #expect(value.grossInterest.value == (try exact("12.192")))
        #expect(value.terminal.value == (try exact("5108.192")))
    }

    @Test func prohibitedTermRejectsAWithdrawalBeforeMaturity() throws {
        let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"), earlyWithdrawal: .prohibited)
        let flow = try DepositCashFlow(date: day(5), money: Money("-100", currency: .usd))
        let scenario = try Self.scenario(policy: policy, cashFlows: [flow])
        #expect(throws: DomainValidationError.invalidState("early withdrawal prohibited")) {
            try scenario.evaluate(cutoff: day(8))
        }
        // A deposit flow, a withdrawal after the cutoff and a withdrawal on the maturity date stay valid.
        let deposit = try DepositCashFlow(date: day(5), money: Money("100", currency: .usd))
        let atMaturity = try DepositCashFlow(date: day(10), money: Money("-100", currency: .usd))
        let valid = try Self.scenario(policy: policy, cashFlows: [deposit, atMaturity])
        #expect(try valid.evaluate(cutoff: day(10)).value != nil)
        #expect(try Self.scenario(policy: policy, cashFlows: [flow]).evaluate(cutoff: day(4)).value != nil)
    }

    @Test func withdrawalBeforeMaturityIsValidWhenEarlyWithdrawalIsAllowedOrCharged() throws {
        let flow = try DepositCashFlow(date: day(5), money: Money("-100", currency: .usd))
        let policies: [EarlyWithdrawal] = try [
            .allowed, .fee(Money("5", currency: .usd)), .replacementAnnualRate(ExactDecimal("0.0365")),
        ]
        for early in policies {
            let policy = try DepositPolicy(annualRate: ExactDecimal("0.365"), earlyWithdrawal: early)
            let value = try #require(
                Self.scenario(policy: policy, cashFlows: [flow]).evaluate(cutoff: day(8)).value)
            #expect(value.principal.value == (try exact("900")))
        }
    }

    @Test func prohibitedTermRejectsOnlyWithdrawalsDatedInsideIt() throws {
        let allowed = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let prohibited = try DepositPolicy(annualRate: ExactDecimal("0.365"), earlyWithdrawal: .prohibited)
        let early = try DepositCashFlow(date: day(3), money: Money("-100", currency: .usd))
        let scenario = try Self.scenario(
            terms: [(day(1), day(4), allowed), (day(5), day(10), prohibited)], maturity: day(10),
            cashFlows: [early])
        let value = try #require(scenario.evaluate(cutoff: day(8)).value)
        #expect(value.principal.value == (try exact("900")))
        let lateFlow = try DepositCashFlow(date: day(6), money: Money("-100", currency: .usd))
        let late = try Self.scenario(
            terms: [(day(1), day(4), allowed), (day(5), day(10), prohibited)], maturity: day(10),
            cashFlows: [lateFlow])
        #expect(throws: DomainValidationError.invalidState("early withdrawal prohibited")) {
            try late.evaluate(cutoff: day(8))
        }
    }

    /// 1000 USD at 0.0525 on actual/365 with 13 percent tax, capitalized every day from 2026-01-01.
    private func dailyScenario(days: Int) throws -> DepositScenario {
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.0525"), interest: .compound(capitalization: .daily(every: 1)),
            userTaxRate: ExactDecimal("0.13"))
        let maturity = try day(1).adding(days: days)
        let scenario = try Self.scenario(terms: [(day(1), maturity, policy)], maturity: maturity)
        return try #require(scenario.evaluate(cutoff: maturity).value)
    }

    private func fraction(_ numerator: String, _ denominator: String) throws -> ExactRational {
        try ExactRational(numerator: ExactDecimal(numerator), denominator: ExactDecimal(denominator))
    }

    @Test func dailyCapitalizationCreditsWholeMinorUnitsAndCarriesTheRemainder() throws {
        // Day 1: net interest 1000 * 0.0525 / 365 * 0.87 = 0.12513698... joins as 0.13, the rest is carried.
        let one = try dailyScenario(days: 1)
        #expect(one.terminal.value == (try fraction("14601827", "14600")))
        // Day 2 accrues on 1000.13 and credits the carry with it.
        let two = try dailyScenario(days: 2)
        #expect(two.terminal.value == (try fraction("1460365423751", "1460000000")))
        #expect(two.grossInterest.value == (try fraction("4200273", "14600000")))
        #expect(two.userTax.value == (try fraction("54603549", "1460000000")))
    }

    @Test(.timeLimit(.minutes(1))) func dailyCapitalizationFor90DaysIsExact() throws {
        let value = try dailyScenario(days: 90)
        #expect(value.terminal.value == (try fraction("23070857897", "22812500")))
        #expect(value.grossInterest.value == (try fraction("2969631", "228125")))
        #expect(value.userTax.value == (try fraction("38605203", "22812500")))
    }

    @Test(.timeLimit(.minutes(1))) func dailyCapitalizationFor730DaysDoesNotOverflowTheRepresentation() throws {
        let value = try dailyScenario(days: 730)
        #expect(value.terminal.value == (try fraction("399910844003", "365000000")))
        #expect(value.grossInterest.value == (try fraction("401274069", "3650000")))
    }

    /// A simple term and a monthly day-15 compound term that meet on 2026-03-15, in either order.
    private func termOrderScenario(compoundFirst: Bool) throws -> Scenario {
        let simple = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let compound = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), interest: .compound(capitalization: .monthly(every: 1, day: 15)))
        let first = compoundFirst ? compound : simple
        let second = compoundFirst ? simple : compound
        return try Self.scenario(
            terms: [(day(1), day(14, month: 3), first), (day(15, month: 3), day(30, month: 4), second)],
            maturity: day(30, month: 4))
    }

    @Test func capitalizationDateAfterASimpleTermDoesNotCapitalize() throws {
        let value = try #require(termOrderScenario(compoundFirst: false).evaluate(cutoff: day(16, month: 4)).value)
        // 73 days of simple interest wait uncapitalized through Mar 15, then Apr 15 credits 73 + 31 = 104.
        // The last day earns 1104 * 0.001 = 1.104.
        #expect(value.grossInterest.value == (try exact("105.104")))
        #expect(value.terminal.value == (try exact("1105.104")))
    }

    @Test func capitalizationDateAfterACompoundTermCapitalizesUnderThatTerm() throws {
        let value = try #require(termOrderScenario(compoundFirst: true).evaluate(cutoff: day(16, month: 4)).value)
        // Jan 15 credits 14, Feb 15 credits 31.434 as 31.43, Mar 15 credits 29.27604 as 29.28 (the term still
        // in force on Mar 14), and the simple term then earns 1074.71 * 0.001 for 32 days.
        #expect(value.grossInterest.value == (try exact("109.09676")))
        #expect(value.terminal.value == (try exact("1109.09676")))
    }

    @Test func earlyCloseFeeAboveTheValueFails() throws {
        let policy = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), earlyWithdrawal: .fee(Money("150", currency: .usd)))
        let scenario = try Self.scenario(principal: "100", policy: policy)
        #expect(throws: DomainValidationError.outOfRange("early-close fee")) {
            try scenario.evaluate(cutoff: day(4), closeEarly: true)
        }
        // Three days earn 0.3 on 100, so a fee of 100.3 takes the whole value and 100.31 is too much.
        let equal = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), earlyWithdrawal: .fee(Money("100.3", currency: .usd)))
        let value = try #require(
            Self.scenario(principal: "100", policy: equal).evaluate(cutoff: day(4), closeEarly: true).value)
        #expect(value.terminal.value == .zero)
        let above = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), earlyWithdrawal: .fee(Money("100.31", currency: .usd)))
        #expect(throws: DomainValidationError.outOfRange("early-close fee")) {
            try Self.scenario(principal: "100", policy: above).evaluate(cutoff: day(4), closeEarly: true)
        }
    }

    @Test func thirtyU360RejectsSubMonthlyCapitalization() throws {
        let subMonthly: [RecurrenceSchedule] = [
            .daily(every: 1), .weekly(every: 1, weekdays: [4]), .interval(days: 10),
        ]
        for schedule in subMonthly {
            #expect(throws: DomainValidationError.invalidValue("30U/360 capitalization")) {
                _ = try DepositPolicy(
                    annualRate: ExactDecimal("0.1"), interest: .compound(capitalization: schedule),
                    dayCount: .thirtyU360)
            }
        }
    }

    @Test func monthlyAndYearlyCapitalizationAcceptEveryDayCount() throws {
        let schedules: [RecurrenceSchedule] = [.monthly(every: 1, day: 15), .yearly(every: 1, month: 1, day: 1)]
        for schedule in schedules {
            _ = try DepositPolicy(
                annualRate: ExactDecimal("0.1"), interest: .compound(capitalization: schedule), dayCount: .thirtyU360)
        }
        let others: [DepositDayCount] = [.actual365, .actual360, .thirty360ISDA, .thirtyE360]
        let every: [RecurrenceSchedule] =
            schedules + [.daily(every: 1), .weekly(every: 1, weekdays: [4]), .interval(days: 10)]
        for dayCount in others {
            for schedule in every {
                _ = try DepositPolicy(
                    annualRate: ExactDecimal("0.1"), interest: .compound(capitalization: schedule), dayCount: dayCount)
            }
        }
        _ = try DepositPolicy(annualRate: ExactDecimal("0.1"), interest: .simple, dayCount: .thirtyU360)
    }

    @Test func capitalizationScheduleCountsFromTheOpeningDateNotFromTheTermStart() throws {
        let simple = try DepositPolicy(annualRate: ExactDecimal("0.365"))
        let compound = try DepositPolicy(
            annualRate: ExactDecimal("0.365"), interest: .compound(capitalization: .monthly(every: 2, day: 15)))
        let scenario = try Self.scenario(
            terms: [(day(1), day(14, month: 2), simple), (day(15, month: 2), day(30, month: 4), compound)],
            maturity: day(30, month: 4))
        let value = try #require(scenario.evaluate(cutoff: day(16, month: 3)).value)
        // Every second month from the opening date 2026-01-01 gives Mar 15, not Feb 15 and not Apr 15.
        // 45 + 28 days earn 73 at 1 a day and join on Mar 15; the last day earns 1073 * 0.001 = 1.073.
        #expect(value.grossInterest.value == (try exact("74.073")))
        #expect(value.terminal.value == (try exact("1074.073")))
    }

    /// A USD event with one component of the given purpose. A trashed event trashes all its records.
    private func event(
        metadata: RecordMetadata, purpose: ComponentPurpose, trashed: Bool = false
    ) throws -> (event: LedgerEvent, reference: ScopedReference<EventComponent>) {
        let state: LifecycleState = trashed ? .trashed(removedAt: Date(timeIntervalSince1970: 100)) : .active
        let record = try RecordMetadata.fixture(
            spaceID: metadata.spaceID, createdAt: Date(timeIntervalSince1970: 0), state: state)
        let account = try Account(metadata: metadata, name: "Deposit", type: .bank)
        let unit = try AccountUnit(
            metadata: metadata, account: ScopedReference(spaceID: metadata.spaceID, id: account.id), currency: .usd)
        let component = try EventComponent(metadata: record, purpose: purpose, amount: Money("10", currency: .usd))
        let movement = try AccountMovement(
            metadata: record, component: ScopedReference(spaceID: metadata.spaceID, id: component.id), unit: unit,
            amount: Money("10", currency: .usd))
        let event = try LedgerEvent(
            metadata: record, dates: DateRoles(financialDate: day(5)),
            content: LedgerEventContent(components: [component], movements: [movement]))
        return (event, ScopedReference(spaceID: metadata.spaceID, id: component.id))
    }

    @Test func receivedInterestMustLinkToAnActiveInterestComponent() throws {
        let metadata = try RecordMetadata(spaceID: SpaceID())
        let interest = try event(metadata: metadata, purpose: .interest)
        let principal = try event(metadata: metadata, purpose: .depositReturn)
        let trashed = try event(metadata: metadata, purpose: .interest, trashed: true)
        let missing = ScopedReference<EventComponent>(spaceID: metadata.spaceID, id: EntityID())
        func agreement(_ references: [ScopedReference<EventComponent>]) throws -> DepositAgreement {
            try DepositAgreement(
                metadata: metadata, accountUnit: ScopedReference(spaceID: metadata.spaceID, id: EntityID()),
                principal: Money("1000", currency: .usd), receivedInterest: references)
        }
        let events = [interest.event, principal.event, trashed.event]
        let range = try FinancialDateRange(start: day(1), end: day(20))
        try agreement([]).validateReceivedInterest(events, within: range)
        try agreement([interest.reference]).validateReceivedInterest(events, within: range)
        #expect(throws: DomainValidationError.invalidValue("deposit received interest")) {
            try agreement([principal.reference]).validateReceivedInterest(events, within: range)
        }
        #expect(throws: DomainValidationError.invalidValue("deposit received interest")) {
            try agreement([trashed.reference]).validateReceivedInterest(events, within: range)
        }
        #expect(throws: DomainValidationError.missingReference("deposit received interest")) {
            try agreement([missing]).validateReceivedInterest(events, within: range)
        }
        #expect(throws: DomainValidationError.missingReference("deposit received interest")) {
            try agreement([interest.reference]).validateReceivedInterest([], within: range)
        }
    }
}
