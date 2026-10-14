import Foundation
import Testing
import VeyrandiCore

struct NativeInvestmentOpeningBoundaryTests {
    @Test func anyAcceptedTradeOrMultipleOpeningLotsRequireAnotherCorrectionRoute() throws {
        let fixture = try NativeLedgerFixture(); let original = try InvestmentTradeFixture.read(fixture)
        let trade = try InvestmentTradeFixture.review(
            fixture, read: original, side: .buy, quantity: "5", gross: "60", fee: "2")
        let expected = ExpectedLedgerRevision(
            target: .assetPosition(.init(spaceID: fixture.space, id: trade.source.position.id)),
            revision: trade.source.position.metadata.revision)
        let bought = try original.ledger.applying(
            fixture.command(
                "buy", [.reviewedInvestmentTrade(trade)],
                identity: CommandIdentity(payloadDigest: "buy", expectedRevisions: [expected])), at: fixture.instant
        ).book
        let current = try fixture.read(bought)
        let review = try OpeningCorrectionFixture.review(fixture, read: current)
        #expect(throws: DomainValidationError.invalidState("investment opening has retained history")) {
            try InvestmentOpeningProjection.evaluate(review, read: current, at: fixture.instant)
        }
        let source = original.ledger.capital.holdings[0]
        let lots = try (0..<2).map { _ in
            try CostLot(
                metadata: source.position.metadata, position: .init(spaceID: fixture.space, id: source.position.id),
                basis: .init(
                    acquired: source.position.basis.asOf, quantity: .init("5"), cost: Money("50", currency: .eur)))
        }
        let multi = try InvestmentHoldingPlan(position: source.position, costCurrency: .eur, records: .init(lots: lots))
        let base = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        let installed = try fixture.read(
            base.applying(
                fixture.command(
                    "multi", [.investmentAsset(original.ledger.capital.assets[0]), .investmentHolding(multi)]),
                at: fixture.instant
            ).book)
        let multiple = try OpeningCorrectionFixture.review(fixture, read: installed)
        #expect(throws: DomainValidationError.invalidState("investment opening has retained history")) {
            try InvestmentOpeningProjection.evaluate(multiple, read: installed, at: fixture.instant)
        }
    }
    @Test func staleSourceWrongLotPrecisionAndChangedDayCannotCorrectAnOpening() throws {
        let fixture = try NativeLedgerFixture(); let read = try InvestmentTradeFixture.read(fixture)
        let original = try OpeningCorrectionFixture.review(fixture, read: read)
        let accepted = try read.ledger.applying(
            OpeningCorrectionFixture.command(original, fixture: fixture), at: fixture.instant
        ).book
        #expect(throws: DomainValidationError.conflict) {
            try InvestmentOpeningProjection.evaluate(original, read: fixture.read(accepted), at: fixture.instant)
        }
        let wrongLot = try ReviewedInvestmentOpening(
            basis: read.basis, source: original.source, opening: original.opening, costCurrency: .eur, account: nil,
            openingLotID: .init(), cutoff: fixture.day, timeZoneIdentifier: "UTC")
        #expect(throws: DomainValidationError.invalidValue("investment opening lot identity")) {
            try InvestmentOpeningProjection.evaluate(wrongLot, read: read, at: fixture.instant)
        }
        let fractional = try OpeningCorrectionFixture.review(fixture, read: read, quantity: "12.001")
        #expect(throws: DomainValidationError.outOfRange("asset quantity precision")) {
            try InvestmentOpeningProjection.evaluate(fractional, read: read, at: fixture.instant)
        }
        #expect(throws: DomainValidationError.invalidState("investment opening review date changed")) {
            try InvestmentOpeningProjection.evaluate(
                original, read: read, at: fixture.instant.addingTimeInterval(86400))
        }
        let compound = try fixture.command(
            "compound", [.reviewedInvestmentOpening(original), .investmentAsset(read.ledger.capital.assets[0])])
        #expect(throws: DomainValidationError.invalidValue("investment opening requires separate review")) {
            try read.ledger.applying(compound, at: fixture.instant)
        }
    }
}
