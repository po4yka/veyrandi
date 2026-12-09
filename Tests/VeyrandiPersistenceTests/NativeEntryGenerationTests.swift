import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeEntryGenerationTests {
    @Test func reviewGenerationRejectsNewCommandButPriorReceiptReplays() async throws {
        let fixture = try NativeLedgerFixture()
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let repository = try SwiftDataLedgerRepository(
            storeURL: directory.appending(path: "ledger.store"), spaceID: fixture.space, localOwner: fixture.owner,
            clock: Date.init)
        let setup = try fixture.setup()
        let initial = try await repository.read(spaceID: fixture.space)
        let accepted = try await repository.commit(setup, expectedBasis: initial.basis, at: fixture.instant)
        let transfer = try fixture.command("transfer", [.event(fixture.transfer())])
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(transfer, expectedBasis: initial.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == accepted.read)
        let retry = try await repository.commit(setup, expectedBasis: initial.basis, at: fixture.instant)
        #expect(retry.application.replayed)
        #expect(retry.application.result == accepted.application.result)
    }
}
