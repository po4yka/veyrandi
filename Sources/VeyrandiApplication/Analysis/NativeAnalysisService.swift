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
        var prepared = NativeAnalysisPrepared(
            request: request, source: read.basis, facts: facts, capturedAt: Date(), model: info, spending: spending)
        if let asked = request.conversation {
            let trimmed = asked.question.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.count <= NativeConversationRequest.longestQuestion, spending != nil else {
                throw NativeAnalysisFailure.invalidScope
            }
            prepared = NativeAnalysisPrepared(
                request: request, source: read.basis, facts: facts, capturedAt: prepared.capturedAt, model: info,
                spending: spending,
                conversation: try await conversationContext(for: prepared, read: read))
        }
        _ = try prepared.validatedContext()
        return prepared
    }

    /// The earlier turns join only under the same source, scope and route, so a thread never mixes contexts.
    private func conversationContext(
        for draft: NativeAnalysisPrepared, read: FinancialEngineRead
    ) async throws -> NativeConversationContext {
        let request = draft.request
        let earlier = try await history.records(
            spaceID: read.basis.spaceID, principal: read.basis.principal, storeID: read.basis.storeID
        )
        .filter { $0.prepared.request.run.conversation.id == request.run.conversation.id }
        .sorted { $0.prepared.capturedAt < $1.prepared.capturedAt }
        // A small on-device context cannot hold the full list; the person sees the count in the review.
        let small = draft.model.contextSize < NativeConversationContext.smallModel
        let records = NativeConversationSource.records(
            draft.spending, read: read, limit: small ? 10 : NativeConversationContext.recordLimit)
        let categories = NativeConversationSource.categories(
            read: read, limit: small ? 20 : NativeConversationContext.categoryLimit)
        let values = draft.conversationValues
        for prior in earlier {
            let other = prior.prepared
            guard other.source == read.basis, other.model.sameRoute(as: draft.model),
                other.request.selectedUnits == request.selectedUnits, other.request.cutoff == request.cutoff,
                other.request.spending == request.spending, other.request.language == request.language,
                other.conversationValues == values, other.conversation?.records == records,
                other.conversation?.categories == categories
            else { throw NativeAnalysisFailure.threadChanged }
        }
        // Every turn on the page shares one context, also a failed turn; only a checked answer goes to the model.
        let answered = earlier.filter { $0.state == .validated }
        let recent = answered.suffix(NativeConversationContext.threadLimit)
        let thread = recent.compactMap { prior -> NativeConversationTurn? in
            guard let asked = prior.prepared.request.conversation, let reply = prior.selection?.reply else {
                return nil
            }
            return .init(question: asked.question, answer: reply.sentences.map(\.text).joined(separator: " "))
        }
        return .init(thread: thread, records: records, categories: categories)
    }
}

enum NativeConversationSource {
    /// The newest single-category records of the current period. A record with a split or a transfer has no one
    /// category to propose.
    static func records(
        _ spending: NativeSpendingFacts?, read: FinancialEngineRead, limit: Int
    ) -> [NativeConversationRecord] {
        guard let spending else { return [] }
        let references = Set(spending.categories.flatMap(\.events))
        let events = read.ledger.events.filter { event in
            event.metadata.state.isActive && references.contains(.init(spaceID: read.basis.spaceID, id: event.id))
                && spending.window.current.contains(event.dates.financialDate)
                && event.content.classifications.count <= 1 && event.components.count == 1
        }
        return
            events
            .sorted {
                ($0.dates.financialDate, $0.id.rawValue.uuidString)
                    > ($1.dates.financialDate, $1.id.rawValue.uuidString)
            }
            .prefix(limit).enumerated().compactMap { index, event in
                guard let component = event.components.first else { return nil }
                let counterparty = component.counterparty.flatMap { reference in
                    read.ledger.catalog.counterparties.first { $0.id == reference.id }?.name
                }
                return .init(
                    id: "r\(index + 1)", event: .init(spaceID: read.basis.spaceID, id: event.id),
                    revision: event.metadata.revision, date: event.dates.financialDate, amount: component.amount,
                    counterparty: counterparty, category: event.content.classifications.first?.category)
            }
    }

    static func categories(read: FinancialEngineRead, limit: Int) -> [NativeConversationCategory] {
        read.ledger.catalog.categories
            .filter(\.metadata.state.isActive)
            .sorted { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }
            .prefix(limit).enumerated().map { index, category in
                .init(
                    id: "k\(index + 1)", category: .init(spaceID: read.basis.spaceID, id: category.id),
                    name: category.name)
            }
    }
}
