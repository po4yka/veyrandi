import Foundation
import Testing
import VeyrandiCore

struct FinancialForecastIntegrationTests {
    @Test func forecastUsesAcceptedLedgerCashAndReplacesThePaidStageOnce() throws {
        let fixture = try FinancialEngineFixture()
        let tomorrow = try fixture.day.adding(days: 1)
        let event = try fixture.expense("300", on: tomorrow)
        let ledger = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [fixture.opening], events: [event])
        let captured = try fixture.read(ledger: ledger)
        let obligation = try Obligation(
            metadata: fixture.metadata,
            terms: ObligationTerms(direction: .payable, due: Money("900", currency: .usd), dueDate: tomorrow))
        let reference = ScopedReference<Obligation>(spaceID: fixture.metadata.spaceID, id: obligation.id)
        let component = try #require(event.components.first)
        let coverage = try PaidCoverage(
            metadata: fixture.metadata, obligation: reference,
            actualComponent: .init(spaceID: fixture.metadata.spaceID, id: component.id),
            amounts: CoverageAmounts(
                obligationMoney: Money("300", currency: .usd), actualMoney: Money("300", currency: .usd)))
        let assumption = try ForecastAssumption(
            metadata: fixture.metadata, money: Money("-900", currency: .usd), date: tomorrow, replacedBy: reference)
        var records = ForecastRecords()
        records.units = [fixture.unit]
        records.startingBalances[fixture.reference] = .anchored(try Money("999", currency: .usd))
        records.obligations = [obligation]
        records.coverage = [coverage]
        records.assumptions = [assumption]
        let read = try captured.forecastRead(
            cutoff: fixture.day, horizon: FinancialDateRange(start: tomorrow, end: tomorrow),
            reportingCurrency: .usd, records: records)
        #expect(read.records.startingBalances[fixture.reference] == .anchored(try Money("1000", currency: .usd)))
        #expect(read.records.events == ledger.events)
        let run = try ForecastRun.evaluate(read: read, currentReadBasis: captured.basis)
        #expect(run.isComplete)
        #expect(run.flows.count == 2)
        #expect(run.reportingPath.points.last?.balance.value == ExactRational(try ExactDecimal("100")))
        let funding = try FundingEngine.evaluate(
            read: captured.fundingRead(cutoff: fixture.day, reportingCurrency: .usd), currentReadBasis: captured.basis)
        #expect(funding.available == (try Money("1000", currency: .usd)))
    }
}

struct ForecastOpeningTests {
    @Test func openingAndMovementsReconcileAtEveryKnownDay() throws {
        let fixture = try FinancialEngineFixture()
        let before = try fixture.day.adding(days: 1)
        let opened = try before.adding(days: 1)
        let last = try opened.adding(days: 1)
        let anchor = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .usd), date: opened)
        let events = try [
            fixture.expense("40", on: before), fixture.expense("10", on: opened), fixture.expense("5", on: last),
        ]
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            openings: [anchor], events: events)
        let captured = try fixture.read(ledger: book)
        func forecast(from cutoff: FinancialDate, start: FinancialDate) throws -> ForecastRun {
            try ForecastRun.evaluate(
                read: captured.forecastRead(
                    cutoff: cutoff, horizon: .init(start: start, end: last), reportingCurrency: .usd),
                currentReadBasis: captured.basis)
        }
        let run = try forecast(from: fixture.day, start: before)
        let start = try #require(run.reportingPath.points.first)
        guard case .unavailable = start.coverage else {
            Issue.record("A future opening does not establish the balance before its day")
            return
        }
        #expect(run.flows.map(\.originalDate) == [opened, last])
        for point in run.reportingPath.points where point.date >= opened {
            guard case .anchored(let amount) = try book.balance(for: fixture.reference, asOf: point.date).basis else {
                Issue.record("The ledger must have a balance from its opening day")
                return
            }
            #expect(point.coverage == .complete)
            #expect(point.balance == MoneyCalculations.quantity(amount))
        }
        for cutoff in [fixture.day, opened] {
            let later = try forecast(from: cutoff, start: last)
            #expect(later.isComplete)
            #expect(
                later.reportingPath.points.first?.balance == MoneyCalculations.quantity(try Money("85", currency: .usd))
            )
        }
    }

    @Test func transferBeforeDestinationOpeningCountsOnlyTheAnchoredSide() throws {
        let fixture = try FinancialEngineFixture()
        let space = fixture.metadata.spaceID
        let transferDay = try fixture.day.adding(days: 1)
        let openingDay = try transferDay.adding(days: 1)
        let account = try Account(metadata: fixture.metadata, name: "Other bank", type: .bank)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: space, id: account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money("250", currency: .usd), date: openingDay)
        let amount = try Money("100", currency: .usd)
        let part = try EventComponent(metadata: fixture.metadata, purpose: .transferPrincipal, amount: amount)
        func movement(_ unit: AccountUnit, _ money: Money) throws -> AccountMovement {
            try .init(
                metadata: fixture.metadata, component: .init(spaceID: space, id: part.id), unit: unit, amount: money)
        }
        let event = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(financialDate: transferDay, recordedAt: Date(timeIntervalSince1970: 0)),
            content: .init(
                components: [part], movements: [movement(fixture.unit, amount.negated()), movement(unit, amount)]))
        let book = try LedgerBook(
            spaceID: space, accounts: [fixture.account, account], units: [fixture.unit, unit],
            openings: [fixture.opening, opening], events: [event])
        let read = try fixture.read(ledger: book)
        let result = try ForecastRun.evaluate(
            read: read.forecastRead(
                cutoff: fixture.day,
                horizon: .init(start: transferDay, end: openingDay), reportingCurrency: .usd),
            currentReadBasis: read.basis)
        #expect(result.flows.map(\.accountUnit) == [fixture.reference])
        #expect(
            result.reportingPath.points.last?.balance == MoneyCalculations.quantity(try Money("1150", currency: .usd)))
        #expect(result.reportingPath.points.last?.coverage == .complete)
    }

    @Test func missingOpeningKeepsMovementsOutOfAnUnavailableBalance() throws {
        let fixture = try FinancialEngineFixture()
        let tomorrow = try fixture.day.adding(days: 1)
        let book = try LedgerBook(
            spaceID: fixture.metadata.spaceID, accounts: [fixture.account], units: [fixture.unit],
            events: [fixture.expense("10", on: tomorrow)])
        let captured = try fixture.read(ledger: book)
        let run = try ForecastRun.evaluate(
            read: captured.forecastRead(
                cutoff: fixture.day, horizon: .init(start: tomorrow, end: tomorrow), reportingCurrency: .usd),
            currentReadBasis: captured.basis)
        #expect(run.flows.isEmpty)
        #expect(run.gaps == [.balance(fixture.reference)])
        guard case .unavailable = run.reportingPath.coverage else {
            Issue.record("A unit without an opening has no known balance")
            return
        }
    }
}
