import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentTradeProjectionTests {
    @Test func reviewedBuyProjectsExactCashQuantityAndCostWithoutMutatingAcceptedRead() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let review = try InvestmentTradeFixture.review(
            fixture, read: read, side: .buy, quantity: "5", gross: "60", fee: "2")
        let projection = try InvestmentTradeProjection.evaluate(review, read: read)
        let quantity = try ExactDecimal("15")
        let cost = try ExactRational(ExactDecimal("162"))
        #expect(projection.after.holding.value?.quantity == quantity)
        #expect(projection.after.holding.value?.currentBasis?.value == cost)
        #expect(projection.holding.records.trades.count == 1)
        let cash = try Money("438", currency: .eur)
        #expect(
            projection.balances.first(where: { $0.unit.id == fixture.sourceUnit.id })?.basis
                == .anchored(cash))
        #expect(read.ledger.events.isEmpty)
        #expect(read.ledger.capital.holdings[0].records.trades.isEmpty)
    }
}

struct InvestmentTradeFixture {
    static func read(_ fixture: NativeLedgerFixture, knownCost: Bool = true) throws -> FinancialEngineRead {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let asset = Asset(
            metadata: metadata,
            definition: try .init(name: "Synthetic holding", kind: .share, unitName: "shares", quantityPrecision: 2))
        let anchor = try fixture.day.adding(days: -1)
        let cost = knownCost ? try Money("100", currency: .eur) : nil
        let position = try AssetPosition(
            metadata: metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(quantity: .init("10"), ownership: .init("0.5"), cost: cost, asOf: anchor))
        let lot = try CostLot(
            metadata: metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(acquired: anchor, quantity: .init("10"), cost: cost))
        let holding = try InvestmentHoldingPlan(position: position, costCurrency: .eur, records: .init(lots: [lot]))
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        return try fixture.read(
            book.applying(
                fixture.command("holding owner", [.investmentAsset(.init(asset: asset)), .investmentHolding(holding)]),
                at: fixture.instant
            ).book)
    }
    static func review(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, side: TradeSide, quantity: String, gross: String,
        fee: String
    ) throws -> ReviewedInvestmentTrade {
        let source = read.ledger.capital.holdings[0]
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let principal = try EventComponent(
            metadata: metadata, purpose: .assetPrincipal, amount: Money(gross, currency: .eur))
        let fees = try EventComponent(metadata: metadata, purpose: .fee, amount: Money(fee, currency: .eur))
        let principalRef = ScopedReference<EventComponent>(spaceID: fixture.space, id: principal.id)
        let feeRef = ScopedReference<EventComponent>(spaceID: fixture.space, id: fees.id)
        let event = try LedgerEvent(
            metadata: metadata, dates: .init(financialDate: fixture.day, recordedAt: fixture.instant),
            content: .init(
                components: [principal, fees],
                movements: [
                    AccountMovement(
                        metadata: metadata, component: principalRef, unit: fixture.sourceUnit,
                        amount: side == .buy ? principal.amount.negated() : principal.amount),
                    AccountMovement(
                        metadata: metadata, component: feeRef, unit: fixture.sourceUnit, amount: fees.amount.negated()),
                ]))
        let position = ScopedReference<AssetPosition>(spaceID: fixture.space, id: source.position.id)
        let eventRef = ScopedReference<LedgerEvent>(spaceID: fixture.space, id: event.id)
        let movement = try AssetMovement(
            metadata: metadata, position: position,
            definition: .init(
                kind: side == .buy ? .acquisition : .disposal, quantity: .init(quantity), date: fixture.day,
                cashEvent: eventRef))
        let trade = try Trade(
            metadata: metadata, position: position, cashEvent: eventRef,
            terms: .init(
                side: side, quantity: .init(quantity), gross: principal.amount, fees: fees.amount, date: fixture.day))
        return try .init(
            basis: read.basis, source: source, event: event, movement: movement, trade: trade,
            acquisitionLotID: .init(),
            disposalIDs: Dictionary(uniqueKeysWithValues: source.records.lots.map { ($0.id, .init()) }),
            cutoff: fixture.day, timeZoneIdentifier: "UTC")
    }
}

struct NativeInvestmentTradeOwnershipTests {
    @Test("The gain counts only the units that the person still holds", arguments: [("4", "15"), ("10", nil)])
    func gainAfterASale(sold: String, expected: String?) throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let review = try InvestmentTradeFixture.review(
            fixture, read: read, side: .sell, quantity: sold, gross: "150", fee: "0.01")
        let sale = try InvestmentTradeProjection.evaluate(review, read: read).holding
        let asset = read.ledger.capital.assets[0].asset
        let quote = try PriceObservation(
            metadata: asset.metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                unitPrice: Money("15", currency: .eur), financialDate: fixture.day, observedAt: fixture.instant,
                origin: .manual))
        let priced = try InvestmentAsset(
            asset: asset, quotes: [quote], selectedQuote: .init(spaceID: fixture.space, id: quote.id))
        let book = try LedgerBook(
            spaceID: fixture.space, generation: read.ledger.generation, accounts: read.ledger.accounts,
            units: read.ledger.units, openings: read.ledger.openings, events: [review.event],
            capital: .init(assets: [priced], holdings: [sale]))
        let evaluation = NativeInvestmentCalculation.value(
            sale, read: try fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(evaluation?.valuation?.value != nil)
        #expect(
            NativeInvestmentCalculation.gain(evaluation)?.value
                == (try expected.map { ExactRational(try ExactDecimal($0)) }))
    }

    @Test func twoHoldingsCannotClaimTheSameTradeCashComponents() throws {
        let fixture = try NativeLedgerFixture()
        let read = try InvestmentTradeFixture.read(fixture)
        let review = try InvestmentTradeFixture.review(
            fixture, read: read, side: .buy, quantity: "5", gross: "60", fee: "2")
        let first = try InvestmentTradeProjection.evaluate(review, read: read).holding
        let second = try clone(first, space: fixture.space)
        #expect(throws: DomainValidationError.invalidValue("investment actual component reused")) {
            try LedgerBook(
                spaceID: fixture.space, generation: read.ledger.generation, accounts: read.ledger.accounts,
                units: read.ledger.units, openings: read.ledger.openings, events: [review.event],
                capital: .init(assets: read.ledger.capital.assets, holdings: [first, second]))
        }
    }
    private func clone(_ source: InvestmentHoldingPlan, space: SpaceID) throws -> InvestmentHoldingPlan {
        let position = try AssetPosition(
            metadata: source.position.metadata, asset: source.position.asset, account: source.position.account,
            basis: source.position.basis)
        let reference = ScopedReference<AssetPosition>(spaceID: space, id: position.id)
        let oldTrade = source.records.trades[0]
        let trade = try Trade(
            metadata: oldTrade.metadata, position: reference, cashEvent: oldTrade.cashEvent, terms: oldTrade.terms)
        let oldMovement = source.records.movements[0]
        let movement = try AssetMovement(
            metadata: oldMovement.metadata, position: reference, definition: oldMovement.definition)
        let lots = try source.records.lots.map {
            try CostLot(metadata: $0.metadata, position: reference, basis: $0.basis)
        }
        let tradeRef = ScopedReference<Trade>(spaceID: space, id: trade.id)
        let selection = try TradeCashSelection(trade: tradeRef, components: source.records.cashSelections[0].components)
        let movementCost = try #require(source.records.movementCosts[oldMovement.id])
        return try .init(
            position: position, costCurrency: source.costCurrency,
            records: .init(
                movements: [movement], lots: lots, trades: [trade], acquisitionTrades: [lots[1].id: tradeRef],
                cashSelections: [selection], movementCosts: [movement.id: movementCost]
            ))
    }
}
