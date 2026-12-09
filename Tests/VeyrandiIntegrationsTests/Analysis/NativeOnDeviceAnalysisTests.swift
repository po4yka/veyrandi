import Foundation
import Testing
import VeyrandiApplication
import VeyrandiCore
import VeyrandiIntegrations
import VeyrandiPersistence

struct NativeOnDeviceAnalysisTests {
    #if VEYRANDI_RUN_ON_DEVICE_ANALYSIS
        @Test
    #endif
    func realSyntheticAccountsProduceGroundedDurableHistory() async throws {
        let fixture = try await OnDeviceDiskFixture.make()
        defer { try? FileManager.default.removeItem(at: fixture.directory) }
        let model = FoundationModelsAnalysisModel()
        let readiness = await model.readiness(language: .english)
        guard case .available = readiness else {
            Issue.record("Real on-device English model unavailable: \(readiness)"); return
        }
        let url = fixture.directory.appending(path: "analysis.sqlite")
        let history = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.request.run.metadata.spaceID)
        let service = NativeAnalysisService(
            repository: fixture.repository, model: model, history: history, now: Date.init)
        let before = try await fixture.repository.read(spaceID: fixture.request.run.metadata.spaceID)
        let prepared = try await service.prepare(fixture.request)
        let delivery = try await service.perform(prepared)
        guard case .saved(let completed, .current) = delivery else {
            Issue.record("Real model completion not saved"); return
        }
        #expect(completed.state == .validated)
        #expect(completed.failure == nil)
        #expect(completed.answer != nil)
        let reopened = try SwiftDataAnalysisHistoryStore(storeURL: url, spaceID: fixture.request.run.metadata.spaceID)
        #expect(
            try await reopened.records(
                spaceID: prepared.source.spaceID, principal: prepared.source.principal, storeID: prepared.source.storeID
            ) == [completed])
        #expect(try await fixture.repository.read(spaceID: fixture.request.run.metadata.spaceID) == before)
        #expect(try await service.perform(prepared) == delivery)
    }
}

struct OnDeviceDiskFixture {
    let directory: URL
    let repository: SwiftDataLedgerRepository
    let request: NativeAccountAnalysisRequest

    static func make() async throws -> Self {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let space = SpaceID(), owner = try LocalIdentity(displayName: "Synthetic analysis owner")
        let repository = try SwiftDataLedgerRepository(
            storeURL: directory.appending(path: "ledger.sqlite"), spaceID: space, localOwner: owner, clock: Date.init)
        let now = Date(), day = try FinancialDate(year: 2026, month: 9, day: 24)
        let metadata = try RecordMetadata(spaceID: space, createdAt: now)
        let account = try Account(metadata: metadata, name: "Synthetic analysis account", type: .bank)
        let unit = try AccountUnit(metadata: metadata, account: .init(spaceID: space, id: account.id), currency: .eur)
        let opening = try AccountOpening(
            metadata: metadata, unit: unit, amount: Money("100.25", currency: .eur), date: day)
        let command = try LedgerCommand(
            identity: .init(payloadDigest: "analysis-synthetic-setup"),
            operations: [.account(account), .unit(unit), .opening(opening)], authorDeviceID: UUID())
        let initial = try await repository.read(spaceID: space)
        _ = try await repository.commit(command, expectedBasis: initial.basis, at: now)
        let scope = try NativeAccountAnalysisRequest.scope(spaceID: space)
        let consent = ConsentScope(
            owner: owner.id,
            terms: try .init(
                scope: scope, recipients: [], funding: .application,
                validity: GrantValidity(issuedAt: now.addingTimeInterval(-60), expiresAt: now.addingTimeInterval(3600)))
        )
        let provider = try ProviderProfile(serviceID: "apple.on-device", label: "On device", route: .local)
        let profile = try AIProfile(
            provider: provider.id, modelID: NativeAnalysisModelInfo.onDeviceModelID, funding: .application)
        let conversation = AIConversation(metadata: metadata, profile: profile.id, consent: consent.id)
        let run = try AnalysisRun(
            metadata: metadata, conversation: .init(spaceID: space, id: conversation.id),
            request: .init(scope: scope, recipients: [], funding: .application))
        let request = NativeAccountAnalysisRequest(
            run: run,
            authorization: .init(consent: consent, conversation: conversation, profile: profile, provider: provider),
            selectedUnits: [unit.id], cutoff: day,
            conversation: .init(question: "How much is in the account?"))
        return .init(directory: directory, repository: repository, request: request)
    }
}
