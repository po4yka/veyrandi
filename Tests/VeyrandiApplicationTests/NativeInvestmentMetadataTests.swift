import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentMetadataTests {
    @Test func metadataCorrectionRetainsPricedHoldingAndCashAndRejectsIncompatiblePrecision() throws {
        let fixture = try NativeEntryFixture()
        let before = try priced(fixture)
        let source = before.ledger.capital.assets[0]
        var input = NativeInvestmentMetadataInput(source: source)
        input.name = "Corrected asset"; input.symbol = "CORR"; input.unitName = "units"
        let prepared = try NativeInvestmentMetadataPreparation.prepare(
            input, read: before, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.original == source)
        #expect(prepared.expectedBasis == before.basis)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.owner.asset.id == source.asset.id)
        #expect(prepared.owner.quotes == source.quotes)
        #expect(prepared.owner.selectedQuote == source.selectedQuote)
        #expect(prepared.owner.actions == source.actions)
        #expect(prepared.owner.maximumAgeBySource == source.maximumAgeBySource)
        let accepted = try before.ledger.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.capital.assets[0].asset.definition.name == "Corrected asset")
        #expect(accepted.capital.holdings == before.ledger.capital.holdings)
        #expect(accepted.events == before.ledger.events)
        #expect(try accepted.balances(asOf: fixture.day) == before.ledger.balances(asOf: fixture.day))
        #expect(
            try NativeInvestmentMetadataPreparation.prepare(
                input, read: before, deviceID: fixture.device, at: fixture.instant) == prepared)
        input.quantityPrecision = 1
        #expect(throws: DomainValidationError.outOfRange("asset quantity precision")) {
            try NativeInvestmentMetadataPreparation.prepare(
                input, read: before, deviceID: fixture.device, at: fixture.instant)
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeInvestmentMetadataPreparation.prepare(
                NativeInvestmentMetadataInput(source: source), read: fixture.read(LedgerBook(spaceID: SpaceID())),
                deviceID: fixture.device, at: fixture.instant)
        }
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentMetadataPreparation.prepare(
                NativeInvestmentMetadataInput(source: source), read: fixture.read(accepted), deviceID: fixture.device,
                at: fixture.instant)
        }
    }
    private func priced(_ fixture: NativeEntryFixture) throws -> FinancialEngineRead {
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(base)
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.name = "Synthetic shares"; input.unitName = "shares"; input.currency = .eur
        let owner = try NativeInvestmentPreparation.prepare(
            input,
            opening: .init(quantity: .init("10.25"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let installed = try fixture.read(base.applying(owner.command, at: fixture.instant).book)
        var priceInput = try NativeInvestmentPriceInput(source: installed.ledger.capital.assets[0], cutoff: fixture.day)
        priceInput.currency = .eur
        let price = try NativeInvestmentPricePreparation.prepare(
            priceInput, price: Money("20", currency: .eur), read: installed, deviceID: fixture.device,
            at: fixture.instant)
        return try fixture.read(installed.ledger.applying(price.command, at: fixture.instant).book)
    }
}
