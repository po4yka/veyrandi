import Foundation
import Testing
import VeyrandiCore

@testable import VeyrandiApplication

@Suite("Delivery evidence of an earlier read of the same store")
struct NativeDeliveryEvidenceGenerationTests {
    private let fixture: NativeEntryFixture
    private let short: LedgerBook
    private let long: LedgerBook

    init() throws {
        fixture = try NativeEntryFixture()
        short = try LedgerBook(spaceID: fixture.space).applying(fixture.setup(), at: fixture.instant).book
        long = try short.applying(fixture.command("transfer", [.event(fixture.transfer())]), at: fixture.instant).book
    }

    private func read(_ book: LedgerBook, access: Revision) throws -> FinancialEngineRead {
        try .init(
            ledger: book,
            basis: .init(
                spaceID: book.spaceID, principal: fixture.principal, storeID: fixture.storeID,
                storeGeneration: book.generation, accessRevision: .init(spaceID: book.spaceID, generation: access)))
    }

    private func evidence(_ fact: FinancialEngineRead) throws -> NativeDataSourceEvidence {
        let history = try NativeDataDeliveryHistory(
            identity: .init(
                artifactID: UUID(),
                registry: .init(storeID: UUID(), principal: fixture.principal, revision: .initial),
                archiveID: UUID(), capturedAt: fixture.instant, revision: .initial),
            facts: [fact], output: .init(kind: .json, bytes: Data("file".utf8)),
            lifecycle: .init(state: .completed, attemptID: nil, unknownAttemptID: nil))
        return .init(protectedRestores: [], deliveryHistory: [history])
    }

    @Test("A rebuilt book with a lower store generation still accepts its earlier delivery record")
    func rebuiltBook() throws {
        let later = try Revision.initial.advanced()
        #expect(long.generation > short.generation)
        try evidence(read(long, access: .initial)).requireOriginalDelivery(source: read(short, access: later))
    }

    @Test("A record from a later access generation or a later store generation is refused")
    func laterRead() throws {
        let later = try Revision.initial.advanced()
        #expect(throws: DomainValidationError.scopeMismatch) {
            try evidence(read(short, access: later)).requireOriginalDelivery(source: read(long, access: .initial))
        }
        #expect(throws: DomainValidationError.scopeMismatch) {
            try evidence(read(long, access: .initial)).requireOriginalDelivery(source: read(short, access: .initial))
        }
        try evidence(read(short, access: .initial)).requireOriginalDelivery(source: read(long, access: .initial))
    }
}
