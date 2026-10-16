import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct OverviewFigureSemanticsTests {
    @Test func pastProviderQuoteIsFreshAtTheEndOfItsOwnDay() throws {
        let fixture = try OverviewProjectionFixture()
        let august = try FinancialDate(year: 2026, month: 8, day: 31)
        let asset = try Asset(
            metadata: fixture.metadata,
            definition: .init(name: "Provider fund", kind: .fund, unitName: "unit", quantityPrecision: 0))
        let position = try AssetPosition(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                quantity: ExactDecimal(integer: 10), cost: Money("100", currency: .eur),
                asOf: FinancialDate(year: 2026, month: 8, day: 1)))
        let lot = try CostLot(
            metadata: fixture.metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(
                acquired: FinancialDate(year: 2026, month: 8, day: 1), quantity: ExactDecimal(integer: 10),
                cost: Money("100", currency: .eur)))
        let origin = PriceOrigin.provider(identifier: "Feed", vintage: "1")
        let past = try PriceObservation(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                unitPrice: Money("12", currency: .eur), financialDate: august,
                observedAt: fixture.instant.addingTimeInterval(-24 * 86_400 + 12 * 3_600), origin: origin))
        let recent = try PriceObservation(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                unitPrice: Money("13", currency: .eur), financialDate: fixture.today.adding(days: -1),
                observedAt: fixture.instant.addingTimeInterval(-12 * 3_600), origin: origin))
        let investment = try InvestmentAsset(
            asset: asset, quotes: [past, recent], selectedQuote: .init(spaceID: fixture.space, id: recent.id),
            maximumAgeBySource: ["Feed": 3 * 86_400])
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        let book = try LedgerBook(
            spaceID: fixture.space, capital: .init(assets: [investment], holdings: [holding]))
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.capital.netWorth == (try Money("130", currency: .eur)))
        #expect(snapshot.capital.monthly.first { $0.date == august }?.assets == (try Money("120", currency: .eur)))
        #expect(snapshot.capital.monthChange == (try Money("10", currency: .eur)))
    }

    @Test func liabilityChangeUsesFirstCompleteBalanceBasis() throws {
        let fixture = try OverviewProjectionFixture()
        let source = try fixture.read(expenses: ["50"])
        let original = try #require(source.ledger.events.first)
        let expense = try LedgerEvent(
            id: original.id, metadata: original.metadata,
            dates: .init(financialDate: fixture.period.start, recordedAt: fixture.instant), content: original.content)
        let firstComplete = try FinancialDate(year: 2026, month: 9, day: 10)
        let credit = try Account(id: fixture.account.id, metadata: fixture.metadata, name: "Credit", type: .credit)
        let checking = try Account(metadata: fixture.metadata, name: "Checking", type: .bank)
        let checkingUnit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: checking.id), currency: .eur)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [credit, checking], units: [fixture.unit, checkingUnit],
            openings: [
                AccountOpening(
                    metadata: fixture.metadata, unit: fixture.unit, amount: Money("-500", currency: .eur),
                    date: fixture.period.start),
                AccountOpening(
                    metadata: fixture.metadata, unit: checkingUnit, amount: Money("1000", currency: .eur),
                    date: firstComplete),
            ],
            events: [expense], catalog: source.ledger.catalog)
        let read = try fixture.read(book: book)
        let beforeComplete = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.period.start, instant: fixture.instant))
        let opening = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: firstComplete, instant: fixture.instant))
        let snapshot = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(beforeComplete.capital.liabilityTotal == nil)
        #expect(opening.capital.liabilityTotal == (try Money("550", currency: .eur)))
        #expect(snapshot.capital.liabilityTotal == (try Money("550", currency: .eur)))
        #expect(snapshot.capital.liabilityChange?.amount == (try Money("0", currency: .eur)))
        #expect(snapshot.capital.liabilityChange?.compactPercent == (try ExactDecimal("0")))
        #expect(snapshot.capital.liabilityChange?.basisDate == firstComplete)
    }

    @Test func liabilityChangeIncludesOwnersThatBecomeAssets() throws {
        let fixture = try OverviewProjectionFixture()
        let credit = try Account(id: fixture.account.id, metadata: fixture.metadata, name: "Credit", type: .credit)
        let repaid = try Account(metadata: fixture.metadata, name: "Repaid card", type: .credit)
        let repaidUnit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: repaid.id), currency: .eur)
        let income = try EventComponent(
            metadata: fixture.metadata, purpose: .income, amount: Money("150", currency: .eur))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: income.id), unit: repaidUnit,
            amount: income.amount)
        let repayment = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(financialDate: fixture.period.start.adding(days: 9), recordedAt: fixture.instant),
            content: .init(components: [income], movements: [movement]))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [credit, repaid], units: [fixture.unit, repaidUnit],
            openings: [
                AccountOpening(
                    metadata: fixture.metadata, unit: fixture.unit, amount: Money("-500", currency: .eur),
                    date: fixture.period.start),
                AccountOpening(
                    metadata: fixture.metadata, unit: repaidUnit, amount: Money("-100", currency: .eur),
                    date: fixture.period.start),
            ],
            events: [repayment])
        let read = try fixture.read(book: book)
        let opening = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.period.start, instant: fixture.instant))
        let snapshot = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(opening.capital.liabilityTotal == (try Money("600", currency: .eur)))
        #expect(snapshot.capital.liabilityTotal == (try Money("500", currency: .eur)))
        #expect(snapshot.capital.assetTotal == (try Money("50", currency: .eur)))
        let change = try #require(snapshot.capital.liabilityChange)
        #expect(change.amount == (try Money("-100", currency: .eur)))
        // -100 / 600 × 100 is -16⅔%, quantized once to a compact whole percent.
        #expect(change.compactPercent == (try ExactDecimal("-17")))
        #expect(change.basisDate == fixture.period.start)
    }

    @Test(arguments: ["600", "650"])
    func liabilityChangeIncludesFullyRepaidOwners(creditedAmount: String) throws {
        let fixture = try OverviewProjectionFixture()
        let credit = try Account(id: fixture.account.id, metadata: fixture.metadata, name: "Credit", type: .credit)
        let income = try EventComponent(
            metadata: fixture.metadata, purpose: .income, amount: Money(creditedAmount, currency: .eur))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: income.id), unit: fixture.unit,
            amount: income.amount)
        let credited = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(financialDate: fixture.period.start.adding(days: 9), recordedAt: fixture.instant),
            content: .init(components: [income], movements: [movement]))
        let anchor = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("-600", currency: .eur),
            date: fixture.period.start)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [credit], units: [fixture.unit], openings: [anchor], events: [credited])
        let read = try fixture.read(book: book)
        let opening = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.period.start, instant: fixture.instant))
        let snapshot = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(opening.capital.liabilityTotal == (try Money("600", currency: .eur)))
        #expect(snapshot.capital.liabilityTotal == (try Money("0", currency: .eur)))
        let change = try #require(snapshot.capital.liabilityChange)
        #expect(change.amount == (try Money("-600", currency: .eur)))
        #expect(change.compactPercent == (try ExactDecimal("-100")))
        #expect(change.basisDate == fixture.period.start)
    }

    @Test func liabilityChangeIncludesHistoricalNegativeBalances() throws {
        let fixture = try OverviewProjectionFixture()
        let source = try fixture.read(expenses: ["150"])
        let original = try #require(source.ledger.events.first)
        let expense = try LedgerEvent(
            id: original.id, metadata: original.metadata,
            dates: .init(financialDate: FinancialDate(year: 2026, month: 9, day: 5), recordedAt: fixture.instant),
            content: original.content)
        let card = try Account(metadata: fixture.metadata, name: "Card", type: .credit)
        let cardUnit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: card.id), currency: .eur)
        let income = try EventComponent(
            metadata: fixture.metadata, purpose: .income, amount: Money("100", currency: .eur))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: .init(spaceID: fixture.space, id: income.id), unit: fixture.unit,
            amount: income.amount)
        let credited = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(financialDate: FinancialDate(year: 2026, month: 9, day: 20), recordedAt: fixture.instant),
            content: .init(components: [income], movements: [movement]))
        let firstComplete = try FinancialDate(year: 2026, month: 9, day: 10)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account, card], units: [fixture.unit, cardUnit],
            openings: [
                AccountOpening(
                    metadata: fixture.metadata, unit: fixture.unit, amount: Money("100", currency: .eur),
                    date: FinancialDate(year: 2026, month: 8, day: 1)),
                AccountOpening(
                    metadata: fixture.metadata, unit: cardUnit, amount: Money("-500", currency: .eur),
                    date: firstComplete),
            ],
            events: [expense, credited], catalog: source.ledger.catalog)
        let read = try fixture.read(book: book)
        let opening = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: firstComplete, instant: fixture.instant))
        let snapshot = try NativeOverviewProjection.calculate(
            read: read, query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(opening.capital.liabilityTotal == (try Money("550", currency: .eur)))
        #expect(snapshot.capital.liabilityTotal == (try Money("500", currency: .eur)))
        #expect(snapshot.capital.assetTotal == (try Money("50", currency: .eur)))
        let change = try #require(snapshot.capital.liabilityChange)
        #expect(change.amount == (try Money("-50", currency: .eur)))
        #expect(change.compactPercent == (try ExactDecimal("-9")))
        #expect(change.basisDate == firstComplete)
    }

    @Test func tripNamesLinkedRecordsThatTheReportLeavesOut() throws {
        let fixture = try OverviewProjectionFixture()
        let source = try fixture.read(expenses: ["50", "30", "20"])
        let events = source.ledger.events
        let later = try LedgerEvent(
            id: events[1].id, metadata: events[1].metadata,
            dates: .init(financialDate: fixture.today.adding(days: 5), recordedAt: fixture.instant),
            content: events[1].content)
        let excluded = try LedgerEvent(
            id: events[2].id, metadata: events[2].metadata, dates: events[2].dates,
            content: .init(
                components: events[2].content.components, movements: events[2].content.movements,
                classifications: events[2].content.classifications,
                annotations: .init(excludedFromReports: true)))
        let read = try fixture.read(
            book: LedgerBook(
                spaceID: fixture.space, accounts: source.ledger.accounts, units: source.ledger.units,
                openings: source.ledger.openings, events: [events[0], later, excluded],
                catalog: source.ledger.catalog))
        let trip = try NativeOverviewTrip(
            definition: .init(
                name: "Synthetic trip", kind: .trip, dates: .init(start: fixture.period.start, end: fixture.period.end),
                budget: Money("500", currency: .eur)),
            linkedEventIDs: Set([events[0], later, excluded].map(\.id.rawValue)))
        let projection = try NativeOverviewTripProjection.calculate(trip: trip, read: read, today: fixture.today)
        #expect(projection.spent?.money == (try Money("50", currency: .eur)))
        #expect(projection.unavailableEventIDs.isEmpty)
        #expect(projection.uncountedEventIDs == [later.id.rawValue, excluded.id.rawValue])
    }
}
