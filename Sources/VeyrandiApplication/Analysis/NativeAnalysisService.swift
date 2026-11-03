import Foundation
import VeyrandiCore

public actor NativeAnalysisService {
    let repository: any LedgerRepository
    let model: any NativeAnalysisModel
    let history: any NativeAnalysisHistoryStore
    var pending: Set<EntityID<AnalysisRun>> = []
    var cancelled: Set<EntityID<AnalysisRun>> = []
    var tasks: [EntityID<AnalysisRun>: Task<NativeAnalysisSelection, any Error>] = [:]

    public init(
        repository: any LedgerRepository, model: any NativeAnalysisModel, history: any NativeAnalysisHistoryStore
    ) {
        self.repository = repository; self.model = model; self.history = history
    }

    public func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
        await model.readiness(language: language)
    }

    /// The dated prices of the reviewed cloud model, or nil on the device route or without known prices.
    public func pricing(for model: NativeAnalysisModelInfo) async -> NativeAIPricing? {
        guard let provider = model.provider else { return nil }
        return await self.model.pricing(model: model.modelID, provider: provider)
    }

    public func prepare(_ request: NativeAccountAnalysisRequest) async throws -> NativeAnalysisPrepared {
        let read = try await repository.read(spaceID: request.run.metadata.spaceID)
        try NativeAnalysisValidation.authorize(request, source: read.basis, at: Date())
        let info: NativeAnalysisModelInfo
        switch await model.readiness(language: request.language) {
        case .available(let value): info = value
        case .unavailable(let reason): throw reason
        }
        guard info.modelID == request.authorization.profile.modelID,
            info.serviceID == request.authorization.provider.serviceID
        else { throw NativeAnalysisFailure.routeChanged }
        guard info.contextSize > 0 else { throw NativeAnalysisFailure.invalidScope }
        let facts = try NativeAnalysisValidation.facts(request, read: read)
        let spending = request.question == .spending ? try NativeSpendingCalculation.facts(request, read: read) : nil
        let prepared = NativeAnalysisPrepared(
            request: request, source: read.basis, facts: facts, capturedAt: Date(), model: info, spending: spending)
        _ = try prepared.validatedContext()
        return prepared
    }
}
