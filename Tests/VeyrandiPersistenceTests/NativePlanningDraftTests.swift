import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiPersistence

struct NativePlanningDraftTests {
    @Test func incompleteBudgetAndGoalInputsSurviveRealStoreReopeningWithoutFinancialEffects() async throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let fixture = try NativeLedgerFixture()
        let ledger = try SwiftDataLedgerRepository(
            storeURL: folder.appending(path: "ledger.store"), spaceID: fixture.space, localOwner: fixture.owner)
        let source = try await ledger.read(spaceID: fixture.space)
        let horizon = try fixture.day.adding(days: 27)
        var budget = NativeBudgetInput(
            spaceID: fixture.space, anchor: fixture.day, horizonEnd: horizon)
        budget.name = "Partly entered"; budget.cycle = .weeks(2); budget.rollover = .signed
        let raw = try NativePlanningDraft(
            content: .budget(budget, limitText: "12,", capText: "9,"), source: source,
            inputLocaleIdentifier: "ru_RU")
        let url = folder.appending(path: "planning.store")
        let store = try SwiftDataPlanningDraftStore(storeURL: url, spaceID: fixture.space)
        let saved = try await store.save(raw, expectedRevision: .initial)
        #expect(saved.id == raw.id)
        #expect(saved.content.operationID == budget.operationID)
        #expect(saved.sourceBasis == source.basis)
        #expect(saved.revision == Revision(1))
        let goal = NativeGoalInput(spaceID: fixture.space)
        let goalRaw = try NativePlanningDraft(
            content: .goal(
                goal, amountText: "40,", deadlineEnabled: false, deadlineDate: fixture.day,
                // The typed reserve and the monthly switch have no place in the goal input while a text is not valid.
                extras: .init(reserveText: "5,", monthlyText: "", monthlyEnabled: true)),
            source: source, inputLocaleIdentifier: "ru_RU")
        let savedGoal = try await store.save(goalRaw, expectedRevision: .initial)
        let reopened = try SwiftDataPlanningDraftStore(storeURL: url, spaceID: fixture.space)
        let values = try await reopened.read(spaceID: fixture.space)
        #expect(Set(values) == Set([saved, savedGoal]))
        #expect(values.first(where: { $0.id == saved.id })?.inputLocaleIdentifier == "ru_RU")
        guard
            case .budget(let restored, let limit, let cap, _) = try #require(values.first { $0.id == saved.id }).content
        else { Issue.record("Budget draft changed its closed input kind"); return }
        #expect(restored == budget)
        #expect(restored.currency == nil)
        #expect(limit == "12," && cap == "9,")
        #expect(try await ledger.read(spaceID: fixture.space) == source)
    }
}
