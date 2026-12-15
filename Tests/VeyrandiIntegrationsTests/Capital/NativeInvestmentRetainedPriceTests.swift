import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiPresentation

@MainActor
struct NativeInvestmentRetainedPriceTests {
    @Test func failedSaveReopensExactOriginalPriceAndAcceptsTheSameReviewOnce() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture)
        let original = source.ledger.capital.assets[0]
        let quote = try #require(original.quotes.first)
        let input = try NativeInvestmentPriceInput(source: original, cutoff: fixture.day, editing: quote)
        let prepared = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("25", currency: .eur), read: source, deviceID: fixture.device, at: fixture.instant)
        let review = try NativeReviewedLedgerCommand(
            command: prepared.command, source: source, preparedAt: fixture.instant)
        let reviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: fixture.root.appending(path: "reviews.sqlite"), spaceID: source.basis.spaceID)
        try await reviews.retain(review)
        fixture.fault.enabled.withLock { $0 = true }
        let executor = SwiftDataReviewedCommandExecutor(ledger: fixture.repository, reviews: reviews)
        await #expect(throws: (any Error).self) { try await executor.execute(review, at: fixture.instant) }
        let reopened = try SwiftDataLedgerRepository(
            storeURL: fixture.root.appending(path: "ledger.sqlite"), spaceID: source.basis.spaceID,
            localOwner: .init(id: source.basis.principal, displayName: "Synthetic submission owner"), clock: Date.init)
        let reopenedReviews = try SwiftDataLedgerCommandReviewStore(
            storeURL: fixture.root.appending(path: "reviews.sqlite"), spaceID: source.basis.spaceID)
        let retained = try #require(
            try await reopenedReviews.lookup(operationID: review.operationID, spaceID: source.basis.spaceID))
        let read = try await reopened.read(spaceID: source.basis.spaceID)
        #expect(read == source)
        let reconstruction = try NativeInvestmentRetainedPreparation.price(retained, read: read)
        let recovered = try #require(reconstruction)
        #expect(recovered == prepared)
        #expect(recovered.originalQuote == quote)
        #expect(recovered.command == review.command)
        let accepting = SwiftDataReviewedCommandExecutor(ledger: reopened, reviews: reopenedReviews)
        let accepted = try await accepting.execute(retained, at: fixture.instant)
        #expect(accepted.read.ledger.events == source.ledger.events)
        #expect(accepted.read.ledger.capital.holdings == source.ledger.capital.holdings)
        #expect(accepted.read.ledger.capital.assets[0].quotes.count == 1)
        #expect(accepted.read.ledger.capital.assets[0].quotes[0].basis.unitPrice == prepared.quote.basis.unitPrice)
        let duplicate = try await accepting.execute(retained, at: fixture.instant)
        #expect(duplicate.application.replayed)
        #expect(duplicate.read == accepted.read)
        #expect(try await reopenedReviews.read(spaceID: source.basis.spaceID).isEmpty)
    }
    @Test func changedAuthorityUnitsAndActualGenerationCannotBecomeOriginalFacts() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture)
        let original = source.ledger.capital.assets[0]
        let selected = try #require(original.quotes.first)
        let input = try NativeInvestmentPriceInput(source: original, cutoff: fixture.day, editing: selected)
        let value = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("25", currency: .eur), read: source, deviceID: fixture.device, at: fixture.instant)
        let review = try NativeReviewedLedgerCommand(
            command: value.command, source: source, preparedAt: fixture.instant)
        let access = AccessRevision(
            spaceID: source.basis.spaceID, generation: try source.basis.accessRevision.generation.advanced())
        let invalidBases = [
            try CalculationReadBasis(
                spaceID: source.basis.spaceID, principal: source.basis.principal, storeID: UUID(),
                storeGeneration: source.basis.storeGeneration, accessRevision: source.basis.accessRevision),
            try CalculationReadBasis(
                spaceID: source.basis.spaceID, principal: .init(), storeID: source.basis.storeID,
                storeGeneration: source.basis.storeGeneration, accessRevision: source.basis.accessRevision),
            try CalculationReadBasis(
                spaceID: source.basis.spaceID, principal: source.basis.principal, storeID: source.basis.storeID,
                storeGeneration: source.basis.storeGeneration, accessRevision: access),
        ]
        for basis in invalidBases {
            let changed = try FinancialEngineRead(ledger: source.ledger, basis: basis)
            #expect(throws: DomainValidationError.conflict) {
                try NativeInvestmentRetainedPreparation.price(review, read: changed)
            }
        }
        let noUnits = try NativeReviewedLedgerCommand(
            command: value.command, basis: source.basis, units: [], preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentRetainedPreparation.price(noUnits, read: source)
        }
        let account = source.ledger.accounts[0], opening = source.ledger.openings[0]
        let correction = try NativeAccountCorrection().prepare(
            source: .init(account: account, opening: opening, read: source),
            terms: .init(
                name: "New source generation", type: account.type, opening: opening.amount, date: opening.date),
            deviceID: fixture.device, at: fixture.instant)
        let fresh = try await fixture.repository.commit(correction, expectedBasis: source.basis, at: fixture.instant)
            .read
        #expect(fresh.ledger.capital.assets == source.ledger.capital.assets)
        #expect(throws: DomainValidationError.conflict) {
            try NativeInvestmentRetainedPreparation.price(review, read: fresh)
        }
    }
    @Test func newQuoteAndCompoundOrMixedIntentKeepTheirDistinctSourceContext() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture)
        let original = source.ledger.capital.assets[0]
        var input = try NativeInvestmentPriceInput(source: original, cutoff: fixture.day)
        input.currency = .eur
        let value = try NativeInvestmentPricePreparation.prepare(
            input, price: Money("30", currency: .eur), read: source, deviceID: fixture.device, at: fixture.instant)
        let review = try NativeReviewedLedgerCommand(
            command: value.command, source: source, preparedAt: fixture.instant)
        let reconstructed = try NativeInvestmentRetainedPreparation.price(review, read: source)
        let recovered = try #require(reconstructed)
        #expect(recovered == value)
        #expect(recovered.originalQuote == nil)
        #expect(recovered.originalSelectedQuote == original.quotes[0])
        let compound = try LedgerCommand(
            identity: .init(payloadDigest: "compound", expectedRevisions: value.command.identity.expectedRevisions),
            operations: value.command.operations + [.account(source.ledger.accounts[0])], authorDeviceID: fixture.device
        )
        let compoundReview = try NativeReviewedLedgerCommand(
            command: compound, basis: source.basis, units: source.ledger.units, preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.invalidState("retained investment operation")) {
            try NativeInvestmentRetainedPreparation.price(compoundReview, read: source)
        }
        var metadataInput = NativeInvestmentMetadataInput(source: original); metadataInput.name = "Mixed owner"
        let metadata = try NativeInvestmentMetadataPreparation.prepare(
            metadataInput, read: source, deviceID: fixture.device, at: fixture.instant)
        let mixedOwner = try InvestmentAsset(
            asset: metadata.owner.asset, quotes: value.owner.quotes, selectedQuote: value.owner.selectedQuote,
            maximumAgeBySource: value.owner.maximumAgeBySource, actions: value.owner.actions)
        let mixed = try LedgerCommand(
            identity: .init(payloadDigest: "mixed", expectedRevisions: value.command.identity.expectedRevisions),
            operations: [.investmentAsset(mixedOwner)], authorDeviceID: fixture.device)
        let mixedReview = try NativeReviewedLedgerCommand(command: mixed, source: source, preparedAt: fixture.instant)
        #expect(throws: DomainValidationError.invalidState("mixed investment asset review")) {
            try NativeInvestmentRetainedPreparation.price(mixedReview, read: source)
        }
        let metadataReview = try NativeReviewedLedgerCommand(
            command: metadata.command, source: source, preparedAt: fixture.instant)
        #expect(try NativeInvestmentRetainedPreparation.price(metadataReview, read: source) == nil)
        #expect(try NativeInvestmentRetainedPreparation.metadata(metadataReview, read: source) == metadata)
    }
    private func priced(_ fixture: NativePlanningSubmissionFixture) async throws -> FinancialEngineRead {
        let read = try await fixture.repository.read(spaceID: fixture.session.spaceID)
        var input = NativeInvestmentInput(spaceID: read.basis.spaceID, cutoff: fixture.day)
        input.name = "Retained quote shares"; input.unitName = "shares"; input.currency = .eur
        let owner = try NativeInvestmentPreparation.prepare(
            input,
            opening: .init(quantity: .init("10"), ownershipPercent: .init("50"), cost: Money("100", currency: .eur)),
            read: read, deviceID: fixture.device, at: fixture.instant)
        let installed = try await fixture.repository.commit(
            owner.command, expectedBasis: read.basis, at: fixture.instant)
        var price = try NativeInvestmentPriceInput(source: installed.read.ledger.capital.assets[0], cutoff: fixture.day)
        price.currency = .eur
        let prepared = try NativeInvestmentPricePreparation.prepare(
            price, price: Money("20", currency: .eur), read: installed.read, deviceID: fixture.device,
            at: fixture.instant)
        return try await fixture.repository.commit(
            prepared.command, expectedBasis: installed.read.basis, at: fixture.instant
        ).read
    }
}
