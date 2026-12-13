import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeInvestmentRecoveryTests {
    @Test func ownerFailureBeforeSaveAndReadOnlyLeaveTheOriginalCommandRetryable() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("investment-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let source = try await repository.read(spaceID: fixture.space)
        let command = try owner(fixture, knownCost: true)
        let failed = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .beforeSave { throw DomainValidationError.conflict } }, clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await failed.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        #expect(try await repository.read(spaceID: fixture.space) == source)
        let readOnly = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, allowsWrites: false, clock: Date.init)
        await #expect(throws: LedgerPersistenceError.readOnly) {
            try await readOnly.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        let result = try await repository.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(result.read.ledger.capital.holdings.count == 1)
        #expect(result.read.ledger.events == source.ledger.events)
    }

    @Test func lostAcknowledgementResolvesOneOwnerAndRejectsChangedOriginalPayload() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("investment-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        _ = try await repository.commit(
            fixture.setup(), expectedBasis: try await repository.read(spaceID: fixture.space).basis, at: fixture.instant
        )
        let source = try await repository.read(spaceID: fixture.space)
        let command = try owner(fixture, knownCost: true)
        let interrupted = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner,
            commitObserver: { if $0 == .afterSaveBeforeAcknowledgement { throw DomainValidationError.conflict } },
            clock: Date.init)
        await #expect(throws: DomainValidationError.conflict) {
            try await interrupted.commit(command, expectedBasis: source.basis, at: fixture.instant)
        }
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let result = try await reopened.commit(command, expectedBasis: source.basis, at: fixture.instant)
        #expect(result.application.replayed)
        #expect(result.read.ledger.capital.holdings.count == 1)
        #expect(result.read.ledger.journal.count == 2)
        let changed = try LedgerCommand(
            identity: command.identity, operations: owner(fixture, knownCost: false).operations,
            authorDeviceID: command.authorDeviceID)
        await #expect(throws: DomainValidationError.conflict) {
            try await reopened.commit(changed, expectedBasis: source.basis, at: fixture.instant)
        }
        #expect(try await reopened.read(spaceID: fixture.space) == result.read)
    }

    @Test func unknownOpeningBasisRemainsUnknownInsteadOfZeroAfterRestart() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = try directory()
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("investment-ledger.sqlite")
        let repository = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let source = try await repository.read(spaceID: fixture.space)
        _ = try await repository.commit(
            owner(fixture, knownCost: false), expectedBasis: source.basis, at: fixture.instant)
        let reopened = try SwiftDataLedgerRepository(
            storeURL: url, spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let read = try await reopened.read(spaceID: fixture.space)
        let plan = try #require(read.ledger.capital.holdings.first)
        let evaluation = try InvestmentEngine.evaluate(
            plan, read: read.investments, cutoff: fixture.day, at: fixture.instant)
        let cost = try #require(evaluation.cost.value)
        #expect(plan.position.basis.cost == nil)
        #expect(cost.inventory.lots.allSatisfy { $0.cost == nil })
        #expect(evaluation.holding.value?.quantity == plan.position.basis.quantity)
        #expect(read.ledger.events.isEmpty)
    }

    private func directory() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }
    private func owner(_ fixture: NativeLedgerFixture, knownCost: Bool) throws -> LedgerCommand {
        let metadata = try RecordMetadata(spaceID: fixture.space, createdAt: fixture.instant)
        let asset = try Asset(
            metadata: metadata,
            definition: .init(name: "Synthetic holding", kind: .share, unitName: "shares", quantityPrecision: 2))
        let cost = knownCost ? try Money("100", currency: .eur) : nil
        let position = try AssetPosition(
            metadata: metadata, asset: .init(spaceID: fixture.space, id: asset.id),
            basis: .init(
                quantity: .init("10"), ownership: .init("0.5"), cost: cost, asOf: fixture.day, costPolicy: .fifo))
        let lot = try CostLot(
            metadata: metadata, position: .init(spaceID: fixture.space, id: position.id),
            basis: .init(acquired: fixture.day, quantity: .init("10"), cost: cost))
        return try fixture.command(
            "original holding",
            [
                .investmentAsset(.init(asset: asset)),
                .investmentHolding(.init(position: position, costCurrency: .eur, records: .init(lots: [lot]))),
            ])
    }
}
