import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativeBudgetEnvelopeDraftTests {
    @Test func aPausedDraftKeepsEnvelopesAndTheirLimitTexts() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let ledger = try SwiftDataLedgerRepository(
            storeURL: folder.appending(path: "ledger.store"), spaceID: fixture.space, localOwner: fixture.owner,
            clock: Date.init)
        let source = try await ledger.read(spaceID: fixture.space)
        var budget = NativeBudgetInput(spaceID: fixture.space, anchor: fixture.day, horizonEnd: fixture.day)
        budget.name = "Household"
        budget.envelopes = [.init(categoryID: .init()), .init(categoryID: .init())]
        let texts = [budget.envelopes[0].ruleID: "250,", budget.envelopes[1].ruleID: "abc"]
        let raw = try NativePlanningDraft(
            content: .budget(budget, limitText: "", capText: "", envelopeTexts: texts), source: source,
            inputLocaleIdentifier: "ru_RU")
        let url = folder.appending(path: "planning.store")
        let saved = try await SwiftDataPlanningDraftStore(storeURL: url, spaceID: fixture.space)
            .save(raw, expectedRevision: .initial)
        let values = try await SwiftDataPlanningDraftStore(storeURL: url, spaceID: fixture.space)
            .read(spaceID: fixture.space)
        guard
            case .budget(let restored, _, _, let restoredTexts) = try #require(values.first { $0.id == saved.id })
                .content
        else { Issue.record("Budget draft changed its closed input kind"); return }
        #expect(restored.envelopes == budget.envelopes)
        #expect(restoredTexts == texts)
    }

    @Test func limitTextsNeedAnEnvelopeOfTheDraft() throws {
        let fixture = try NativeLedgerFixture()
        let book = try LedgerBook(spaceID: fixture.space)
        let source = try FinancialEngineRead(
            ledger: book,
            basis: .init(
                spaceID: fixture.space, principal: .init(), storeID: UUID(), storeGeneration: book.generation,
                accessRevision: .init(spaceID: fixture.space, generation: .initial)))
        let budget = NativeBudgetInput(spaceID: fixture.space, anchor: fixture.day, horizonEnd: fixture.day)
        #expect(throws: DomainValidationError.conflict) {
            try NativePlanningDraft(
                content: .budget(budget, limitText: "", capText: "", envelopeTexts: [.init(): "1"]), source: source,
                inputLocaleIdentifier: "en_US")
        }
    }
}
