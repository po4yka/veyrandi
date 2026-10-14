import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentOpeningCorrectionTests {
    @Test func reviewedOpeningKeepsExactCapitalInputAndCanEnableADatedTradeWithoutCreatingCash() throws {
        let fixture = try NativeEntryFixture()
        let read = try installed(fixture)
        let original = read.ledger.capital.holdings[0]
        var input = NativeInvestmentOpeningCorrectionInput(
            source: original, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        input.date = try fixture.day.adding(days: -1); input.costPolicy = .average
        let cost = try NativeLocalizedDecimalInput.parse(
            try #require(original.position.basis.cost).amount.canonicalString, maximumFractionDigits: 128,
            localeIdentifier: "en_US")
        let opening = try NativeInvestmentOpening(
            quantity: .init("12"), ownershipPercent: .init("50"), cost: Money(cost, currency: .eur))
        let prepared = try NativeInvestmentOpeningPreparation.prepare(
            input, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.expectedBasis == read.basis)
        #expect(prepared.review.source == original)
        #expect(prepared.review.openingLotID == original.records.lots[0].id)
        #expect(prepared.review.opening.cost?.amount == cost)
        #expect(prepared.command.identity.operationID == input.operationID)
        let duplicate = try NativeInvestmentOpeningPreparation.prepare(
            input, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(duplicate == prepared)
        let accepted = try read.ledger.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.events.isEmpty)
        #expect(accepted.capital.holdings[0].position.basis.asOf < fixture.day)
        #expect(try accepted.balances(asOf: fixture.day) == read.ledger.balances(asOf: fixture.day))
    }
    @Test func anEmptyOpeningGetsOneFrozenLotAndWrongScopeCurrencyOrFutureInputIsRejected() throws {
        let fixture = try NativeEntryFixture()
        let read = try installed(fixture, quantity: "0")
        let source = read.ledger.capital.holdings[0]
        #expect(source.records.lots.isEmpty)
        var input = NativeInvestmentOpeningCorrectionInput(
            source: source, cutoff: fixture.day, timeZoneIdentifier: "UTC")
        let value = try NativeInvestmentOpening(quantity: .init("5"), ownershipPercent: .init("100"), cost: nil)
        let prepared = try NativeInvestmentOpeningPreparation.prepare(
            input, opening: value, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.projection.holding.records.lots.map(\.id) == [input.openingLotID])
        #expect(prepared.projection.holding.records.lots[0].metadata.createdAt == fixture.instant)
        input.account = .init(spaceID: SpaceID(), id: fixture.source.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeInvestmentOpeningPreparation.prepare(
                input, opening: value, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.account = nil; input.date = try fixture.day.adding(days: 1)
        #expect(throws: DomainValidationError.invalidValue("investment opening review")) {
            try NativeInvestmentOpeningPreparation.prepare(
                input, opening: value, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.date = fixture.day; input.currency = .usd
        let eurCost = try NativeInvestmentOpening(
            quantity: .init("5"), ownershipPercent: .init("100"), cost: Money("0.0001", currency: .eur))
        #expect(throws: DomainValidationError.currencyMismatch) {
            try NativeInvestmentOpeningPreparation.prepare(
                input, opening: eurCost, read: read, deviceID: fixture.device, at: fixture.instant)
        }
    }
    private func installed(_ fixture: NativeEntryFixture, quantity: String = "10") throws -> FinancialEngineRead {
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.currency = .eur; input.name = "Synthetic shares"; input.unitName = "shares"
        let prepared = try NativeInvestmentPreparation.prepare(
            input,
            opening: .init(
                quantity: .init(quantity), ownershipPercent: .init("100"),
                cost: quantity == "0" ? nil : Money("0.0001", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        return try fixture.read(book.applying(prepared.command, at: fixture.instant).book)
    }
}
