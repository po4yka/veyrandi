import Testing
import VeyrandiApplication
import VeyrandiCore

struct NativeInvestmentPreparationTests {
    @Test func exactOpeningCapturesOriginalBasisAndStableOwnerIdentitiesWithoutCash() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        #expect(input.currency == nil)
        input.currency = .eur; input.name = "Synthetic shares"; input.unitName = "shares"
        let opening = try NativeInvestmentOpening(
            quantity: .init("10"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur))
        let prepared = try NativeInvestmentPreparation.prepare(
            input, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(prepared.expectedBasis == read.basis)
        #expect(prepared.command.identity.operationID == input.operationID)
        #expect(prepared.asset.asset.id == input.assetID)
        #expect(prepared.holding.position.id == input.positionID)
        #expect(prepared.holding.records.lots.map(\.id) == [input.openingLotID])
        let duplicate = try NativeInvestmentPreparation.prepare(
            input, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        #expect(duplicate == prepared)
        let accepted = try book.applying(prepared.command, at: fixture.instant).book
        #expect(accepted.capital.holdings.count == 1)
        #expect(accepted.events.isEmpty)
        let half = try ExactDecimal("0.5")
        #expect(accepted.capital.holdings[0].position.basis.ownership == half)
        #expect(
            try accepted.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("500", currency: .eur)))
    }
    @Test("The gain compares the owned share of the value with the same share of the cost")
    func anOpeningPriceGivesTheGain() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        var input = NativeInvestmentInput(
            spaceID: fixture.space, cutoff: fixture.day, currency: .eur, unitName: "shares")
        input.name = "Synthetic shares"
        for (cost, expected) in [("100", "25"), ("200", "-25")] {
            let opening = try NativeInvestmentOpening(
                quantity: .init("10"), ownershipPercent: .init("50"), cost: Money(cost, currency: .eur),
                price: Money("15", currency: .eur))
            let prepared = try NativeInvestmentPreparation.prepare(
                input, opening: opening, read: fixture.read(book), deviceID: fixture.device, at: fixture.instant)
            #expect(prepared.asset.selectedQuote?.id == input.quoteID)
            let read = try fixture.read(book.applying(prepared.command, at: fixture.instant).book)
            let evaluation = NativeInvestmentCalculation.value(
                prepared.holding, read: read, cutoff: fixture.day, at: fixture.instant)
            #expect(NativeInvestmentCalculation.gain(evaluation)?.value == .init(try ExactDecimal(expected)))
        }
        let unknown = try NativeInvestmentOpening(
            quantity: .init("10"), ownershipPercent: .init("50"), cost: nil, price: Money("15", currency: .eur))
        let prepared = try NativeInvestmentPreparation.prepare(
            input, opening: unknown, read: fixture.read(book), deviceID: fixture.device, at: fixture.instant)
        let read = try fixture.read(book.applying(prepared.command, at: fixture.instant).book)
        let evaluation = NativeInvestmentCalculation.value(
            prepared.holding, read: read, cutoff: fixture.day, at: fixture.instant)
        #expect(evaluation?.valuation?.value != nil)
        #expect(NativeInvestmentCalculation.gain(evaluation) == nil)
        #expect(throws: DomainValidationError.self) {
            let foreign = try NativeInvestmentOpening(
                quantity: .init("10"), ownershipPercent: .init("50"), cost: nil, price: Money("15", currency: .usd))
            _ = try NativeInvestmentPreparation.prepare(
                input, opening: foreign, read: fixture.read(book), deviceID: fixture.device, at: fixture.instant)
        }
    }
    @Test func missingCurrencyForeignAccountFutureAnchorAndExcessPrecisionDoNotPrepare() throws {
        let fixture = try NativeEntryFixture()
        let book = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let read = try fixture.read(book)
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.name = "Synthetic shares"; input.unitName = "shares"
        let opening = try NativeInvestmentOpening(quantity: .init("10"), ownershipPercent: .init("50"), cost: nil)
        #expect(throws: DomainValidationError.invalidState("investment currency required")) {
            try NativeInvestmentPreparation.prepare(
                input, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.currency = .eur
        input.account = .init(spaceID: SpaceID(), id: fixture.source.id)
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeInvestmentPreparation.prepare(
                input, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.account = nil; input.date = try fixture.day.adding(days: 1)
        #expect(throws: DomainValidationError.outOfRange("future investment anchor")) {
            try NativeInvestmentPreparation.prepare(
                input, opening: opening, read: read, deviceID: fixture.device, at: fixture.instant)
        }
        input.date = fixture.day
        let fractional = try NativeInvestmentOpening(
            quantity: .init("10.001"), ownershipPercent: .init("50"), cost: nil)
        #expect(throws: DomainValidationError.self) {
            try NativeInvestmentPreparation.prepare(
                input, opening: fractional, read: read, deviceID: fixture.device, at: fixture.instant)
        }
    }

    @Test func ownerFormCannotRetargetItsCapturedSpaceToAnotherCurrentBook() throws {
        let fixture = try NativeEntryFixture()
        var input = NativeInvestmentInput(spaceID: fixture.space, cutoff: fixture.day)
        input.name = "Synthetic shares"; input.unitName = "shares"; input.currency = .eur
        let opening = try NativeInvestmentOpening(quantity: .init("10"), ownershipPercent: .init("50"), cost: nil)
        let other = try fixture.read(LedgerBook(spaceID: SpaceID()))
        #expect(throws: DomainValidationError.scopeMismatch) {
            try NativeInvestmentPreparation.prepare(
                input, opening: opening, read: other, deviceID: fixture.device, at: fixture.instant)
        }
    }

}
