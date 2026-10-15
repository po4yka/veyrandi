import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentOriginalPriceReviewTests {
    @Test(arguments: ["20", "0.0001"])
    func correctionRetainsOriginalQuoteAndSelectionAtTheCapturedBasis(originalAmount: String) throws {
        let (fixture, book, original) = try fixture(price: originalAmount)
        let oldQuote = try #require(original.quotes.first)
        var input = try NativeInvestmentPriceInput(source: original, cutoff: fixture.day, editing: oldQuote)
        input.date = fixture.day
        let read = try fixture.read(book)
        let proposed = try Money("25", currency: .eur)
        let prepared = try NativeInvestmentPricePreparation.prepare(
            input, price: proposed, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.original == original)
        #expect(prepared.originalQuote == oldQuote)
        #expect(prepared.originalSelectedQuote == oldQuote)
        #expect(prepared.quote.basis.unitPrice == proposed)
        #expect(prepared.quote.basis.financialDate == fixture.day)
        #expect(prepared.quote.basis.origin == .manual)
        #expect(prepared.quote.id == oldQuote.id)
        #expect(prepared.owner.selectedQuote?.id == oldQuote.id)
        #expect(prepared.expectedBasis == read.basis)
        #expect(original.quotes[0].basis.unitPrice.amount.canonicalString == originalAmount)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.events == book.events)
        #expect(accepted.capital.holdings == book.capital.holdings)
        #expect(accepted.capital.assets[0].quotes.count == 1)
        #expect(accepted.capital.assets[0].quotes[0].basis.unitPrice == proposed)
        #expect(try accepted.applying(prepared.command, at: fixture.instant).replayed)
    }
    @Test func newQuotePreservesASeparatePreviouslySelectedQuoteWithoutInventingAnOriginal() throws {
        let (fixture, book, original) = try fixture(price: "20")
        let oldQuote = try #require(original.quotes.first)
        var input = try NativeInvestmentPriceInput(source: original, cutoff: fixture.day)
        input.currency = .eur
        let prepared = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("30", currency: .eur), read: fixture.read(book),
            deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.original == original)
        #expect(prepared.originalQuote == nil)
        #expect(prepared.originalSelectedQuote == oldQuote)
        #expect(prepared.quote.id != oldQuote.id)
        #expect(prepared.owner.quotes.count == 2)
        #expect(prepared.owner.selectedQuote?.id == prepared.quote.id)
        #expect(prepared.original.selectedQuote?.id == oldQuote.id)
    }
    private func fixture(price: String) throws -> (NativeEntryFixture, LedgerBook, InvestmentAsset) {
        let fixture = try NativeEntryFixture()
        let setup = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var ownerInput = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        ownerInput.currency = .eur; ownerInput.name = "Review shares"; ownerInput.unitName = "shares"
        let owner = try NativeInvestmentPreparation.prepare(
            ownerInput,
            opening: .init(quantity: .init("10"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur)),
            read: fixture.read(setup), deviceID: fixture.device, at: fixture.instant)
        let owned = try setup.applying(owner.command, at: fixture.instant).book
        let asset = try #require(owned.capital.assets.first)
        var priceInput = try NativeInvestmentPriceInput(source: asset, cutoff: fixture.day)
        priceInput.currency = .eur; priceInput.date = try fixture.day.adding(days: -1)
        let first = try NativeInvestmentPricePreparation.prepare(
            priceInput, price: Money(price, currency: .eur), read: fixture.read(owned),
            deviceID: fixture.device, at: fixture.instant)
        let priced = try owned.applying(first.command, at: fixture.instant).book
        return (fixture, priced, try #require(priced.capital.assets.first))
    }
}
