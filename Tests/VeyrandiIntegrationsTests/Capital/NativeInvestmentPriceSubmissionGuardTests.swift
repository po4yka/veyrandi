import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeInvestmentPriceSubmissionTests {
    @Test(arguments: ["units", "clock", "payload"])
    func mismatchedPendingOriginalCannotDispatchOrBecomeNewReview(kind: String) async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture), prepared = try correction(fixture, source: source)
        let command = kind == "payload" ? try changedDigest(prepared.command) : prepared.command
        let original = try NativeReviewedLedgerCommand(
            command: command, basis: prepared.expectedBasis, units: kind == "units" ? [] : source.ledger.units,
            preparedAt: prepared.quote.basis.observedAt.addingTimeInterval(kind == "clock" ? 5 : 0))
        let reviews = try reviewStore(fixture)
        try await reviews.retain(original)
        let submitting = try session(fixture, repository: fixture.repository, reviews: reviews)
        await submitting.load()
        #expect(
            !(await NativeInvestmentPriceSubmission.submit(
                prepared, ledger: submitting, at: prepared.quote.basis.observedAt.addingTimeInterval(10))))
        #expect(try await reviews.lookup(operationID: original.operationID, spaceID: source.basis.spaceID) == original)
        #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == source)
    }

    @Test func anotherReceiptWithSameOperationDoesNotConfirmOriginalQuote() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture), prepared = try correction(fixture, source: source)
        let command = try changedDigest(prepared.command)
        let accepted = try await fixture.repository.commit(
            command, expectedBasis: source.basis, at: prepared.quote.basis.observedAt.addingTimeInterval(5))
        await fixture.session.load()
        #expect(
            !(await NativeInvestmentPriceSubmission.submit(
                prepared, ledger: fixture.session, at: prepared.quote.basis.observedAt.addingTimeInterval(10))))
        #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == accepted.read)
        #expect(accepted.read.ledger.journal.allSatisfy { $0.command != prepared.command })
    }

    @Test func unrelatedAcceptedWriteCannotCurrentizeOriginalQuoteReview() async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture), prepared = try correction(fixture, source: source)
        let account = source.ledger.accounts[0], opening = source.ledger.openings[0]
        let corrected = try NativeAccountCorrection().prepare(
            source: .init(account: account, opening: opening, read: source),
            terms: .init(name: "Changed source", type: account.type, opening: opening.amount, date: opening.date),
            deviceID: fixture.device, at: prepared.quote.basis.observedAt.addingTimeInterval(1))
        let fresh = try await fixture.repository.commit(
            corrected, expectedBasis: source.basis, at: prepared.quote.basis.observedAt.addingTimeInterval(1)
        ).read
        #expect(
            !(await NativeInvestmentPriceSubmission.submit(
                prepared, ledger: fixture.session, at: prepared.quote.basis.observedAt.addingTimeInterval(5))))
        #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == fresh)
        #expect(try await reviewStore(fixture).read(spaceID: source.basis.spaceID).isEmpty)
    }

    @Test(arguments: ["access", "store", "principal"])
    func changedTrustedAuthorityBlocksOriginalQuoteBeforeRetention(kind: String) async throws {
        let fixture = try await NativePlanningSubmissionFixture.make()
        defer { fixture.dispose() }
        let source = try await priced(fixture), prepared = try correction(fixture, source: source)
        let reviews = try reviewStore(fixture)
        let submitting = try session(
            fixture, repository: fixture.repository, reviews: reviews,
            source: PriceChangedAuthority(actual: fixture.repository, kind: kind))
        await submitting.load()
        #expect(
            !(await NativeInvestmentPriceSubmission.submit(
                prepared, ledger: submitting, at: prepared.quote.basis.observedAt.addingTimeInterval(5))))
        #expect(submitting.failure == .conflict)
        #expect(try await fixture.repository.read(spaceID: source.basis.spaceID) == source)
        #expect(try await reviews.read(spaceID: source.basis.spaceID).isEmpty)
    }

    private func changedDigest(_ original: LedgerCommand) throws -> LedgerCommand {
        try .init(
            identity: .init(
                operationID: original.identity.operationID, payloadDigest: "Different exact payload",
                expectedRevisions: original.identity.expectedRevisions),
            operations: original.operations, authorDeviceID: original.authorDeviceID, detailedHistory: true)
    }
}

/// Controlled authority-read change only; no financial or receipt success comes from this test seam.
private struct PriceChangedAuthority: LedgerRepository {
    let actual: SwiftDataLedgerRepository
    let kind: String
    func read(spaceID: SpaceID) async throws -> FinancialEngineRead {
        let read = try await actual.read(spaceID: spaceID), old = read.basis
        let basis = try CalculationReadBasis(
            spaceID: old.spaceID, principal: kind == "principal" ? .init() : old.principal,
            storeID: kind == "store" ? UUID() : old.storeID, storeGeneration: old.storeGeneration,
            accessRevision: kind == "access"
                ? .init(spaceID: spaceID, generation: old.accessRevision.generation.advanced()) : old.accessRevision)
        return try .init(ledger: read.ledger, basis: basis)
    }
    func commit(
        _ command: LedgerCommand, expectedBasis: CalculationReadBasis, at instant: Date
    ) async throws -> LedgerCommitAcceptance {
        throw NativeSubmissionFailure.storage
    }
}
