import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentPricePreparationTests {
    @Test func explicitQuoteAndCorrectionChangeOnlyValuationAndRetainDetailedOriginalFacts() throws {
        let fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.currency = .eur; input.name = "Synthetic shares"; input.unitName = "shares"
        let opening = try NativeInvestmentOpening(
            quantity: .init("10"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur))
        let prepared = try NativeInvestmentPreparation.prepare(
            input, opening: opening, read: fixture.read(setup), deviceID: fixture.device, at: fixture.instant)
        let source = try setup.applying(prepared.command, at: fixture.instant).book
        let asset = try #require(source.capital.assets.first)
        var quote = try NativeInvestmentPriceInput(source: asset, cutoff: fixture.day)
        #expect(quote.currency == nil); quote.currency = .eur
        let reviewed = try NativeInvestmentPricePreparation.prepare(
            quote, price: Money("20", currency: .eur), read: fixture.read(source), deviceID: fixture.device,
            at: fixture.instant)
        #expect(reviewed.command.identity.operationID == quote.operationID)
        #expect(reviewed.quote.id == quote.quoteID)
        let priced = try source.applying(reviewed.command, at: fixture.instant).book
        let holding = try #require(priced.capital.holdings.first)
        let evaluation = try InvestmentEngine.evaluate(
            holding, read: fixture.read(priced).investments, cutoff: fixture.day, at: fixture.instant)
        let value = try #require(evaluation.valuation?.value)
        #expect(value.originalValue.value == ExactRational(try ExactDecimal("100")))
        #expect(priced.events == source.events); #expect(priced.capital.holdings == source.capital.holdings)
        let updated = try #require(priced.capital.assets.first)
        let original = try #require(updated.quotes.first)
        let correction = try NativeInvestmentPriceInput(source: updated, cutoff: fixture.day, editing: original)
        let corrected = try NativeInvestmentPricePreparation.prepare(
            correction, price: Money("25", currency: .eur), read: fixture.read(priced), deviceID: fixture.device,
            at: fixture.instant)
        let accepted = try priced.applying(corrected.command, at: fixture.instant).book
        #expect(accepted.capital.assets[0].quotes.count == 1)
        #expect(accepted.capital.assets[0].quotes[0].id == original.id)
        #expect(accepted.capital.assets[0].quotes[0].metadata.revision > original.metadata.revision)
        #expect(accepted.revisions.last?.detailedChange?.before == .investmentAsset(updated))
        #expect(accepted.events == source.events); #expect(accepted.capital.holdings == source.capital.holdings)
    }
}
