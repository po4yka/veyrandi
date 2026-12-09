import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentOpeningRecoveryTests {
    @Test func failureKeepsOriginalAndLostAcknowledgementReplaysWithoutChangedPayload() async throws {
        let fixture = try NativeLedgerFixture(); let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("opening.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let before = try await OpeningCorrectionFixture.install(fixture, repository: repository)
        let review = try OpeningCorrectionFixture.review(fixture, read: before)
        let command = try OpeningCorrectionFixture.command(review, fixture: fixture)
        let failed = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .beforeSave { throw DomainValidationError.conflict } }, clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await failed.commit(command, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == before)
        let readonly = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, allowsWrites: false, clock: Date.init)
        await #expect(throws: LedgerPersistenceError.readOnly) {
            try await readonly.commit(command, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == before)
        let lost = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .afterSaveBeforeAcknowledgement { throw DomainValidationError.conflict } },
            clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await lost.commit(command, expectedBasis: before.basis, at: fixture.instant)
        }
        let accepted = try await repository.read(spaceID: fixture.space)
        let replay = try await repository.commit(
            command, expectedBasis: before.basis, at: fixture.instant.addingTimeInterval(86400))
        #expect(replay.application.replayed); #expect(replay.read == accepted)
        let changed = try OpeningCorrectionFixture.review(fixture, read: before, quantity: "13")
        let changedCommand = try OpeningCorrectionFixture.command(changed, fixture: fixture, identity: command.identity)
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(changedCommand, expectedBasis: before.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == accepted)
        let revised = accepted.ledger.revisions.last?.detailedChange
        #expect(revised?.before == .investmentHolding(review.source))
        #expect(revised?.after == .investmentHolding(accepted.ledger.capital.holdings[0]))
    }
    @Test func zeroAndPositiveCorrectionsRetainTheSameOpeningLot() async throws {
        let fixture = try NativeLedgerFixture(); let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let repository = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("zero.sqlite"), spaceID: fixture.space, localOwner: fixture.owner,
            clock: Date.init)
        let before = try await OpeningCorrectionFixture.install(fixture, repository: repository)
        let zero = try OpeningCorrectionFixture.review(fixture, read: before, quantity: "0", cost: nil)
        let empty = try await repository.commit(
            OpeningCorrectionFixture.command(zero, fixture: fixture), expectedBasis: before.basis, at: fixture.instant)
        let lot = empty.read.ledger.capital.holdings[0].records.lots[0]
        #expect(lot.id == zero.source.records.lots[0].id); #expect(!lot.metadata.state.hasFinancialEffect)
        let restored = try OpeningCorrectionFixture.review(fixture, read: empty.read, quantity: "7", cost: nil)
        let accepted = try await repository.commit(
            OpeningCorrectionFixture.command(restored, fixture: fixture), expectedBasis: empty.read.basis,
            at: fixture.instant)
        #expect(accepted.read.ledger.capital.holdings[0].records.lots[0].id == lot.id)
        #expect(accepted.read.ledger.capital.holdings[0].records.lots[0].metadata.state.isActive)
        #expect(accepted.read.ledger.capital.holdings[0].position.basis.cost == nil)
        #expect(accepted.read.ledger.events.isEmpty)
        #expect(try accepted.read.ledger.balances(asOf: fixture.day) == before.ledger.balances(asOf: fixture.day))
    }
    @Test func nestedReviewCannotSubstituteStorePrincipalAccessOrOriginalGeneration() async throws {
        let fixture = try NativeLedgerFixture(); let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let repository = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("authority.sqlite"), spaceID: fixture.space,
            localOwner: fixture.owner, clock: Date.init)
        let before = try await OpeningCorrectionFixture.install(fixture, repository: repository)
        let original = try OpeningCorrectionFixture.review(fixture, read: before)
        let basis = before.basis
        let wrong: [CalculationReadBasis] = [
            try .init(
                spaceID: basis.spaceID, principal: basis.principal, storeID: UUID(),
                storeGeneration: basis.storeGeneration, accessRevision: basis.accessRevision),
            try .init(
                spaceID: basis.spaceID, principal: .init(), storeID: basis.storeID,
                storeGeneration: basis.storeGeneration, accessRevision: basis.accessRevision),
            try .init(
                spaceID: basis.spaceID, principal: basis.principal, storeID: basis.storeID,
                storeGeneration: basis.storeGeneration,
                accessRevision: .init(spaceID: basis.spaceID, generation: basis.accessRevision.generation.advanced())),
        ]
        for forged in wrong {
            let review = try ReviewedInvestmentOpening(
                basis: forged, source: original.source, opening: original.opening, costCurrency: original.costCurrency,
                account: original.account, openingLotID: original.openingLotID, cutoff: original.cutoff,
                timeZoneIdentifier: original.timeZoneIdentifier)
            await #expect(throws: DomainValidationError.conflict) {
                try await repository.commit(
                    OpeningCorrectionFixture.command(review, fixture: fixture), expectedBasis: basis,
                    at: fixture.instant)
            }
            #expect(try await repository.read(spaceID: fixture.space) == before)
        }
        let accepted = try await repository.commit(
            OpeningCorrectionFixture.command(original, fixture: fixture), expectedBasis: basis, at: fixture.instant)
        await #expect(throws: DomainValidationError.conflict) {
            try await repository.commit(
                OpeningCorrectionFixture.command(original, fixture: fixture), expectedBasis: accepted.read.basis,
                at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == accepted.read)
    }
    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
}
