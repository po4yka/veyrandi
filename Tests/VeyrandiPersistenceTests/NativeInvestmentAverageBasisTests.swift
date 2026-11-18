import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

/// Average cost: a record inserted before an accepted sale changes the average that the sale used. The holding
/// basis must follow the cost history, so the last sale of the holding stays possible.
struct NativeInvestmentAverageBasisTests {
    /// The synthetic holding of 10 units that cost EUR 100, one day before the fixture day, with the average policy.
    private static func read(_ fixture: NativeLedgerFixture) throws -> FinancialEngineRead {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let asset = Asset(
            metadata: metadata,
            definition: try .init(name: "Synthetic holding", kind: .share, unitName: "shares", quantityPrecision: 2))
        let anchor = try fixture.day.adding(days: -1)
        let cost = try Money("100", currency: .eur)
        let position = try AssetPosition(
            metadata: metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                quantity: .init("10"), ownership: .init("0.5"), cost: cost, asOf: anchor, costPolicy: .average))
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

    private static func instant(_ fixture: NativeLedgerFixture, _ day: FinancialDate) -> Date {
        fixture.instant.addingTimeInterval(Double(fixture.day.days(to: day)) * 86_400)
    }

    /// Accepts one trade dated `date`, entered on `today`.
    private static func trade(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, _ side: TradeSide, _ quantity: String,
        gross: String, on date: FinancialDate, today: FinancialDate
    ) throws -> FinancialEngineRead {
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: side, cutoff: today, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        input.date = date
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input,
            amounts: .init(
                quantity: .init(quantity), gross: Money(gross, currency: .eur), fees: Money("0", currency: .eur)),
            read: read, deviceID: fixture.device, at: instant(fixture, today))
        return try fixture.read(read.ledger.applying(prepared.command, at: instant(fixture, today)).book)
    }

    private static func basis(
        _ fixture: NativeLedgerFixture, read: FinancialEngineRead, on day: FinancialDate
    ) throws -> (holding: ExactRational?, history: ExactRational?) {
        let value = try InvestmentEngine.evaluate(
            read.ledger.capital.holdings[0], read: read, cutoff: day, at: instant(fixture, day))
        let lots = value.cost.value?.inventory.lots ?? []
        let history = try lots.reduce(ExactRational.zero) { try $0.adding($1.cost?.value ?? .zero) }
        return (value.holding.value?.currentBasis?.value, history)
    }

    private func rational(_ text: String) throws -> ExactRational { ExactRational(try ExactDecimal(text)) }

    @Test func aBackdatedBuyChangesTheCostOfALaterSale() throws {
        let fixture = try NativeLedgerFixture()
        let early = try fixture.day.adding(days: 3)
        let today = try fixture.day.adding(days: 10)
        var read = try Self.read(fixture)
        // 5 of 10 units at an average of 10: the sale removes 50.
        read = try Self.trade(fixture, read: read, .sell, "5", gross: "60", on: today, today: today)
        #expect(try Self.basis(fixture, read: read, on: today).holding == (try rational("50")))
        // The buy of 10 for 200 is dated before the sale, so the sale average is 300 / 20 = 15 and it removes 75.
        read = try Self.trade(fixture, read: read, .buy, "10", gross: "200", on: early, today: today)
        let after = try Self.basis(fixture, read: read, on: today)
        #expect(after.holding == (try rational("225")))
        #expect(after.history == (try rational("225")))
        // The last 15 units leave with the whole basis.
        read = try Self.trade(fixture, read: read, .sell, "15", gross: "300", on: today, today: today)
        let closed = try Self.basis(fixture, read: read, on: today)
        #expect(closed.holding == .zero)
        #expect(closed.history == .zero)
    }

    @Test func aSameDayBuyAfterASaleChangesTheCostOfThatSale() throws {
        let fixture = try NativeLedgerFixture()
        var read = try Self.read(fixture)
        read = try Self.trade(fixture, read: read, .sell, "5", gross: "60", on: fixture.day, today: fixture.day)
        // Buys apply before sells inside one date.
        read = try Self.trade(fixture, read: read, .buy, "10", gross: "200", on: fixture.day, today: fixture.day)
        let after = try Self.basis(fixture, read: read, on: fixture.day)
        #expect(after.holding == (try rational("225")))
        #expect(after.history == (try rational("225")))
        _ = try Self.trade(fixture, read: read, .sell, "15", gross: "300", on: fixture.day, today: fixture.day)
    }

    @Test func reversingAnEarlierBuyChangesTheCostOfALaterSale() throws {
        let fixture = try NativeLedgerFixture()
        let early = try fixture.day.adding(days: 3)
        let today = try fixture.day.adding(days: 10)
        var read = try Self.read(fixture)
        read = try Self.trade(fixture, read: read, .buy, "10", gross: "200", on: early, today: early)
        let bought = try #require(read.ledger.capital.holdings[0].records.trades.first).id
        // 5 of 20 units at an average of 15: the sale removes 75 and takes the opening lot first.
        read = try Self.trade(fixture, read: read, .sell, "5", gross: "100", on: today, today: today)
        #expect(try Self.basis(fixture, read: read, on: today).holding == (try rational("225")))
        let reversal = try NativeInvestmentReversalPreparation.prepare(
            position: read.ledger.capital.holdings[0].position.id, trade: bought, reason: "Duplicate entry",
            read: read, deviceID: fixture.device, operationID: UUID(), at: Self.instant(fixture, today),
            cutoff: today, timeZoneIdentifier: "UTC")
        read = try fixture.read(read.ledger.applying(reversal.command, at: Self.instant(fixture, today)).book)
        // Without the buy the sale average is 10, so it removes 50 of the opening 100.
        let after = try Self.basis(fixture, read: read, on: today)
        #expect(after.holding == (try rational("50")))
        #expect(after.history == (try rational("50")))
        _ = try Self.trade(fixture, read: read, .sell, "5", gross: "80", on: today, today: today)
    }

    /// Two same-day sales are reviewed on one book and accepted in the other order. The review that is made first is
    /// stale after the second one, so it is refused with the named conflict and the book stays as it was. A sale
    /// is therefore never replayed before an accepted sale of the same day by creation time.
    @Test func aSameDaySaleReviewedBeforeAnAcceptedOneIsRefusedAsStale() throws {
        let fixture = try NativeLedgerFixture()
        let start = try Self.read(fixture)
        func prepare(quantity: String, at instant: Date) throws -> LedgerCommand {
            var input = NativeInvestmentTradeInput(
                source: start.ledger.capital.holdings[0], side: .sell, cutoff: fixture.day, timeZoneIdentifier: "UTC")
            input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
            input.date = fixture.day
            return try NativeInvestmentTradePreparation.prepare(
                input,
                amounts: .init(
                    quantity: .init(quantity), gross: Money("60", currency: .eur), fees: Money("0", currency: .eur)),
                read: start, deviceID: fixture.device, at: instant
            ).command
        }
        let early = fixture.instant.addingTimeInterval(60)
        let late = fixture.instant.addingTimeInterval(120)
        let first = try prepare(quantity: "3", at: early)
        let second = try prepare(quantity: "5", at: late)
        let book = try start.ledger.applying(second, at: late).book
        #expect(throws: DomainValidationError.conflict) { try book.applying(first, at: late.addingTimeInterval(60)) }
        let value = try Self.basis(fixture, read: fixture.read(book), on: fixture.day)
        #expect(value.holding == value.history)
        #expect(value.holding == (try rational("50")))
    }

    @Test func aBookWhoseHoldingBasisDiffersFromItsCostHistoryIsRefused() throws {
        let fixture = try NativeLedgerFixture()
        let early = try fixture.day.adding(days: 3)
        let today = try fixture.day.adding(days: 10)
        var read = try Self.read(fixture)
        read = try Self.trade(fixture, read: read, .sell, "5", gross: "60", on: today, today: today)
        read = try Self.trade(fixture, read: read, .buy, "10", gross: "200", on: early, today: today)
        let book = read.ledger
        let holding = book.capital.holdings[0]
        let records = holding.records
        let sale = try #require(records.movements.first { $0.definition.kind == .disposal })
        var costs = records.movementCosts
        // The cost that the sale had before the backdated buy.
        costs[sale.id] = MoneyCalculations.quantity(try Money("50", currency: .eur))
        let stale = try InvestmentHoldingPlan(
            position: holding.position, costCurrency: holding.costCurrency,
            records: .init(
                movements: records.movements, lots: records.lots, trades: records.trades,
                disposals: records.disposals, acquisitionTrades: records.acquisitionTrades,
                cashSelections: records.cashSelections, corporateLots: records.corporateLots, movementCosts: costs,
                basisTreatments: records.basisTreatments, adjustmentCosts: records.adjustmentCosts))
        #expect(throws: DomainValidationError.invalidValue("holding basis disagrees with cost history")) {
            try LedgerBook(
                spaceID: book.spaceID, generation: book.generation, accounts: book.accounts, units: book.units,
                openings: book.openings, events: book.events, catalog: book.catalog, planning: book.planning,
                capital: .init(
                    debts: book.capital.debts, assets: book.capital.assets, holdings: [stale],
                    noncash: book.capital.noncash, snapshots: book.capital.snapshots),
                execution: book.execution)
        }
    }
}

/// A reversed corporate action has no financial effect, so it does not block an opening correction.
struct NativeInvestmentOpeningReversalTests {
    private func reversed(
        _ kind: NativeInvestmentActionKind, fixture: NativeLedgerFixture
    ) throws -> FinancialEngineRead {
        let read = try InvestmentTradeFixture.read(fixture)
        let action = try InvestmentActionFixture.prepare(fixture, read: read, kind: kind)
        let book = try read.ledger.applying(action.command, at: fixture.instant).book
        // The effective action blocks the opening correction.
        let current = try fixture.read(book)
        #expect(throws: DomainValidationError.self) {
            try InvestmentOpeningProjection.evaluate(
                OpeningCorrectionFixture.review(fixture, read: current), read: current, at: fixture.instant)
        }
        let reversal = try NativeActionReversalPreparation.prepare(
            position: book.capital.holdings[0].position.id, action: action.review.action.id,
            reason: "Synthetic reversal", read: current, deviceID: fixture.device, operationID: UUID(),
            at: fixture.instant, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        return try fixture.read(book.applying(reversal.command, at: fixture.instant).book)
    }

    private func correct(_ read: FinancialEngineRead, fixture: NativeLedgerFixture) throws -> LedgerBook {
        let review = try OpeningCorrectionFixture.review(fixture, read: read)
        _ = try InvestmentOpeningProjection.evaluate(review, read: read, at: fixture.instant)
        return try read.ledger.applying(
            OpeningCorrectionFixture.command(review, fixture: fixture), at: fixture.instant
        ).book
    }

    @Test func aReversedSplitDoesNotBlockAnOpeningCorrection() throws {
        let fixture = try NativeLedgerFixture()
        let read = try reversed(.split(numerator: .init("2"), denominator: .init("1")), fixture: fixture)
        let book = try correct(read, fixture: fixture)
        let value = try InvestmentEngine.evaluate(
            book.capital.holdings[0], read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.quantity == (try ExactDecimal("12")))
        // The reversed action stays in history.
        #expect(book.capital.assets[0].actions.map(\.metadata.state.hasFinancialEffect) == [false])
    }

    @Test func aReversedCorrectionUpDoesNotBlockAnOpeningCorrection() throws {
        let fixture = try NativeLedgerFixture()
        let read = try reversed(
            .correction(quantity: .init("12"), addedCost: Money("30", currency: .eur)), fixture: fixture)
        let removedLots = read.ledger.capital.holdings[0].records.lots.filter {
            !$0.metadata.state.hasFinancialEffect
        }
        #expect(removedLots.count == 1)
        let book = try correct(read, fixture: fixture)
        let value = try InvestmentEngine.evaluate(
            book.capital.holdings[0], read: fixture.read(book), cutoff: fixture.day, at: fixture.instant)
        #expect(value.holding.value?.quantity == (try ExactDecimal("12")))
        #expect(value.cost.value?.inventory.lots.map(\.quantity) == [try ExactDecimal("12")])
        // The lot that the reversed correction added stays in history, without a financial effect.
        let kept = book.capital.holdings[0].records.lots.filter { !$0.metadata.state.hasFinancialEffect }
        #expect(kept.map(\.id) == removedLots.map(\.id))
        #expect(try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space) == book)
    }

    @Test func aZeroOpeningWithAReversedCorrectionUpAcceptsAnOpeningCorrection() throws {
        let fixture = try NativeLedgerFixture()
        var read = try InvestmentTradeFixture.read(fixture)
        // The opening correction to zero removes the opening lot.
        let zero = try OpeningCorrectionFixture.review(fixture, read: read, quantity: "0", cost: nil)
        read = try fixture.read(
            read.ledger.applying(OpeningCorrectionFixture.command(zero, fixture: fixture), at: fixture.instant).book)
        let action = try InvestmentActionFixture.prepare(
            fixture, read: read, kind: .correction(quantity: .init("3"), addedCost: Money("30", currency: .eur)))
        let updated = try read.ledger.applying(action.command, at: fixture.instant).book
        let current = try fixture.read(updated)
        let reversal = try NativeActionReversalPreparation.prepare(
            position: updated.capital.holdings[0].position.id, action: action.review.action.id,
            reason: "Synthetic reversal", read: current, deviceID: fixture.device, operationID: UUID(),
            at: fixture.instant, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        read = try fixture.read(updated.applying(reversal.command, at: fixture.instant).book)
        let book = try correct(read, fixture: fixture)
        let lots = book.capital.holdings[0].records.lots
        #expect(Set(lots.map(\.id)).count == lots.count)
        #expect(lots.filter { $0.metadata.state.hasFinancialEffect }.map(\.basis.quantity) == [try ExactDecimal("12")])
        #expect(try LedgerArchive.decode(LedgerArchive.encode(book), spaceID: fixture.space) == book)
    }

    @Test func aRemovedLotOfAReversedCorrectionKeepsItsOwnMetadata() throws {
        let fixture = try NativeLedgerFixture()
        let read = try reversed(
            .correction(quantity: .init("12"), addedCost: Money("30", currency: .eur)), fixture: fixture)
        let removed = read.ledger.capital.holdings[0].records.lots.filter { !$0.metadata.state.hasFinancialEffect }
        // Two corrections: the opening lot revision then differs from the one of the removed lot.
        let first = try fixture.read(correct(read, fixture: fixture))
        let review = try OpeningCorrectionFixture.review(fixture, read: first, quantity: "13")
        let book = try first.ledger.applying(
            OpeningCorrectionFixture.command(review, fixture: fixture), at: fixture.instant
        ).book
        let kept = book.capital.holdings[0].records.lots.filter { !$0.metadata.state.hasFinancialEffect }
        #expect(kept.map(\.metadata) == removed.map(\.metadata))
    }
}
