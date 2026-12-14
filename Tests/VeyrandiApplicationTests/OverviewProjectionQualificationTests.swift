import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

extension NativeOverviewProjectionRegressionTests {
    @Test func partialGoalKeepsGapsAndDoesNotPublishCompletionPercent() throws {
        let fixture = try OverviewProjectionFixture()
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("100", currency: .usd), date: fixture.period.start)
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Reserve",
            definition: .init(purpose: .goal, target: Money("100", currency: .eur)))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.space, id: target.id)
        let goal = try SavingsGoal(metadata: fixture.metadata, target: reference)
        let allocation = try FundingAllocation(
            metadata: fixture.metadata, target: reference,
            assignment: .init(
                money: Money("10", currency: .eur), source: .pool))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening],
            planning: .init(targets: [target], goals: [goal], allocations: [allocation]))
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        let projected = try #require(snapshot.firstGoal)
        #expect(projected.progress.value?.ratio == ExactRational(try ExactDecimal("0.1")))
        #expect(projected.compactPercent == nil)
        #expect(!projected.progress.gaps.isEmpty)
        #expect(Set(projected.progress.gaps).isSubset(of: Set(snapshot.gaps)))
        if case .complete = projected.progress.coverage { Issue.record("Partial funding cannot be complete") }
    }

    @Test func goalProgressRecoversWhenConfiguredRateBecomesAvailable() throws {
        let fixture = try OverviewProjectionFixture()
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("100", currency: .usd), date: fixture.period.start)
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Reserve",
            definition: .init(purpose: .goal, target: Money("100", currency: .eur)))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.space, id: target.id)
        let goal = try SavingsGoal(metadata: fixture.metadata, target: reference)
        let allocation = try FundingAllocation(
            metadata: fixture.metadata, target: reference,
            assignment: .init(
                money: Money("10", currency: .usd),
                source: .accountUnit(.init(spaceID: fixture.space, id: unit.id))))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening],
            planning: .init(targets: [target], goals: [goal], allocations: [allocation]))
        let read = try fixture.read(book: book)
        let missing = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.today, instant: fixture.instant))
        let incomplete = try #require(missing.firstGoal)
        #expect(incomplete.progress.coverage != .complete)
        #expect(incomplete.compactPercent == nil)
        let earlier = try goalRate("0.90", date: fixture.period.start, instant: fixture.instant)
        let current = try goalRate("0.92", date: fixture.today, instant: fixture.instant)
        let future = try goalRate("0.99", date: fixture.today.adding(days: 1), instant: fixture.instant)
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur,
            rates: [future, earlier, current], valuationInstant: fixture.instant, timeZone: .gmt)
        let recovered = try NativeOverviewProjection.calculate(read: read, query: query)
        let complete = try #require(recovered.firstGoal)
        #expect(complete.progress.coverage == .complete)
        #expect(complete.progress.gaps.isEmpty)
        #expect(complete.progress.value?.funded.value == ExactRational(try ExactDecimal("9.2")))
        #expect(complete.progress.value?.needed?.value == ExactRational(try ExactDecimal("90.8")))
        #expect(complete.compactPercent == (try ExactDecimal("9")))
        #expect(complete.progress.context.basis == read.basis)
        #expect(complete.progress.context.rates.contains(current))
        #expect(complete.isEstimated)
    }

    @Test func unfinishedGoalPercentNeverRoundsUpToComplete() throws {
        let fixture = try OverviewProjectionFixture()
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("100", currency: .usd), date: fixture.period.start)
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Reserve",
            definition: .init(purpose: .goal, target: Money("10", currency: .eur)))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.space, id: target.id)
        let goal = try SavingsGoal(metadata: fixture.metadata, target: reference)
        let allocation = try FundingAllocation(
            metadata: fixture.metadata, target: reference,
            assignment: .init(
                money: Money("10", currency: .usd),
                source: .accountUnit(.init(spaceID: fixture.space, id: unit.id))))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening],
            planning: .init(targets: [target], goals: [goal], allocations: [allocation]))
        let rate = try goalRate("0.996", date: fixture.today, instant: fixture.instant)
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur, rates: [rate],
            valuationInstant: fixture.instant, timeZone: .gmt)
        let projected = try #require(
            try NativeOverviewProjection.calculate(read: try fixture.read(book: book), query: query).firstGoal)
        #expect(projected.progress.coverage == .complete)
        #expect(projected.compactPercent == (try ExactDecimal("99")))
    }

    @Test func goalProgressDoesNotInheritUnrelatedBackingConversionQualification() throws {
        let fixture = try OverviewProjectionFixture()
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("100", currency: .usd), date: fixture.period.start)
        let target = try FundingTarget(
            metadata: fixture.metadata, name: "Reserve",
            definition: .init(purpose: .goal, target: Money("100", currency: .eur)))
        let reference = ScopedReference<FundingTarget>(spaceID: fixture.space, id: target.id)
        let goal = try SavingsGoal(metadata: fixture.metadata, target: reference)
        let allocation = try FundingAllocation(
            metadata: fixture.metadata, target: reference,
            assignment: .init(money: Money("10", currency: .eur), source: .pool))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening],
            planning: .init(targets: [target], goals: [goal], allocations: [allocation]))
        let read = try fixture.read(book: book)
        let rate = try goalRate("0.92", date: fixture.today, instant: fixture.instant)
        let evaluation = try NativeGoalAnalysis.evaluate(
            goalID: goal.id, read: read, cutoff: fixture.today, rates: [rate])
        #expect(evaluation.progress.coverage == .complete)
        #expect(evaluation.progress.value?.funded.value == ExactRational(try ExactDecimal("10")))
        #expect(!evaluation.isEstimated)
        #expect(evaluation.poolIsEstimated)
        #expect(evaluation.funding.unassigned == (try Money("82", currency: .eur)))
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur, rates: [rate],
            valuationInstant: fixture.instant, timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: read, query: query)
        #expect(snapshot.firstGoal?.isEstimated == false)
        #expect(snapshot.firstGoal?.compactPercent == (try ExactDecimal("10")))
    }

    private func goalRate(_ amount: String, date: FinancialDate, instant: Date) throws -> ExchangeRateBasis {
        try .init(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal(amount),
            provenance: .init(source: "Manual", date: date, observedAt: instant, manualOverride: true))
    }

    @Test func conversionQualificationSurvivesExactCentAmounts() throws {
        let fixture = try OverviewProjectionFixture()
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("110", currency: .usd), date: fixture.period.start)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .expense, amount: Money("10", currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: component.id), unit: unit,
            amount: Money("-10", currency: .usd))
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: fixture.today, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement]))
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
            provenance: .init(
                source: "Manual", date: fixture.period.start, observedAt: fixture.instant, manualOverride: true))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening], events: [event])
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur, rates: [rate],
            valuationInstant: fixture.instant, timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: fixture.read(book: book), query: query)
        #expect(snapshot.capital.assetTotal == (try Money("92", currency: .eur)))
        #expect(snapshot.capital.assets.first?.isEstimated == true)
        #expect(snapshot.capital.assets.first?.isConverted == true)
        #expect(snapshot.capital.estimates.netWorth)
        #expect(snapshot.capital.monthly.last?.estimates.netWorth == true)
        #expect(snapshot.reportUsesConversion)
        #expect(snapshot.days.first { $0.date == fixture.today }?.expenseEstimated == true)
        #expect(snapshot.categories.first?.isEstimated == true)
        #expect(snapshot.week.estimates.current)
        #expect(snapshot.week.estimates.change)
    }

    @Test func fractionalValuationAndInterestKeepRoundingQualification() throws {
        let fixture = try OverviewProjectionFixture()
        let asset = try Asset(
            metadata: fixture.metadata,
            definition: .init(name: "Fractional holding", kind: .fund, unitName: "unit", quantityPrecision: 3))
        let position = try AssetPosition(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(quantity: ExactDecimal("0.333"), cost: Money("1", currency: .eur), asOf: fixture.period.start))
        let lot = try CostLot(
            metadata: fixture.metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(
                acquired: fixture.period.start, quantity: ExactDecimal("0.333"), cost: Money("1", currency: .eur)))
        let quote = try PriceObservation(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                unitPrice: Money("1", currency: .eur), financialDate: fixture.period.start,
                observedAt: fixture.instant, origin: .manual))
        let investment = try InvestmentAsset(
            asset: asset, quotes: [quote], selectedQuote: .init(spaceID: fixture.space, id: quote.id))
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        let debt = try Debt(
            metadata: fixture.metadata,
            definition: .init(name: "Loan", direction: .owed, principal: Money("1", currency: .eur)))
        let terms = try DebtTerms(
            metadata: fixture.metadata, debt: .init(spaceID: fixture.space, id: debt.id),
            effective: fixture.period, annualRate: ExactDecimal("0.01"))
        let plan = try DebtPlan(debt: debt, opened: fixture.period.start, terms: [terms], policy: .init())
        let book = try LedgerBook(
            spaceID: fixture.space, capital: .init(debts: [plan], assets: [investment], holdings: [holding]))
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.capital.assets.first?.amount == (try Money("0.33", currency: .eur)))
        #expect(snapshot.capital.assets.first?.isEstimated == true)
        #expect(snapshot.capital.liabilities.first?.amount == (try Money("1", currency: .eur)))
        #expect(snapshot.capital.liabilities.first?.isEstimated == true)
        #expect(snapshot.capital.assets.first?.isConverted == false)
        #expect(snapshot.capital.liabilities.first?.isConverted == false)
        #expect(snapshot.capital.estimates.netWorth)
        #expect(snapshot.capital.monthly.last?.estimates.netWorth == true)
    }

    @Test func overpaidForeignDebtKeepsAssetSideWithoutRate() throws {
        let fixture = try OverviewProjectionFixture()
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("200", currency: .usd), date: fixture.period.start)
        let debt = try Debt(
            metadata: fixture.metadata,
            definition: .init(name: "Overpaid", direction: .owed, principal: Money("100", currency: .usd)))
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .debtPrincipal, amount: Money("110", currency: .usd))
        let ref = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: ref, unit: unit, amount: Money("-110", currency: .usd))
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: fixture.today, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement]))
        let settlement = try DebtSettlement(
            metadata: fixture.metadata, debt: .init(spaceID: fixture.space, id: debt.id), kind: .payment(ref),
            amounts: .init(
                principal: Money("110", currency: .usd), interest: Money("0", currency: .usd),
                fees: Money("0", currency: .usd), actualMoney: Money("110", currency: .usd)))
        let plan = try DebtPlan(
            debt: debt, opened: fixture.period.start,
            settlements: [.init(settlement, date: fixture.today)], policy: .init(accrual: .interestFree))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening], events: [event],
            capital: .init(debts: [plan]))
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.capital.assets.contains { $0.debtID == debt.id && $0.amount == nil })
        #expect(!snapshot.capital.liabilities.contains { $0.debtID == debt.id })
        #expect(snapshot.capital.assetTotal == nil)
    }
}

struct NativeCapitalEstimateTests {
    @Test(arguments: [true, false])
    func conversionOnlyQualifiesTheAffectedSideAndNetWorth(foreignDebt: Bool) throws {
        let fixture = try OverviewProjectionFixture()
        let openingDate = try fixture.period.start.adding(days: -1)
        let foreign = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let localOpening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit,
            amount: Money(foreignDebt ? "200" : "-200", currency: .eur), date: openingDate)
        let foreignOpening = try AccountOpening(
            metadata: fixture.metadata, unit: foreign,
            amount: Money(foreignDebt ? "-100" : "100", currency: .usd), date: openingDate)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit, foreign],
            openings: [localOpening, foreignOpening])
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.92"),
            provenance: .init(source: "Manual", date: openingDate, observedAt: fixture.instant, manualOverride: true))
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur, rates: [rate],
            valuationInstant: fixture.instant, timeZone: .gmt)
        let capital = try NativeOverviewProjection.calculate(read: fixture.read(book: book), query: query).capital
        #expect(capital.assetTotal == (try Money(foreignDebt ? "200" : "92", currency: .eur)))
        #expect(capital.liabilityTotal == (try Money(foreignDebt ? "92" : "200", currency: .eur)))
        #expect(capital.estimates.assets == !foreignDebt)
        #expect(capital.estimates.liabilities == foreignDebt)
        #expect(capital.estimates.netWorth)
        #expect(capital.changeEstimated)
        #expect(capital.liabilityChange?.isEstimated == foreignDebt)
        #expect(!capital.cashFlowEstimated)
        #expect(capital.valuationEstimated)
        #expect(capital.comparisonGap == nil)
        let history = NativeNetWorthHistory(points: capital.monthly, today: query.today)
        #expect(history.rows.last?.estimates == capital.estimates)
        #expect(history.rows.dropLast().last?.changeEstimated == false)
        #expect(history.rows.dropLast().last?.estimates.netWorth == true)
    }

    @Test func firstMonthHasNoBaselineButAMissingRateIsIncomplete() throws {
        let fixture = try OverviewProjectionFixture()
        let query = try overviewQuery(day: fixture.today, instant: fixture.instant)
        let initial = try fixture.read(expenses: ["10"])
        let capital = try NativeOverviewProjection.calculate(read: initial, query: query).capital
        #expect(capital.comparisonGap == .noEarlierSnapshot)
        #expect(capital.cashFlow == (try Money("-10", currency: .eur)))
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("10", currency: .usd), date: fixture.period.start)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [unit], openings: [opening])
        let incomplete = try NativeOverviewProjection.calculate(read: fixture.read(book: book), query: query).capital
        #expect(incomplete.comparisonGap == .incomplete)
        #expect(incomplete.assets.first?.gap == .rate)
        #expect(!incomplete.estimates.netWorth)
        #expect(!incomplete.changeEstimated)
    }
}
