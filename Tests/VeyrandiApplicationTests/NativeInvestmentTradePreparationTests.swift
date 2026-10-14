import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentTradePreparationTests {
    @Test func buyReviewKeepsStableOriginalIntentAndCurrentFullAuthority() throws {
        let fixture = try NativeEntryFixture()
        let initial = try fixture.read(
            LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book)
        var ownerInput = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        ownerInput.name = "Synthetic holding"; ownerInput.unitName = "shares"; ownerInput.currency = .eur
        ownerInput.date = try fixture.day.adding(days: -1)
        let opening = try NativeInvestmentOpening(
            quantity: .init("10"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur))
        let owner = try NativeInvestmentPreparation.prepare(
            ownerInput, opening: opening, read: initial, deviceID: fixture.device, at: fixture.instant)
        let read = try fixture.read(initial.ledger.applying(owner.command, at: fixture.instant).book)
        var input = NativeInvestmentTradeInput(
            source: read.ledger.capital.holdings[0], side: .buy, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(input.unit == nil)
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let amounts = try NativeInvestmentTradeAmounts(
            quantity: .init("5"), gross: Money("60", currency: .eur), fees: Money("2", currency: .eur))
        let prepared = try NativeInvestmentTradePreparation.prepare(
            input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.expectedBasis == read.basis)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.review.event.id == input.eventID)
        #expect(prepared.review.trade.id == input.tradeID)
        #expect(prepared.review.movement.id == input.movementID)
        #expect(prepared.review.source == input.source)
        #expect(prepared.account.id == fixture.source.id)
        #expect(prepared.cashUnit.id == fixture.sourceUnit.id)
        #expect(prepared.asset.asset.id == owner.asset.asset.id)
        let beforeCash = try Money("500", currency: .eur)
        #expect(
            prepared.projection.beforeBalances.first(where: { $0.unit.id == fixture.sourceUnit.id })?.basis
                == .anchored(beforeCash))
        #expect(
            try NativeInvestmentTradePreparation.prepare(
                input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant) == prepared)
        let fifteen = try ExactDecimal("15")
        #expect(prepared.projection.after.holding.value?.quantity == fifteen)
        #expect(read.ledger.events.isEmpty)
    }
    @Test func missingUnitForeignScopeCurrencyMismatchAndAnchorDateCannotPrepare() throws {
        let fixture = try NativeEntryFixture()
        let read = try ownerRead(fixture)
        let source = read.ledger.capital.holdings[0]
        var input = NativeInvestmentTradeInput(
            source: source, side: .buy, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        let amounts = try NativeInvestmentTradeAmounts(
            quantity: .init("5"), gross: Money("60", currency: .eur), fees: Money("2", currency: .eur))
        #expect(throws: DomainValidationError.invalidState("investment cash unit required")) {
            try NativeInvestmentTradePreparation.prepare(
                input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.unit = .init(spaceID: SpaceID(), id: fixture.sourceUnit.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeInvestmentTradePreparation.prepare(
                input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let wrongMoney = try NativeInvestmentTradeAmounts(
            quantity: .init("5"), gross: Money("60", currency: .usd), fees: Money("2", currency: .usd))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try NativeInvestmentTradePreparation.prepare(
                input, amounts: wrongMoney, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.date = source.position.basis.asOf
        #expect(throws: DomainValidationError.invalidValue("investment trade review")) {
            try NativeInvestmentTradePreparation.prepare(
                input, amounts: amounts, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        #expect(read.ledger.events.isEmpty)
    }
    @Test func oversaleAndChangedReviewDayRequireCorrectionWithoutCreatingCash() throws {
        let fixture = try NativeEntryFixture(); let read = try ownerRead(fixture)
        let source = read.ledger.capital.holdings[0]
        var input = NativeInvestmentTradeInput(
            source: source, side: .sell, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.unit = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        let oversale = try NativeInvestmentTradeAmounts(
            quantity: .init("11"), gross: Money("100", currency: .eur), fees: Money("1", currency: .eur))
        #expect(throws: DomainValidationError.outOfRange("inventory oversale")) {
            try NativeInvestmentTradePreparation.prepare(
                input, amounts: oversale, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        let current = try NativeInvestmentTradeAmounts(
            quantity: .init("3"), gross: Money("45", currency: .eur), fees: Money("1", currency: .eur))
        #expect(throws: DomainValidationError.invalidState("investment trade review date changed")) {
            try NativeInvestmentTradePreparation.prepare(
                input, amounts: current, read: read, deviceID: fixture.device,
                at: fixture.instant.addingTimeInterval(86400))
        }
        #expect(read.ledger.capital.holdings[0].records.trades.isEmpty)
    }
    private func ownerRead(_ fixture: NativeEntryFixture) throws -> FinancialEngineRead {
        let initial = try fixture.read(
            LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book)
        var ownerInput = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        ownerInput.name = "Synthetic holding"; ownerInput.unitName = "shares"; ownerInput.currency = .eur
        ownerInput.date = try fixture.day.adding(days: -1)
        let opening = try NativeInvestmentOpening(
            quantity: .init("10"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur))
        let prepared = try NativeInvestmentPreparation.prepare(
            ownerInput, opening: opening, read: initial, deviceID: fixture.device, at: fixture.instant)
        return try fixture.read(initial.ledger.applying(prepared.command, at: fixture.instant).book)
    }

}
