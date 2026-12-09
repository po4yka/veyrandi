import Dispatch
import Foundation
import Synchronization
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

private final class LedgerSaveBarrier: Sendable {
    private let arrivals = Mutex(0)
    private let ready = DispatchSemaphore(value: 0)
    func waitForSecondWriter() {
        let count = arrivals.withLock {
            $0 += 1; return $0
        }
        if count == 1 { _ = ready.wait(timeout: .now() + 2) } else { ready.signal() }
    }
}

struct NativeLedgerConcurrencyTests {
    @Test func twoInstancesShareOneReviewedGenerationAcceptance() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let fixture = try NativeLedgerFixture(), url = directory.appending(path: "ledger.store")
        let setup = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initialBasis = try await setup.read(spaceID: fixture.space).basis
        let book = try await setup.commit(fixture.setup(), expectedBasis: initialBasis, at: fixture.instant)
            .read
        let barrier = LedgerSaveBarrier()
        let observe: @Sendable (LedgerCommitStage) throws -> Void = {
            if $0 == .beforeSave { barrier.waitForSecondWriter() }
        }
        let first = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, commitObserver: observe, clock: Date.init)
        let second = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, commitObserver: observe, clock: Date.init)
        let commandA = try fixture.command("A", [.event(fixture.transfer())])
        let commandB = try fixture.command("B", [.event(fixture.transfer())])
        async let outcomeA = outcome(first, command: commandA, basis: book.basis, instant: fixture.instant)
        async let outcomeB = outcome(second, command: commandB, basis: book.basis, instant: fixture.instant)
        let outcomes = await [outcomeA, outcomeB]
        #expect(outcomes.filter { $0 == "accepted" }.count == 1)
        #expect(outcomes.filter { $0 == "conflict" }.count == 1)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let final = try await reopened.read(spaceID: fixture.space).ledger
        #expect(final.events.count == 1)
        #expect(final.journal.count == 2)
        let acceptedCommand = try #require(final.journal.last?.command)
        let replay = try await reopened.commit(
            acceptedCommand, expectedBasis: book.basis, at: fixture.instant)
        #expect(replay.application.replayed)
    }

    private func outcome(
        _ repository: SwiftDataLedgerRepository, command: LedgerCommand, basis: CalculationReadBasis, instant: Date
    ) async -> String {
        do {
            _ = try await repository.commit(command, expectedBasis: basis, at: instant); return "accepted"
        } catch DomainValidationError.conflict { return "conflict" } catch { return String(describing: error) }
    }
}
