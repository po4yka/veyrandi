import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativePlanningDraftSafetyTests {
    @Test func staleAndReadOnlyWritesCannotEraseOrChangeRetainedInput() async throws {
        let fixture = try await PlanningDraftFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let first = try await fixture.store.save(fixture.raw, expectedRevision: .initial)
        let competing = try SwiftDataPlanningDraftStore(storeURL: fixture.url, spaceID: fixture.base.space)
        var edited = first
        guard case .budget(var input, _, let cap, _) = first.content else { return }
        input.name = "Corrected name"
        edited.content = .budget(input, limitText: "12,5", capText: cap)
        let second = try await competing.save(edited, expectedRevision: first.revision)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.store.save(first, expectedRevision: first.revision)
        }
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.store.discard(first, expectedRevision: first.revision)
        }
        let readonly = try SwiftDataPlanningDraftStore(
            storeURL: fixture.url, spaceID: fixture.base.space, storageAllowsSave: false)
        await #expect(throws: (any Error).self) {
            try await readonly.save(second, expectedRevision: second.revision)
        }
        await #expect(throws: (any Error).self) {
            try await readonly.discard(second, expectedRevision: second.revision)
        }
        #expect(try await fixture.store.read(spaceID: fixture.base.space) == [second])
        await #expect(throws: DomainValidationError.scopeMismatch) {
            try await fixture.store.read(spaceID: SpaceID())
        }
        try await fixture.store.discard(second, expectedRevision: second.revision)
        #expect(try await competing.read(spaceID: fixture.base.space).isEmpty)
        #expect(try await fixture.ledger.read(spaceID: fixture.base.space) == fixture.source)
    }

    @Test func sameOperationCannotReplaceOwnerOrMutatePreparedRawIntent() async throws {
        let fixture = try await PlanningDraftFixture()
        defer { try? FileManager.default.removeItem(at: fixture.folder) }
        let first = try await fixture.store.save(fixture.raw, expectedRevision: .initial)
        guard case .budget(let input, let limit, let cap, _) = first.content else { return }
        let differentOwner = try NativeBudgetInput(
            restoringBudgetID: .init(), operationID: input.operationID, spaceID: input.spaceID, original: nil,
            name: input.name, currency: input.currency, anchor: input.anchor, horizonEnd: input.horizonEnd,
            cycle: input.cycle, rollover: input.rollover)
        var replacement = first
        replacement.content = .budget(differentOwner, limitText: limit, capText: cap)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.store.save(replacement, expectedRevision: first.revision)
        }
        #expect(try await fixture.store.read(spaceID: fixture.base.space) == [first])
        var reviewed = first
        reviewed.preparedReference = try .init(operationID: input.operationID, payloadDigest: "retained-exact-review")
        let retained = try await fixture.store.save(reviewed, expectedRevision: first.revision)
        var changed = retained
        changed.content = .budget(input, limitText: "99,5", capText: cap)
        await #expect(throws: DomainValidationError.conflict) {
            try await fixture.store.save(changed, expectedRevision: retained.revision)
        }
        let reopened = try SwiftDataPlanningDraftStore(storeURL: fixture.url, spaceID: fixture.base.space)
        #expect(try await reopened.read(spaceID: fixture.base.space) == [retained])
    }
}

private struct PlanningDraftFixture {
    let base: NativeLedgerFixture
    let folder: URL
    let url: URL
    let ledger: SwiftDataLedgerRepository
    let source: FinancialEngineRead
    let store: SwiftDataPlanningDraftStore
    let raw: NativePlanningDraft
    init() async throws {
        base = try NativeLedgerFixture()
        folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        url = folder.appending(path: "planning.store")
        ledger = try SwiftDataLedgerRepository(
            storeURL: folder.appending(path: "ledger.store"), spaceID: base.space, localOwner: base.owner,
            clock: Date.init)
        source = try await ledger.read(spaceID: base.space)
        let input = NativeBudgetInput(spaceID: base.space, anchor: base.day, horizonEnd: base.day)
        raw = try NativePlanningDraft(
            content: .budget(input, limitText: "12,", capText: ""), source: source, inputLocaleIdentifier: "ru_RU")
        store = try SwiftDataPlanningDraftStore(storeURL: url, spaceID: base.space)
    }
}
