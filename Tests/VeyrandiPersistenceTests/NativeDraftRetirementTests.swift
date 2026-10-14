import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeDraftRetirementTests {
    @Test func acceptedRetirementBlocksMountedEntryDraftReadWriteAndRemovalBeforeCleanup() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let space = fixture.source.basis.spaceID
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        let store = try SwiftDataEntryDraftStore(
            storeURL: fixture.disk.directory.appending(path: "basis-entry-drafts.sqlite"), spaceID: space)
        var draft = NativeEntryDraft(spaceID: space, date: day, inputLocaleIdentifier: "en_US")
        draft.amountText = "12."
        try await store.save(draft)
        #expect(try await store.read(spaceID: space) == [draft])
        try await retireWithoutCleanup(fixture)
        #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try SwiftDataEntryDraftStore(
                storeURL: fixture.disk.directory.appending(path: "basis-entry-drafts.sqlite"), spaceID: space)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await store.read(spaceID: space)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await store.save(draft)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await store.remove(id: draft.id, spaceID: space)
        }
    }

    @Test func acceptedRetirementBlocksMountedPlanningDraftReadCASAndDiscardBeforeCleanup() async throws {
        let fixture = try await RegistryRecoveryFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.disk.directory) }
        let space = fixture.source.basis.spaceID
        let day = try FinancialDate(year: 2026, month: 9, day: 24)
        let store = try SwiftDataPlanningDraftStore(
            storeURL: fixture.disk.directory.appending(path: "planning-drafts.sqlite"), spaceID: space)
        let input = NativeBudgetInput(spaceID: space, anchor: day, horizonEnd: day)
        let raw = try NativePlanningDraft(
            content: .budget(input, limitText: "12.", capText: ""), source: fixture.source,
            inputLocaleIdentifier: "en_US")
        let accepted = try await store.save(raw, expectedRevision: .initial)
        #expect(try await store.read(spaceID: space) == [accepted])
        try await retireWithoutCleanup(fixture)
        #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try SwiftDataPlanningDraftStore(
                storeURL: fixture.disk.directory.appending(path: "planning-drafts.sqlite"), spaceID: space)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await store.read(spaceID: space)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await store.save(accepted, expectedRevision: accepted.revision)
        }
        await #expect(throws: DomainValidationError.invalidState("retired local book")) {
            try await store.discard(accepted, expectedRevision: accepted.revision)
        }
    }

    private func retireWithoutCleanup(_ fixture: RegistryRecoveryFixture) async throws {
        let review = try await fixture.registry().prepareDeletion(
            source: fixture.source.basis, replacementSpaceID: nil)
        let unknown = try fixture.registry { stage in
            if stage == .afterSaveBeforeAcknowledgement { throw DraftRetirementAcknowledgement.lost }
        }
        await #expect(throws: DraftRetirementAcknowledgement.lost) {
            try await unknown.delete(review, at: Date())
        }
        #expect(try await fixture.registry().read().books.isEmpty)
        #expect(try await fixture.registry().deletionReceipt(operationID: review.operationID) != nil)
        #expect(FileManager.default.fileExists(atPath: fixture.disk.directory.appending(path: "ledger.sqlite").path))
    }
}

private enum DraftRetirementAcknowledgement: Error { case lost }
