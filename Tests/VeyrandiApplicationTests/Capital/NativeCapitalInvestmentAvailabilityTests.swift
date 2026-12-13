import Foundation
import Testing
@testable import VeyrandiApplication
import VeyrandiCore

struct NativeCapitalInvestmentAvailabilityTests {
    private let fixture: OverviewProjectionFixture

    init() throws {
        fixture = try OverviewProjectionFixture()
    }

    private func holdingBook(
        asOf: FinancialDate, lotDate: FinancialDate, quantity: String = "10"
    ) throws -> (LedgerBook, InvestmentAsset) {
        let asset = try Asset(
            metadata: fixture.metadata,
            definition: .init(name: "Fund", kind: .fund, unitName: "unit", quantityPrecision: 0))
        let position = try AssetPosition(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(quantity: ExactDecimal(quantity), cost: Money("100", currency: .eur), asOf: asOf))
        let lot = try CostLot(
            metadata: fixture.metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(acquired: lotDate, quantity: ExactDecimal(quantity), cost: Money("100", currency: .eur)))
        let quote = try PriceObservation(
            metadata: fixture.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                unitPrice: Money("12", currency: .eur), financialDate: lotDate, observedAt: fixture.instant,
                origin: .provider(identifier: "Feed", vintage: "1")))
        let investment = try InvestmentAsset(
            asset: asset, quotes: [quote], selectedQuote: .init(spaceID: fixture.space, id: quote.id),
            maximumAgeBySource: ["Feed": 3 * 86_400])
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        let book = try LedgerBook(spaceID: fixture.space, capital: .init(assets: [investment], holdings: [holding]))
        return (book, investment)
    }

    private func day(_ year: Int, _ month: Int, _ day: Int) throws -> FinancialDate {
        try FinancialDate(year: year, month: month, day: day)
    }

    @Test func openingValueMatchesTheThrowingInitializer() throws {
        let cost = try Money("100", currency: .eur)
        let opening = try #require(
            NativeInvestmentOpening.value(
                quantity: ExactDecimal("10"), ownershipPercent: ExactDecimal("50"), cost: cost))
        let expected = try NativeInvestmentOpening(
            quantity: ExactDecimal("10"), ownershipPercent: ExactDecimal("50"), cost: cost)
        #expect(opening == expected)
    }

    @Test func priceInputOpensForOwnQuotesAndIsNilForAForeignQuote() throws {
        let (book, asset) = try holdingBook(asOf: day(2026, 8, 1), lotDate: day(2026, 8, 1))
        let owned = try #require(asset.quotes.first)
        let input = try #require(
            NativeInvestmentPriceInput.value(source: asset, cutoff: fixture.today, editing: owned))
        #expect(input.quoteID == owned.id)
        let other = try holdingBook(asOf: day(2026, 8, 1), lotDate: day(2026, 8, 1)).1
        let foreign = try #require(other.quotes.first)
        #expect(NativeInvestmentPriceInput.value(source: asset, cutoff: fixture.today, editing: foreign) == nil)
        #expect(book.capital.assets == [asset])
    }

    @Test func actionInputEarliestDateIsTheDayAfterTheBasisOrNilAtTheLastDate() throws {
        let first = try holdingBook(asOf: day(2026, 8, 1), lotDate: day(2026, 8, 1)).0
        let source = try #require(first.capital.holdings.first)
        let input = NativeInvestmentActionInput(source: source, cutoff: fixture.today, timeZoneIdentifier: "UTC")
        #expect(input.earliestDate == (try day(2026, 8, 2)))
        let end = try day(9999, 12, 31)
        let late = try holdingBook(asOf: end, lotDate: day(2026, 8, 1)).0
        let lateSource = try #require(late.capital.holdings.first)
        let lateInput = NativeInvestmentActionInput(
            source: lateSource, cutoff: fixture.today, timeZoneIdentifier: "UTC")
        #expect(lateInput.earliestDate == nil)
    }

    @Test func calculationMatchesTheEngineAndLotQuantityNeedsAPositiveAmount() throws {
        let book = try holdingBook(asOf: day(2026, 8, 1), lotDate: day(2026, 8, 1)).0
        let source = try #require(book.capital.holdings.first)
        let read = try fixture.read(book: book)
        let value = try #require(
            NativeInvestmentCalculation.value(source, read: read, cutoff: fixture.today, at: fixture.instant))
        let expected = try InvestmentEngine.evaluate(
            source, read: read.investments, cutoff: fixture.today, at: fixture.instant)
        #expect(value == expected)
        let empty = try fixture.read(expenses: [])
        #expect(
            NativeInvestmentCalculation.value(source, read: empty, cutoff: fixture.today, at: fixture.instant) == nil)
        let lot = try #require(source.records.lots.first)
        let reference = ScopedReference<CostLot>(spaceID: fixture.space, id: lot.id)
        let selected = try #require(NativeInvestmentCalculation.lotQuantity(lot: reference, quantity: .one))
        #expect(selected.quantity == .one)
        #expect(NativeInvestmentCalculation.lotQuantity(lot: reference, quantity: .zero) == nil)
    }

    private func noncash(value: String, ownership: String, freshness: Int = 30) throws -> NoncashPosition {
        try NoncashPosition(
            metadata: fixture.metadata,
            definition: .init(
                name: "Flat", direction: .asset, ownership: ExactDecimal(ownership), freshnessDays: freshness),
            valuations: [
                .init(
                    date: day(2026, 9, 1), value: Money(value, currency: .eur), source: "Appraisal",
                    recordedAt: fixture.instant)
            ])
    }

    @Test func noncashOwnedValueIsTheOwnedShare() throws {
        let position = try noncash(value: "1000", ownership: "0.5")
        let owned = try #require(position.ownedValueIfKnown(asOf: fixture.today))
        let exact = try position.ownedValue(asOf: fixture.today)
        #expect(owned == exact)
        #expect(position.ownedValueIfKnown(asOf: try day(2026, 8, 1)) == nil)
    }

    @Test func noncashStaleTestFollowsTheFreshnessWindow() throws {
        let position = try noncash(value: "1000", ownership: "1")
        #expect(!position.isStaleIfKnown(asOf: fixture.today))
        #expect(position.isStaleIfKnown(asOf: try day(2026, 10, 12)))
    }

    @Test func portfolioReviewMatchesTheReadAndOverviewQueryNeedsAValidWeekday() throws {
        let book = try holdingBook(asOf: day(2026, 8, 1), lotDate: day(2026, 8, 1)).0
        let read = try fixture.read(book: book)
        let query = try overviewQuery(day: fixture.today, instant: fixture.instant)
        let review = try #require(NativePortfolioReview.value(read, query: query))
        #expect(review == (try NativePortfolioReview.read(read, query: query)))
        let huge = String(repeating: "9", count: 38)
        let large = try holdingBook(asOf: day(2026, 8, 1), lotDate: day(2026, 8, 1), quantity: huge).0
        #expect(NativePortfolioReview.value(try fixture.read(book: large), query: query) == nil)
        let valuation = NativeOverviewValuation(rates: [], instant: fixture.instant, timeZone: .gmt)
        let made = try #require(
            NativeOverviewQuery.value(
                period: query.period, today: fixture.today, firstWeekday: 2, reportingCurrency: .eur,
                valuation: valuation))
        #expect(made.firstWeekday == 2)
        #expect(
            NativeOverviewQuery.value(
                period: query.period, today: fixture.today, firstWeekday: 0, reportingCurrency: .eur,
                valuation: valuation) == nil)
    }

    @Test func monthEndSnapshotsPrepareFromAnEmptyHistory() throws {
        let read = try fixture.read(expenses: [])
        let query = try overviewQuery(day: fixture.today, instant: fixture.instant)
        let prepared = try #require(
            NativeCapitalSnapshotPreparation.monthEndsIfPreparable(
                query: query, read: read, deviceID: UUID(), at: fixture.instant))
        #expect(prepared.snapshots.map(\.origin) == [.monthEnd])
    }
}
