import Foundation
import Testing
import VeyrandiApplication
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
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        #expect(try await repository.read(spaceID: fixture.space).ledger.accounts.isEmpty)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis,
            at: fixture.instant)
        let transfer = try fixture.command("transfer", [.event(fixture.transfer())])
        let transferBasis = try await repository.read(spaceID: fixture.space).basis
        _ = try await repository.commit(
            transfer, expectedBasis: transferBasis,
            at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let book = try await reopened.read(spaceID: fixture.space).ledger
        #expect(
            try book.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("398", currency: .eur)))
        #expect(
            try book.balance(for: fixture.destinationOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("200", currency: .eur)))
        #expect(
            try book.grossActivity(in: .init(start: fixture.day, end: fixture.day)).totals.first?.netSpending
                == Money("2", currency: .eur))
        let repeated = try await reopened.commit(
            transfer, expectedBasis: transferBasis,
            at: fixture.instant.addingTimeInterval(10))
        #expect(repeated.application.replayed)
        #expect(repeated.application.book == book)
        #expect(book.journal.count == 2)
    }
}
