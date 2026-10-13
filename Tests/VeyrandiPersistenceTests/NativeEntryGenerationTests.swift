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
            storeURL: directory.appending(path: "ledger.store"), spaceID: fixture.space, localOwner: fixture.owner)
        let setup = try fixture.setup()
        let initial = try await repository.read(spaceID: fixture.space).ledger
        let accepted = try await repository.commit(setup, expectedGeneration: initial.generation, at: fixture.instant)
        let transfer = try fixture.command("transfer", [.event(fixture.transfer())])
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(transfer, expectedGeneration: initial.generation, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space).ledger == accepted.application.book)
        let retry = try await repository.commit(setup, expectedGeneration: initial.generation, at: fixture.instant)
        #expect(retry.application.replayed)
        #expect(retry.application.result == accepted.application.result)
    }
}
