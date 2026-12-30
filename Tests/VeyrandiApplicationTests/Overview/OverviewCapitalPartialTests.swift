import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

struct OverviewCapitalPartialTests {
    @Test func aMissingPriceAndAMissingRateLeaveTheKnownPartMarkedAsPartial() throws {
        let fixture = try OverviewProjectionFixture()
        let dollars = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let openings = [
            try AccountOpening(
                metadata: fixture.metadata, unit: fixture.unit, amount: Money("1000", currency: .eur),
                date: fixture.period.start),
            try AccountOpening(
                metadata: fixture.metadata, unit: dollars, amount: Money("100", currency: .usd),
                date: fixture.period.start),
        ]
        let fund = try Self.unpricedFund(fixture)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit, dollars], openings: openings,
            capital: .init(assets: [fund.asset], holdings: [fund.holding]))
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant)
        ).capital
        #expect(capital.netWorth == nil)
        #expect(capital.assetTotal == nil)
        let partial = try #require(capital.partial)
        #expect(partial.assets == (try Money("1000", currency: .eur)))
        #expect(partial.liabilities == (try Money("0", currency: .eur)))
        #expect(partial.netWorth == (try Money("1000", currency: .eur)))
        #expect(!partial.estimates.netWorth)
        #expect(
            capital.missing == [
                .rate(.usd), .price(holding: fund.holding.position.id, name: "Index fund"),
            ])
    }

    @Test func aPartialSubtractsKnownLiabilitiesAndMarksAConvertedPartAsEstimate() throws {
        let fixture = try OverviewProjectionFixture()
        let dollars = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: fixture.account.id), currency: .usd)
        let card = try Account(metadata: fixture.metadata, name: "Card", type: .credit)
        let cardUnit = try AccountUnit(
            metadata: fixture.metadata, account: .init(spaceID: fixture.space, id: card.id), currency: .eur)
        let openings = try [
            (dollars, "10", Currency.usd), (cardUnit, "-0.01", Currency.eur),
        ].map { unit, amount, currency in
            try AccountOpening(
                metadata: fixture.metadata, unit: unit, amount: Money(amount, currency: currency),
                date: fixture.period.start)
        }
        let fund = try Self.unpricedFund(fixture)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account, card], units: [dollars, cardUnit], openings: openings,
            capital: .init(assets: [fund.asset], holdings: [fund.holding]))
        let rate = try ExchangeRateBasis(
            pair: .init(source: .usd, destination: .eur), rate: ExactDecimal("0.333333"),
            provenance: .init(
                source: "Manual", date: fixture.period.start, observedAt: fixture.instant, manualOverride: true))
        let query = try NativeOverviewQuery(
            period: fixture.period, today: fixture.today, reportingCurrency: .eur, rates: [rate],
            valuationInstant: fixture.instant, timeZone: .gmt)
        let capital = try NativeOverviewProjection.calculate(read: fixture.read(book: book), query: query).capital
        #expect(capital.netWorth == nil)
        let partial = try #require(capital.partial)
        #expect(partial.assets == (try Money("3.33", currency: .eur)))
        #expect(partial.liabilities == (try Money("0.01", currency: .eur)))
        #expect(partial.netWorth == (try Money("3.32", currency: .eur)))
        #expect(partial.estimates.assets)
        #expect(!partial.estimates.liabilities)
        #expect(partial.estimates.netWorth)
        #expect(capital.missing == [.price(holding: fund.holding.position.id, name: "Index fund")])
    }

    @Test func aCompleteTotalHasNoPartialAndNoMissingValue() throws {
        let fixture = try OverviewProjectionFixture()
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(expenses: []), query: overviewQuery(day: fixture.today, instant: fixture.instant)
        ).capital
        #expect(capital.netWorth == (try Money("1000", currency: .eur)))
        #expect(capital.partial == nil)
        #expect(capital.missing.isEmpty)
    }

    @Test func aNewBookWithOneZeroAccountHasNoMissingValue() throws {
        let fixture = try OverviewProjectionFixture()
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("0", currency: .eur),
            date: fixture.today)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit], openings: [opening])
        let snapshot = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant))
        #expect(snapshot.capital.netWorth == (try Money("0", currency: .eur)))
        #expect(!snapshot.gaps.isEmpty)
        #expect(!snapshot.hasMissingValues)
    }

    @Test func anAccountWithNoOpeningBalanceIsNamedAsMissing() throws {
        let fixture = try OverviewProjectionFixture()
        let book = try LedgerBook(spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit])
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant)
        ).capital
        #expect(capital.netWorth == nil)
        #expect(capital.partial == nil)
        #expect(capital.missing == [.opening(unit: fixture.unit.id, name: "Bank")])
    }

    @Test func aSavedMonthEndFillsAMonthThatRecordsCannotCalculate() throws {
        let fixture = try OverviewProjectionFixture()
        let june = try FinancialDate(year: 2026, month: 6, day: 30)
        let august = try FinancialDate(year: 2026, month: 8, day: 31)
        let julyEnd = try FinancialDate(year: 2026, month: 7, day: 31)
        let later = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant.addingTimeInterval(60))
        let saved = try [
            (june, "1", Currency.eur, fixture.metadata), (june, "6950", .eur, later), (julyEnd, "70", .usd, later),
            (august, "1", .eur, fixture.metadata),
        ].map { date, amount, currency, metadata in
            try CapitalSnapshot(
                metadata: metadata, date: date, origin: .monthEnd, currency: currency,
                assets: Money(amount, currency: currency), liabilities: Money("0", currency: currency),
                netWorth: Money(amount, currency: currency), estimates: .exact)
        }
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("1000", currency: .eur),
            date: FinancialDate(year: 2026, month: 8, day: 1))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit], openings: [opening],
            capital: .init(snapshots: saved))
        let monthly = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant)
        ).capital.monthly
        let filled = try #require(monthly.first { $0.date == june })
        #expect(filled.netWorth == (try Money("6950", currency: .eur)))
        #expect(filled.isSaved)
        #expect(filled.change == nil)
        let calculated = try #require(monthly.first { $0.date == august })
        #expect(calculated.netWorth == (try Money("1000", currency: .eur)))
        #expect(!calculated.isSaved)
        let july = try #require(monthly.first { $0.date == julyEnd })
        #expect(july.netWorth == nil)
        #expect(!july.isSaved)
        #expect(filled.positions == nil)
        #expect(calculated.positions != nil)
    }

    @Test func aCalculatedMonthEndKeepsTheRowsOfThatDate() throws {
        let fixture = try OverviewProjectionFixture()
        let august = try FinancialDate(year: 2026, month: 8, day: 31)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("1000", currency: .eur),
            date: FinancialDate(year: 2026, month: 8, day: 1))
        let category = try VeyrandiCore.Category(
            metadata: fixture.metadata, name: "Food", applicability: .expense, color: .housing)
        let component = try EventComponent(
            metadata: fixture.metadata, purpose: .expense, amount: Money("250", currency: .eur))
        let reference = ScopedReference<EventComponent>(spaceID: fixture.space, id: component.id)
        let split = try ClassificationSplit(
            metadata: fixture.metadata, component: reference, amount: component.amount,
            category: .init(spaceID: fixture.space, id: category.id))
        let movement = try AccountMovement(
            metadata: fixture.metadata, component: reference, unit: fixture.unit, amount: component.amount.negated())
        let expense = try LedgerEvent(
            metadata: fixture.metadata,
            dates: .init(financialDate: FinancialDate(year: 2026, month: 9, day: 10), recordedAt: fixture.instant),
            content: .init(components: [component], movements: [movement], classifications: [split]))
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [fixture.account], units: [fixture.unit], openings: [opening],
            events: [expense], catalog: .init(categories: [category]))
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant)
        ).capital
        let point = try #require(capital.monthly.first { $0.date == august })
        let row = try #require(point.positions?.first { $0.accountUnitID == fixture.unit.id })
        #expect(row.amount == (try Money("1000", currency: .eur)))
        #expect(point.netWorth == (try Money("1000", currency: .eur)))
        let today = try #require(capital.assets.first { $0.accountUnitID == fixture.unit.id })
        #expect(today.amount == (try Money("750", currency: .eur)))
        let current = try #require(capital.monthly.first { $0.date == fixture.today })
        #expect(current.positions?.first { $0.accountUnitID == fixture.unit.id }?.amount == today.amount)
        let july = try #require(capital.monthly.first { $0.date.month == 7 })
        #expect(july.netWorth == nil)
        #expect(july.positions?.first { $0.accountUnitID == fixture.unit.id }?.amount == nil)
    }

    @Test func aLiabilityOpenedTodayHasNoChangeSinceToday() throws {
        let fixture = try OverviewProjectionFixture()
        let credit = try Account(id: fixture.account.id, metadata: fixture.metadata, name: "Credit", type: .credit)
        let opening = try AccountOpening(
            metadata: fixture.metadata, unit: fixture.unit, amount: Money("-500", currency: .eur), date: fixture.today)
        let book = try LedgerBook(
            spaceID: fixture.space, accounts: [credit], units: [fixture.unit], openings: [opening])
        let capital = try NativeOverviewProjection.calculate(
            read: fixture.read(book: book), query: overviewQuery(day: fixture.today, instant: fixture.instant)
        ).capital
        #expect(capital.liabilityTotal == (try Money("500", currency: .eur)))
        #expect(capital.liabilityChange == nil)
    }

    private static func unpricedFund(
        _ fixture: OverviewProjectionFixture
    ) throws -> (asset: InvestmentAsset, holding: InvestmentHoldingPlan) {
        let asset = try Asset(
            metadata: fixture.metadata,
            definition: .init(name: "Index fund", kind: .fund, unitName: "unit", quantityPrecision: 0))
        let position = try AssetPosition(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(quantity: ExactDecimal("3"), cost: Money("300", currency: .eur), asOf: fixture.period.start))
        let lot = try CostLot(
            metadata: fixture.metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(
                acquired: fixture.period.start, quantity: ExactDecimal("3"), cost: Money("300", currency: .eur)))
        return (
            try InvestmentAsset(asset: asset, quotes: []),
            try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        )
    }
}
