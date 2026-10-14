import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentRetainedMetadataTests {
    @Test func retainedMetadataReconstructsOriginalAndProposedOwnerWithSelectedPriceUnchanged() throws {
        let fixture = try NativeEntryFixture(); let read = try priced(fixture)
        let original = read.ledger.capital.assets[0]
        var input = NativeInvestmentMetadataInput(source: original)
        input.name = "Corrected asset"; input.symbol = "CORR"; input.unitName = "units"
        let prepared = try NativeInvestmentMetadataPreparation.prepare(
            input, read: read, deviceID: fixture.device, at: fixture.instant)
        let retained = try NativeReviewedLedgerCommand(
            command: prepared.command, source: read, preparedAt: fixture.instant)
        let result = try NativeInvestmentRetainedPreparation.metadata(retained, read: read)
        let recovered = try #require(result)
        #expect(recovered == prepared)
        #expect(recovered.original == original)
        #expect(recovered.owner.quotes == original.quotes)
        #expect(recovered.owner.selectedQuote == original.selectedQuote)
        #expect(read.ledger.events.isEmpty)
        #expect(read.ledger.capital.assets[0] == original)
    }
    @Test func quoteCorrectionNewOwnerAndMixedPayloadDoNotBecomeMetadataCorrections() throws {
        let fixture = try NativeEntryFixture(); let read = try priced(fixture)
        let original = read.ledger.capital.assets[0]
        let selected = try #require(original.quotes.first { $0.id == original.selectedQuote?.id })
        var input = try NativeInvestmentPriceInput(source: original, cutoff: fixture.day, editing: selected)
        input.currency = .eur
        let price = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("25", currency: .eur), read: read, deviceID: fixture.device, at: fixture.instant)
        let priceReview = try NativeReviewedLedgerCommand(
            command: price.command, source: read, preparedAt: fixture.instant)
        #expect(try NativeInvestmentRetainedPreparation.metadata(priceReview, read: read) == nil)
        var metadata = NativeInvestmentMetadataInput(source: original); metadata.name = "Mixed asset"
        let correction = try NativeInvestmentMetadataPreparation.prepare(
            metadata, read: read, deviceID: fixture.device, at: fixture.instant)
        guard case .investmentAsset(let repriced) = price.command.operations[0] else {
            Issue.record("A quote correction must retain an asset operation"); return
        }
        let mixed = try InvestmentAsset(
            asset: correction.owner.asset, quotes: repriced.quotes, selectedQuote: repriced.selectedQuote,
            maximumAgeBySource: original.maximumAgeBySource, actions: original.actions)
        let command = try fixture.command("mixed", [.investmentAsset(mixed)], identity: correction.command.identity)
        let mixedReview = try NativeReviewedLedgerCommand(
            command: command, basis: read.basis, units: priceReview.units, preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.invalidState("mixed investment asset review")) {
            try NativeInvestmentRetainedPreparation.metadata(mixedReview, read: read)
        }
        let fresh = try fixture.read(
            LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book)
        var create = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        create.name = "New shares"; create.unitName = "shares"; create.currency = .eur
        let owner = try NativeInvestmentPreparation.prepare(
            create, opening: .init(quantity: .init("1"), ownershipPercent: .init("100"), cost: nil),
            read: fresh, deviceID: fixture.device, at: fixture.instant)
        let created = try NativeReviewedLedgerCommand(
            command: owner.command, source: fresh, preparedAt: fixture.instant)
        #expect(try NativeInvestmentRetainedPreparation.metadata(created, read: fresh) == nil)
        let changed = try fixture.read(read.ledger.applying(correction.command, at: fixture.instant).book)
        let retained = try NativeReviewedLedgerCommand(
            command: correction.command, source: read, preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentRetainedPreparation.metadata(retained, read: changed)
        }
        #expect(read.ledger.capital.assets[0] == original)
    }
    private func priced(_ fixture: NativeEntryFixture) throws -> FinancialEngineRead {
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(base)
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.name = "Original shares"; input.unitName = "shares"; input.currency = .eur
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
