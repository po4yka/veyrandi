import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeEntryCategoryDraftTests {
    @Test func pausedCategoryAndClassificationIdentitySurviveRealDraftStoreReopen() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("category-drafts.store")
        let store = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        let category = try VeyrandiCore.Category(metadata: fixture.source.metadata, name: "Groceries", color: .housing)
        let ledger = try SwiftDataLedgerRepository(
            storeURL: folder.appendingPathComponent("ledger.store"),
            spaceID: fixture.space, localOwner: fixture.owner, clock: Date.init)
        let initialBasis = try await ledger.read(spaceID: fixture.space).basis
        _ = try await ledger.commit(
            fixture.command(
                "category-owner",
                [
                    .account(fixture.source), .unit(fixture.sourceUnit),
                    .opening(fixture.sourceOpening), .category(category),
                ]), expectedBasis: initialBasis, at: fixture.instant)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.source = .init(spaceID: fixture.space, id: fixture.sourceUnit.id)
        draft.category = .init(spaceID: fixture.space, id: category.id)
        draft.amountText = "30"
        try await store.save(draft)
        let reopened = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        let retained = try await reopened.read(spaceID: fixture.space)
        #expect(retained == [draft])
        #expect(retained.first?.classificationID == draft.classificationID)
        #expect(retained.first?.category == draft.category)
    }

    @Test func theCaptureMethodOfADraftSurvivesTheDraftStore() async throws {
        let fixture = try NativeLedgerFixture()
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("capture-drafts.store")
        let store = try SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
        var draft = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        draft.captureSource = .receipt
        var manual = NativeEntryDraft(spaceID: fixture.space, date: fixture.day)
        manual.note = "Typed"
        try await store.save(draft)
        try await store.save(manual)
        let retained = try await SwiftDataEntryDraftStore(storeURL: url, spaceID: fixture.space)
            .read(spaceID: fixture.space)
        #expect(retained.first { $0.id == draft.id }?.captureSource == .receipt)
        #expect(retained.first { $0.id == manual.id }?.captureSource == nil)
    }
}
