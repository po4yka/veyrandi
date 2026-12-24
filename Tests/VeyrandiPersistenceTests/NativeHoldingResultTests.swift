import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeHoldingResultTests {
    private static func read(
        _ fixture: NativeLedgerFixture, price: Money?, cost: String? = "100"
    ) throws -> FinancialEngineRead {
        let read = try InvestmentTradeFixture.read(fixture, cost: cost)
        guard let price else { return read }
        let asset = read.ledger.capital.assets[0].asset
        let quote = try PriceObservation(
            metadata: asset.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                unitPrice: price, financialDate: fixture.day, observedAt: fixture.instant, origin: .manual))
        let priced = try InvestmentAsset(
            asset: asset, quotes: [quote], selectedQuote: .init(spaceID: fixture.space, id: quote.id))
        return try fixture.read(
            LedgerBook(
                spaceID: fixture.space, generation: read.ledger.generation, accounts: read.ledger.accounts,
                units: read.ledger.units, openings: read.ledger.openings, events: [],
                capital: .init(assets: [priced], holdings: read.ledger.capital.holdings)))
    }

    private static func trading(
        _ quantity: String, gross: String, fee: String, side: TradeSide = .sell, _ fixture: NativeLedgerFixture,
        read: FinancialEngineRead
    ) throws -> FinancialEngineRead {
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: side, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input,
            amounts: .init(
                quantity: .init(quantity), gross: Money(gross, currency: .eur), fees: Money(fee, currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        return try fixture.read(read.ledger.applying(prepared.command, at: fixture.instant).book)
    }

    private static func receiving(
        _ amount: String, _ fixture: NativeLedgerFixture, read: FinancialEngineRead
    ) throws -> FinancialEngineRead {
        let unit = ScopedReference<AccountUnit>(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let prepared = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .distribution(amount: Money(amount, currency: .eur), unit: unit))
        return try fixture.read(read.ledger.applying(prepared.command, at: fixture.instant).book)
    }

    private static func result(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead
    ) throws -> NativeHoldingResult {
        try #require(
            NativeHoldingResult.value(
                NativeInvestmentCalculation.value(
                    read.ledger.capital.holdings[0], read: read, cutoff: fixture.day, at: fixture.instant)))
    }

    private func eur(_ text: String) throws -> ExactQuantity {
        .init(value: ExactRational(try ExactDecimal(text)), unit: .money(.eur))
    }

    @Test("Each part counts the share of the person and the total is their sum")
    func heldSoldAndIncomePartsMakeTheTotal() throws {
        let fixture = try NativeLedgerFixture()
        var read = try Self.read(fixture, price: Money("15", currency: .eur))
        read = try Self.receiving("5", fixture, read: read)
        read = try Self.trading("4", gross: "60", fee: "2", fixture, read: read)
        let result = try Self.result(fixture, read: read)
        #expect(result.value == (try eur("45")))
        #expect(result.held?.paid == (try eur("30")))
        #expect(result.held?.gain == (try eur("15")))
        #expect(result.sold?.paid == (try eur("20")))
        #expect(result.sold?.value == (try eur("29")))
        #expect(result.sold?.gain == (try eur("9")))
        #expect(result.income == [try eur("5")])
        #expect(result.fees == (try eur("1")))
        #expect(result.total == (try eur("29")))
        #expect(result.percent?.value == (try ExactDecimal("58")))
        #expect(!result.isHeldOnly)
    }

    @Test("A sold holding keeps its realized result and has no held part")
    func aSoldHoldingKeepsItsResult() throws {
        let fixture = try NativeLedgerFixture()
        let read = try Self.trading(
            "10", gross: "70", fee: "0", fixture, read: Self.read(fixture, price: Money("15", currency: .eur)))
        let result = try Self.result(fixture, read: read)
        #expect(result.held == nil)
        #expect(result.fees == nil)
        #expect(result.total == (try eur("-15")))
        #expect(result.percent?.value == (try ExactDecimal("-30")))
    }

    @Test("A missing price leaves the value, the held gain and the total unavailable")
    func aMissingPriceIsNotZero() throws {
        let fixture = try NativeLedgerFixture()
        let read = try Self.trading("4", gross: "60", fee: "0", fixture, read: Self.read(fixture, price: nil))
        let result = try Self.result(fixture, read: read)
        #expect(result.value == nil)
        #expect(result.held?.paid == (try eur("30")))
        #expect(result.held?.gain == nil)
        #expect(result.sold?.gain == (try eur("10")))
        #expect(result.total == nil)
        #expect(result.percent == nil)
    }

    @Test("An unknown cost and a price in another currency give a value and no gain")
    func anUnknownCostOrAnotherCurrencyGivesNoGain() throws {
        let fixture = try NativeLedgerFixture()
        let unknown = try Self.result(
            fixture, read: Self.read(fixture, price: Money("15", currency: .eur), cost: nil))
        #expect(unknown.value == (try eur("75")))
        #expect(unknown.held?.paid == nil)
        #expect(unknown.total == nil)
        #expect(!unknown.mixesCurrencies)
        let foreign = try Self.result(fixture, read: Self.read(fixture, price: Money("15", currency: .usd)))
        #expect(foreign.value?.unit == .money(.usd))
        #expect(foreign.held?.paid == (try eur("50")))
        #expect(foreign.mixesCurrencies)
        #expect(foreign.total == nil)
        #expect(foreign.percent == nil)
        #expect(foreign.isHeldOnly)
    }

    @Test("Income in another currency than the price keeps its amount and gives no total")
    func incomeInAnotherCurrencyGivesNoTotal() throws {
        let fixture = try NativeLedgerFixture()
        let read = try Self.receiving(
            "5", fixture, read: Self.read(fixture, price: Money("15", currency: .usd), cost: nil))
        let result = try Self.result(fixture, read: read)
        #expect(result.value?.unit == .money(.usd))
        #expect(result.income == [try eur("5")])
        #expect(result.mixesCurrencies)
        #expect(result.total == nil)
        #expect(result.percent == nil)
    }

    @Test("A purchase fee and two sales count one time and the percent is whole")
    func feesOfEachTradeCountOneTime() throws {
        let fixture = try NativeLedgerFixture()
        var read = try Self.read(fixture, price: Money("15", currency: .eur))
        read = try Self.trading("5", gross: "60", fee: "3", side: .buy, fixture, read: read)
        read = try Self.trading("3", gross: "45", fee: "1", fixture, read: read)
        read = try Self.trading("2", gross: "30", fee: "1", fixture, read: read)
        let result = try Self.result(fixture, read: read)
        #expect(result.value == (try eur("75")))
        #expect(result.sold?.value == (try eur("36.5")))
        #expect(result.fees == (try eur("2.5")))
        #expect(result.total == (try eur("30")))
        #expect(result.percent?.value == (try ExactDecimal("37")))
        #expect(result.percent?.wasRounded == true)
    }

    @Test("A reversed sale leaves no realized result and no fee")
    func aReversedSaleDoesNotCount() throws {
        let fixture = try NativeLedgerFixture()
        let read = try Self.trading(
            "4", gross: "60", fee: "2", fixture, read: Self.read(fixture, price: Money("15", currency: .eur)))
        let trade = try #require(read.ledger.capital.holdings[0].records.trades.last)
        let reversal = try InvestmentReversalFixture.prepare(fixture, read: read, trade: trade.id)
        let result = try Self.result(
            fixture, read: fixture.read(read.ledger.applying(reversal.command, at: fixture.instant).book))
        #expect(result.isHeldOnly)
        #expect(result.fees == nil)
        #expect(result.total == (try eur("25")))
    }

    @Test("Income with no held or sold units gives no total")
    func incomeAloneIsNoTotal() throws {
        let fixture = try NativeLedgerFixture()
        var read = try Self.read(fixture, price: Money("15", currency: .eur), cost: nil)
        read = try Self.receiving("5", fixture, read: read)
        let emptied = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .zero, addedCost: nil))
        read = try fixture.read(read.ledger.applying(emptied.command, at: fixture.instant).book)
        let result = try Self.result(fixture, read: read)
        #expect(result.held == nil)
        #expect(result.sold == nil)
        #expect(result.income == [try eur("5")])
        #expect(result.total == nil)
        #expect(result.percent == nil)
    }

    @Test("A correction to fewer units removes their cost and is not a loss")
    func aCorrectionIsNotALoss() throws {
        let fixture = try NativeLedgerFixture()
        var read = try Self.read(fixture, price: Money("15", currency: .eur))
        let corrected = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .init("3"), addedCost: nil))
        read = try fixture.read(read.ledger.applying(corrected.command, at: fixture.instant).book)
        let result = try Self.result(fixture, read: read)
        #expect(result.held?.paid == (try eur("15")))
        #expect(result.total == (try eur("7.5")))
        #expect(result.percent?.value == (try ExactDecimal("50")))
    }

    @Test("A holding with a zero cost has a total and no percent")
    func aZeroCostHasNoPercent() throws {
        let fixture = try NativeLedgerFixture()
        let result = try Self.result(
            fixture, read: Self.read(fixture, price: Money("15", currency: .eur), cost: "0"))
        #expect(result.total == (try eur("75")))
        #expect(result.percent == nil)
    }
}
