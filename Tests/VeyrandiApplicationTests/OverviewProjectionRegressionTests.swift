import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeOverviewProjectionRegressionTests {
    @Test(arguments: [ComponentPurpose.expense, .reconciliation])
    func nonReportingCashChangeDoesNotBecomeValuation(purpose: ComponentPurpose) throws {
        let fixture = try OverviewProjectionFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("1000", currency: .eur),
            date: fixture.period.start.adding(days: -1))
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: purpose, amount: Money("100", currency: .eur))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: component.id), unit: fixture.unit,
            amount: Money("-100", currency: .eur))
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: fixture.today, recordedAt: fixture.instant),
            content: .init(
                components: [component], movements: [movement],
                annotations: .init(excludedFromReports: purpose == .expense)))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit], openings: [opening],
            events: [event])
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.report.value?.totals.savings.value == .zero)
        #expect(snapshot.capital.netWorth == (try Money("900", currency: .eur)))
        #expect(snapshot.capital.monthChange == (try Money("-100", currency: .eur)))
        #expect(snapshot.capital.valuationChange == nil)
        #expect(snapshot.capital.gaps.contains("overview valuation attribution unavailable"))
    }

    @Test func futureMonthHasNoInventedChangeOrRepeatedHistoryDates() throws {
        let fixture = try OverviewProjectionFixture()
        let initial = try fixture.read(expenses: ["20"])
        let original = try #require(initial.ledger.events.first)
        let future = try LedgerEvent(
            id: original.id, metadata: original.metadata,
            dates: .init(financialDate: .init(year: 2026, month: 10, day: 3), recordedAt: fixture.instant),
            content: original.content)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: initial.ledger.accounts, units: initial.ledger.units,
            openings: initial.ledger.openings, events: [future], catalog: initial.ledger.catalog)
        let period = try FinancialDateRange(
            start: .init(year: 2026, month: 10, day: 1), end: .init(year: 2026, month: 10, day: 31))
        let query = try NativeOverviewQuery(
            period: period, today: fixture.today, reportingCurrency: .eur, valuationInstant: fixture.instant,
            timeZone: .gmt)
        let snapshot = try NativeOverviewProjection.calculate(read: fixture.read(book: book), query: query)
        #expect(snapshot.capital.monthChange == nil)
        #expect(snapshot.capital.cashFlow == nil)
        #expect(snapshot.capital.monthly.last?.date == period.end)
        #expect(snapshot.capital.monthly.last?.netWorth == nil)
        #expect(Set(snapshot.capital.monthly.map(\.date)).count == snapshot.capital.monthly.count)
        #expect(snapshot.week.period.end == period.end)
        #expect(snapshot.week.total == nil)
        #expect(snapshot.report.value?.totals.expenses.value == .zero)
        #expect(snapshot.capital.assetTotal == (try Money("1000", currency: .eur)))
    }

    /// An opening of 1000.00 on 15 January 2026 and expenses of 100.00 on 10 April, 50.00 on 5 June, and 30.00
    /// today, 24 September. The net worth at the month ends is 1000.00 for February (the baseline) and March,
    /// 900.00 for April and May, 850.00 for June to August, and 820.00 today; the change of each point is the
    /// net worth less that of the month end before it.
    @Test func historyHoldsSixMonthEndsAndToday() throws {
        let fixture = try OverviewProjectionFixture()
        let initial = try fixture.read(expenses: ["100", "50", "30"])
        func dated(_ amount: String, month: Int, day: Int) throws -> LedgerEvent {
            let money = try Money(amount, currency: .eur)
            let source = try #require(initial.ledger.events.first { $0.components.first?.amount == money })
            return try LedgerEvent(
                id: source.id, metadata: source.metadata,
                dates: .init(
                    financialDate: .init(year: 2026, month: month, day: day), recordedAt: fixture.instant),
                content: source.content)
        }
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("1000", currency: .eur),
            date: .init(year: 2026, month: 1, day: 15))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: initial.ledger.accounts, units: initial.ledger.units,
            openings: [opening],
            events: [
                dated("100", month: 4, day: 10), dated("50", month: 6, day: 5), dated("30", month: 9, day: 24),
            ], catalog: initial.ledger.catalog)
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        let monthly = snapshot.capital.monthly
        let dates = try [(3, 31), (4, 30), (5, 31), (6, 30), (7, 31), (8, 31), (9, 24)]
            .map { try FinancialDate(year: 2026, month: $0.0, day: $0.1) }
        #expect(monthly.map(\.date) == dates)
        #expect(
            monthly.map(\.netWorth)
                == (try ["1000", "900", "900", "850", "850", "850", "820"].map { try Money($0, currency: .eur) }))
        #expect(
            monthly.map(\.change)
                == (try ["0", "-100", "0", "-50", "0", "0", "-30"].map { try Money($0, currency: .eur) }))
    }

    @Test func firstGoalCardUsesActiveOwnerAndRetainsArchivedFinancialBasis() throws {
        let fixture = try OverviewProjectionFixture()
        let initial = try fixture.read(expenses: [])
        let firstTarget = try FundingTarget(
            metadata: fixture.metadata, name: "Archived goal",
            definition: .init(
                purpose: .goal, target: Money("100", currency: .eur)))
        let secondTarget = try FundingTarget(
            metadata: fixture.metadata, name: "Active goal",
            definition: .init(
                purpose: .goal, target: Money("200", currency: .eur)))
        let archived = try SavingsGoal(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            target: .init(spaceID: fixture.space, id: firstTarget.id))
        let active = try SavingsGoal(
            metadata: fixture.metadata, target: .init(spaceID: fixture.space, id: secondTarget.id))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: initial.ledger.accounts, units: initial.ledger.units,
            openings: initial.ledger.openings,
            planning: .init(targets: [firstTarget, secondTarget], goals: [archived, active]))
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.firstGoal?.goalID == active.id)
        #expect(snapshot.capital.assetTotal == (try Money("1000", currency: .eur)))
    }

    @Test func paidOffDebtStaysInLiabilitiesInsteadOfAssetMix() throws {
        let fixture = try OverviewProjectionFixture()
        let initial = try fixture.read(expenses: [])
        let debt = try Debt(
            metadata: fixture.metadata,
            definition: .init(
                name: "Paid loan", direction: .owed, principal: Money("0", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.period.start, policy: .init(accrual: .interestFree))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: initial.ledger.accounts, units: initial.ledger.units,
            openings: initial.ledger.openings, capital: .init(debts: [plan]))
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.capital.liabilities.contains { $0.debtID == debt.id })
        #expect(!snapshot.capital.assets.contains { $0.debtID == debt.id })
        #expect(snapshot.capital.liabilityTotal == (try Money("0", currency: .eur)))
    }

    @Test func futureMixedPrincipalRecordDoesNotBecomeAnInflatedPayment() throws {
        let fixture = try NativeEntryFixture()
        let initial = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let original = try fixture.transfer()
        let future = try LedgerEvent(
            id: original.id, metadata: original.metadata,
            dates: .init(financialDate: fixture.day.adding(days: 1), recordedAt: fixture.instant),
            content: original.content)
        let accepted = try initial.applying(fixture.command("future", [.event(future)]), at: fixture.instant).book
        let query = try overviewQuery(day: fixture.day, instant: fixture.instant)
        let snapshot = try NativeOverviewProjection.calculate(read: fixture.read(accepted), query: query)
        let upcoming = try #require(snapshot.upcoming.first)
        #expect(upcoming.eventID == future.id)
        #expect(upcoming.kind == .recorded)
        #expect(upcoming.amount == nil)
        #expect(snapshot.report.value?.totals.expenses.value == .zero)
        #expect(throws: DomainValidationError.self) {
            try NativeOverviewProjection.categories(
                on: fixture.day.adding(days: 1), read: fixture.read(accepted), query: query)
        }
    }

    @Test(arguments: ["100", "-100"])
    func missingRateKeepsOriginalSourcesAndRefusesCombinedCapital(openingAmount: String) throws {
        let fixture = try OverviewProjectionFixture()
        let account = try Account(metadata: fixture.metadata, name: "Dollar bank", type: .bank)
        let unit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: account.id), currency: .usd)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: unit, amount: Money(openingAmount, currency: .usd),
            date: fixture.period.start)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .expense, amount: Money("10", currency: .usd))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: component.id), unit: unit,
            amount: Money("-10", currency: .usd))
        let event = try LedgerEvent(
            metadata: fixture.metadata, dates: .init(financialDate: fixture.today, recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement]))
        let read = try fixture.read(
            book: LedgerBook(
                spaceID: fixture.space, accounts: [account], units: [unit], openings: [opening], events: [event]))
        let query = try overviewQuery(day: fixture.today, instant: fixture.instant)
        let snapshot = try NativeOverviewProjection.calculate(read: read, query: query)
        #expect(snapshot.report.value?.flowTotalsComplete == false)
        #expect(snapshot.capital.netWorth == nil)
        if openingAmount == "100" {
            #expect(snapshot.capital.assetTotal == nil)
            #expect(snapshot.capital.assets.first?.accountUnitID == unit.id)
        } else {
            #expect(snapshot.capital.liabilityTotal == nil)
            #expect(snapshot.capital.liabilities.first?.accountUnitID == unit.id)
        }
        #expect(snapshot.categories.first?.complete == false)
        #expect(snapshot.categories.first?.percent == nil)
        #expect(snapshot.categories.first?.eventIDs == [event.id])
        #expect(snapshot.report.value?.rows.first?.original == component.amount)
    }

    @Test func liabilityChangeUsesAcceptedOpeningAndCurrentExpense() throws {
        let fixture = try OverviewProjectionFixture()
        let source = try fixture.read(expenses: ["50"])
        let credit = try Account(
            id: fixture.account.id, metadata: fixture.metadata, name: "Credit", type: .credit)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("-500", currency: .eur),
            date: fixture.period.start)
        let read = try fixture.read(
            book: LedgerBook(
                spaceID: fixture.space, accounts: [credit], units: [fixture.unit], openings: [opening],
                events: source.ledger.events, catalog: source.ledger.catalog))
        let snapshot = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.capital.liabilityTotal == (try Money("550", currency: .eur)))
        #expect(snapshot.capital.liabilityChange?.amount == (try Money("50", currency: .eur)))
        #expect(snapshot.capital.liabilityChange?.basisDate == fixture.period.start)
        #expect(snapshot.capital.liabilityChange?.compactPercent == (try ExactDecimal("10")))
    }

    @Test func missingOpeningAndMissingQuoteAreUnavailable() throws {
        let fixture = try OverviewProjectionFixture()
        let asset = try Asset(
            metadata: fixture.metadata,
            definition: .init(name: "Unpriced", kind: .fund, unitName: "unit", quantityPrecision: 0))
        let position = try AssetPosition(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(quantity: .one, asOf: fixture.period.start))
        let lot = try CostLot(
            metadata: fixture.metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(acquired: fixture.period.start, quantity: .one, cost: Money("0", currency: .eur)))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit],
            capital: .init(
                assets: [InvestmentAsset(asset: asset)],
                holdings: [InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))]))
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.capital.assetTotal == nil)
        #expect(snapshot.capital.netWorth == nil)
        #expect(snapshot.capital.liabilityTotal == nil)
        #expect(snapshot.capital.liabilityChange == nil)
        #expect(snapshot.capital.assets.count == 2)
        #expect(snapshot.capital.assets.allSatisfy { $0.amount == nil })
        #expect(!snapshot.capital.gaps.isEmpty)
    }

    @Test func archivedAcceptedRecordRetainsEffectAndWrongReportBookIsRejected() throws {
        let fixture = try OverviewProjectionFixture()
        let initial = try fixture.read(expenses: ["20"])
        let original = try #require(initial.ledger.events.first)
        let archived = try LedgerEvent(
            id: original.id, metadata: .init(spaceID: fixture.space, createdAt: fixture.instant, state: .archived),
            dates: original.dates, content: original.content)
        let changed = try LedgerBook(
            spaceID: fixture.space, accounts: initial.ledger.accounts, units: initial.ledger.units,
            openings: initial.ledger.openings, events: [archived], catalog: initial.ledger.catalog)
        let query = try overviewQuery(day: fixture.today, instant: fixture.instant)
        let result = try NativeOverviewProjection.calculate(read: fixture.read(book: changed), query: query)
        #expect(result.report.value?.totals.netSpending.value == ExactRational(try ExactDecimal("20")))
        let report = try #require(result.report.value)
        #expect(throws: DomainValidationError.conflict) {
            try NativeOverviewProjection.categories(report: report, book: LedgerBook(spaceID: fixture.space))
        }
    }
}

func overviewQuery(day: FinancialDate, instant: Date) throws -> NativeOverviewQuery {
    let start = try FinancialDate(year: day.year, month: day.month, day: 1)
    let next = try FinancialDate(year: day.year + day.month / 12, month: day.month % 12 + 1, day: 1)
    return try .init(
        period: .init(start: start, end: next.adding(days: -1)),
        today: day, reportingCurrency: .eur, valuationInstant: instant, timeZone: .gmt)
}
