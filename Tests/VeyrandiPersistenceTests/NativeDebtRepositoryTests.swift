import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

@Suite("Durable native debt ledger")
struct NativeDebtRepositoryTests {
    @Test("A noncash debt retains its exact owner and receipt across restart and private restore")
    func ownerRestartAndRestore() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let url = folder.appendingPathComponent("debt-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let source = try await repository.read(spaceID: fixture.space)
        let debt = try Debt(
            metadata: .init(spaceID: fixture.space, createdAt: fixture.instant),
            definition: .init(name: "Personal loan", direction: .owed, principal: Money("100", currency: .eur)))
        let plan = try DebtPlan(debt: debt, opened: fixture.day, policy: .init(accrual: .interestFree))
        let command = try fixture.command("synthetic debt100", [.debt(plan)])
        let accepted = try await repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(storeURL: url, spaceID: fixture.space, localOwner: fixture.owner)
        let retained = try await reopened.read(spaceID: fixture.space)
        #expect(retained == accepted.read)
        #expect(retained.ledger.capital.debts.count == 1)
        #expect(
            try retained.ledger.balance(for: fixture.sourceOpening.accountUnit, asOf: fixture.day).basis
                == .anchored(Money("500", currency: .eur)))
        let replay = try await reopened.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(replay.application.replayed)
        #expect(replay.application.result == accepted.application.result)
        #expect(replay.read == retained)
        let archive = try LedgerArchive.encode(retained.ledger)
        #expect(try LedgerArchive.decode(archive, spaceID: fixture.space) == retained.ledger)
        let destination = SpaceID()
        let restored = try LedgerRestore.rebuild(retained.ledger, destination: destination)
        let restoredDebt = try #require(restored.book.capital.debts.first)
        #expect(restoredDebt.debt.id != debt.id)
        #expect(restoredDebt.debt.metadata.spaceID == destination)
        #expect(restoredDebt.debt.definition == debt.definition)
        #expect(restored.book.journal.isEmpty)
        #expect(restored.book.execution.importedReceipts.count == retained.ledger.journal.count)
        #expect(try LedgerArchive.decode(LedgerArchive.encode(restored.book), spaceID: destination) == restored.book)
    }
}
