import Foundation
import Testing
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable local ledger acceptance")
struct NativeLedgerRepositoryTests {
    @Test("Explicit setup and transfer fee survive reopening without demo records")
    func transferFeeAndRestart() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("ledger.store")
        let repository = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space)
        #expect(try await repository.read(spaceID: fixture.space).accounts.isEmpty)
        _ = try await repository.commit(
            fixture.setup(), expectedGeneration: try await repository.read(spaceID: fixture.space).generation,
            at: fixture.instant)
        let transfer = try fixture.command("transfer", [.event(fixture.transfer())])
        _ = try await repository.commit(
            transfer, expectedGeneration: try await repository.read(spaceID: fixture.space).generation,
            at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space)
        let book = try await reopened.read(spaceID: fixture.space)
        #expect(
            try book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("398", currency: .eur)))
        #expect(
            try book.balance(for: fixture.destinationOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("200", currency: .eur)))
        #expect(
            try book.activity(in: .init(start: fixture.day, end: fixture.day)).totals.first?.netSpending
                == Money("2", currency: .eur))
        let repeated = try await reopened.commit(
            transfer, expectedGeneration: try await reopened.read(spaceID: fixture.space).generation,
            at: fixture.instant.addingTimeInterval(10))
        #expect(repeated.replayed)
        #expect(repeated.book == book)
        #expect(book.journal.count == 2)
    }
}
