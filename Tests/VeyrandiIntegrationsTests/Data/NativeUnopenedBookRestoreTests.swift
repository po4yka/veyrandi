import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence
import VeyrandiUI

extension NativeRestorePreparationAbandonmentTests {
    @Test func aBackupRestoresWhenTheSelectedLedgerCannotOpen() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let ledger = fixture.disk.root.appending(path: "ledger.sqlite")
        let damaged = try damage(ledger)
        let registry = try fixture.registry()
        let opened = UnopenedRestoreCallbacks()
        let session = try makeSession(
            fixture, registry: registry, store: .init(retention: registry, abandonment: registry)
        ) { opened.values.append($0) }
        let file = try backupFile(fixture), code = fixture.backup.recoveryCode.displayText

        await session.prepare(atURL: file, recoveryText: code, name: "Recovered")
        #expect(session.failed && session.review == nil)

        session.selectedBookFailed = true
        await session.prepare(atURL: file, recoveryText: code, name: "Recovered")
        #expect(session.review?.authority == .unopenedBook(fixture.review.registry.basis))
        #expect(await session.accept())
        await session.openAccepted()

        let current = try #require(opened.values.first)
        let destination = try #require(session.accepted?.receipt.destinations.first).book
        #expect(opened.values.count == 1 && current.selectedSpaceID == destination.spaceID)
        #expect(current.books.contains { $0.spaceID == fixture.source.basis.spaceID })
        #expect(try Data(contentsOf: ledger) == damaged)
        let reopened = try fixture.registry()
        #expect(try await reopened.unopenedSpaces().keys.map(\.self) == [fixture.source.basis.spaceID])
        #expect(try await reopened.transferBooks(at: Date()).map(\.book) == [destination])
        let restored = try await SwiftDataLedgerRepository(
            storeURL: destination.ledgerURL(in: fixture.disk.root), spaceID: destination.spaceID,
            localOwner: fixture.owner, clock: Date.init
        ).read(spaceID: destination.spaceID)
        #expect(restored.ledger.accounts.count == fixture.source.ledger.accounts.count)
        #expect(restored.ledger.events.count == fixture.source.ledger.events.count)
    }

    @Test func aReadableLedgerKeepsItsOwnAuthority() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        let registry = try fixture.registry()
        let session = try makeSession(
            fixture, registry: registry, store: .init(retention: registry, abandonment: registry))
        session.selectedBookFailed = true
        await session.prepare(
            atURL: try backupFile(fixture), recoveryText: fixture.backup.recoveryCode.displayText, name: "Copy")
        #expect(session.review?.authority == .selectedBook(fixture.source.basis))
    }

    @Test func aPendingRestoreOfAnUnopenedBookNeedsTheFailureAgain() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        _ = try damage(fixture.disk.root.appending(path: "ledger.sqlite"))
        let registry = try fixture.registry(), code = fixture.backup.recoveryCode.displayText
        let store = ObservedRestorePreparationStore(retention: registry, abandonment: registry)
        let first = try makeSession(fixture, registry: registry, store: store)
        first.selectedBookFailed = true
        await first.prepare(atURL: try backupFile(fixture), recoveryText: code, name: "Copy")
        let operation = try #require(first.review).operationID
        let later = try makeSession(fixture, registry: registry, store: store)
        await later.resume(operationID: operation, recoveryText: code)
        #expect(later.review?.operationID == operation)
        #expect(await later.accept() == false)
        #expect(!later.unknown)
        #expect(try await registry.read() == fixture.review.registry)
        #expect(await later.discard())
    }

    @Test func aRegistryChangeStopsTheRestoreOfAnUnopenedBook() async throws {
        let fixture = try await RestoreRestartFixture.make()
        defer { fixture.disk.dispose() }
        _ = try damage(fixture.disk.root.appending(path: "ledger.sqlite"))
        let registry = try fixture.registry()
        let review = try NativeReviewedLocalRestore.prepare(
            archive: fixture.disk.archive, registry: fixture.review.registry,
            authority: .unopenedBook(fixture.review.registry.basis), names: ["First"])
        _ = try await registry.restore(review, at: Date())
        let stale = try NativeReviewedLocalRestore.prepare(
            archive: fixture.disk.archive, registry: fixture.review.registry,
            authority: .unopenedBook(fixture.review.registry.basis), names: ["Second"])
        await #expect(throws: DomainValidationError.conflict) { try await registry.restore(stale, at: Date()) }
        #expect(try await registry.read().books.map(\.name).contains("Second") == false)
    }

    private func damage(_ ledger: URL) throws -> Data {
        for suffix in ["-shm", "-wal"] where FileManager.default.fileExists(atPath: ledger.path + suffix) {
            try FileManager.default.removeItem(atPath: ledger.path + suffix)
        }
        let bytes = Data(repeating: 0x5A, count: 4096)
        try bytes.write(to: ledger)
        return bytes
    }
}

@MainActor private final class UnopenedRestoreCallbacks { var values: [NativeLocalRegistryRead] = [] }
