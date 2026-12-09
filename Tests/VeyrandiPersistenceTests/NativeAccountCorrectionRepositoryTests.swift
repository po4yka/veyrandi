import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeAccountCorrectionRepositoryTests {
    @Test func realStoreReopensOneCorrectionAndRejectsStaleOrFailedAcceptance() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("capital.store")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initialBasis = try await repository.read(spaceID: fixture.space).basis
        let setup = try await repository.commit(fixture.setup(), expectedBasis: initialBasis, at: fixture.instant)
        let source = try NativeAccountCorrectionSource(
            account: #require(setup.read.ledger.accounts.first { $0.id == fixture.source.id }),
            opening: #require(setup.read.ledger.openings.first { $0.accountUnit.id == fixture.sourceUnit.id }),
            read: setup.read)
        let terms = try NativeAccountTerms(
            name: "Corrected source", type: source.account.type, opening: Money("450.25", currency: .eur),
            date: fixture.day)
        let command = try NativeAccountCorrection().prepare(
            source: source, terms: terms, deviceID: fixture.device, at: fixture.instant)
        let denied = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, storageAllowsSave: false, clock: Date.init
        )
        await #expect(throws: (any Error).self) {
            try await denied.commit(command, expectedBasis: setup.read.basis, at: fixture.instant)
        }
        let unchanged = try await repository.read(spaceID: fixture.space)
        #expect(unchanged == setup.read)
        let accepted = try await repository.commit(
            command, expectedBasis: setup.read.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let actual = try await reopened.read(spaceID: fixture.space)
        #expect(actual == accepted.read)
        #expect(actual.ledger.units == setup.read.ledger.units)
        #expect(actual.ledger.openings.first { $0.id == source.opening.id }?.amount == terms.opening)
        let replay = try await reopened.commit(
            command, expectedBasis: setup.read.basis, at: fixture.instant.addingTimeInterval(1))
        #expect(replay.read == actual)
        let stale = try NativeAccountCorrection().prepare(
            source: source, terms: terms, deviceID: fixture.device, at: fixture.instant)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.commit(stale, expectedBasis: setup.read.basis, at: fixture.instant)
        }
    }
}
