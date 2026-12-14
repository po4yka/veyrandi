public import Foundation
import VeyrandiCore

public actor NativeAnalysisService {
    let repository: any LedgerRepository
    let model: any NativeAnalysisModel
    let history: any NativeAnalysisHistoryStore
    var pending: Set<EntityID<AnalysisRun>> = []
    var cancelled: Set<EntityID<AnalysisRun>> = []
    var tasks: [EntityID<AnalysisRun>: Task<NativeAnalysisSelection, any Error>] = [:]
    let now: @Sendable () -> Date

    public init(
        repository: any LedgerRepository, model: any NativeAnalysisModel, history: any NativeAnalysisHistoryStore,
        now: @escaping @Sendable () -> Date
    ) {
        self.repository = repository; self.model = model; self.history = history; self.now = now
    }

    public func readiness(language: NativeAnalysisLanguage) async -> NativeAnalysisReadiness {
        await model.readiness(language: language)
    }

    public func reviewsBeforeSending() async -> Bool { await model.reviewsBeforeSending() }

    public func pricing(for model: NativeAnalysisModelInfo) async -> NativeAIPricing? {
        guard let provider = model.provider else { return nil }
        return await self.model.pricing(model: model.modelID, provider: provider)
    }

    public func prepare(_ request: NativeAccountAnalysisRequest) async throws -> NativeAnalysisPrepared {
        let read = try await repository.read(spaceID: request.run.metadata.spaceID)
        try NativeAnalysisValidation.authorize(request, source: read.basis, at: now())
        let info: NativeAnalysisModelInfo
        switch await model.readiness(language: request.language) {
        case .available(let value): info = value
        case .unavailable(let reason): throw reason
        }
        guard info.modelID == request.authorization.profile.modelID,
            info.serviceID == request.authorization.provider.serviceID,
            info.keyHandle == request.authorization.provider.credential?.handle
        else { throw NativeAnalysisFailure.routeChanged }
        guard info.contextSize.map({ $0 > 0 }) ?? true else { throw NativeAnalysisFailure.invalidScope }
        let facts = try NativeAnalysisValidation.facts(request, read: read)
        let spending = try NativeSpendingCalculation.facts(request, read: read)
        let trimmed = request.conversation.question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= NativeConversationRequest.longestQuestion else {
            throw NativeAnalysisFailure.invalidScope
        }
        let capturedAt = now()
        let draft = NativeAnalysisPrepared(
            request: request, source: read.basis, facts: facts, capturedAt: capturedAt, model: info,
            spending: spending, conversation: .init(thread: [], records: [], categories: []))
        let context = try await conversationContext(for: draft, read: read)
        let unpriced = NativeAnalysisPrepared(
            request: request, source: read.basis, facts: facts, capturedAt: capturedAt,
            manifestID: draft.manifestID, model: info, spending: spending, conversation: context)
        _ = try unpriced.validatedContext()
        var estimate: Decimal?
        if let provider = info.provider, let bytes = unpriced.conversationInput.estimateBytes,
            let pricing = await model.pricing(model: info.modelID, provider: provider)
        {
            estimate = NativeAICostEstimate.maximum(
                inputBytes: bytes, maxOutputTokens: NativeAIStructuredRequest.outputTokens, pricing: pricing)
        }
        return NativeAnalysisPrepared(
            request: request, source: read.basis, facts: facts, capturedAt: capturedAt,
            manifestID: unpriced.manifestID, model: info, spending: spending, conversation: context,
            estimateUSD: estimate)
    }

    private func conversationContext(
        for draft: NativeAnalysisPrepared, read: FinancialEngineRead
    ) async throws -> NativeConversationContext {
        let request = draft.request
        let earlier = try await history.records(
            spaceID: read.basis.spaceID, principal: read.basis.principal, storeID: read.basis.storeID
        )
        .filter { $0.prepared.request.run.conversation.id == request.run.conversation.id }
        .sorted { $0.prepared.capturedAt < $1.prepared.capturedAt }
        let context: NativeConversationContext
        if request.spending.period.isCard {
            context = .init(thread: [], records: [], categories: [])
        } else {
            let small = draft.model.contextSize.map { $0 < NativeConversationContext.smallModel } ?? false
            let records = NativeConversationSource.records(
                draft.spending, read: read, units: request.selectedUnits,
                limit: small ? 10 : NativeConversationContext.recordLimit)
            let categories = NativeConversationSource.categories(
                read: read, limit: small ? 20 : NativeConversationContext.categoryLimit)
            let tags = NativeConversationSource.tags(read: read, limit: small ? 10 : NativeConversationContext.tagLimit)
            let accounts = NativeConversationSource.accounts(draft.facts)
            context = NativeConversationDomainSource.context(
                .init(thread: [], records: records, categories: categories, tags: tags, accounts: accounts),
                domains: request.domains, read: read, cutoff: request.cutoff, rates: request.spending.rates)
        }
        let values = NativeAnalysisPrepared(
            request: request, source: draft.source, facts: draft.facts, capturedAt: draft.capturedAt,
            model: draft.model, spending: draft.spending, conversation: context
        ).conversationValues
        for prior in earlier {
            let other = prior.prepared
            guard other.source == read.basis, other.model.sameRoute(as: draft.model),
                other.request.selectedUnits == request.selectedUnits, other.request.cutoff == request.cutoff,
                other.request.spending == request.spending, other.request.language == request.language,
                other.request.domains == request.domains, other.conversationValues == values,
                other.conversation.with(thread: []) == context
            else { throw NativeAnalysisFailure.threadChanged }
        }
        let answered = earlier.filter { $0.state == .validated }
        let recent = answered.suffix(NativeConversationContext.threadLimit)
        let thread = recent.compactMap { prior -> NativeConversationTurn? in
            guard let reply = prior.selection?.reply else { return nil }
            return .init(
                question: prior.prepared.request.conversation.question,
                answer: reply.sentences.map(\.text).joined(separator: " "))
        }
        return context.with(thread: thread)
    }
}

enum NativeConversationSource {
    static func records(
        _ spending: NativeSpendingFacts, read: FinancialEngineRead, units: Set<EntityID<AccountUnit>>, limit: Int
    ) -> [NativeConversationRecord] {
        let references = Set(spending.categories.flatMap(\.events))
        let events = read.ledger.events.filter { event in
            event.metadata.state.isActive && references.contains(.init(spaceID: read.basis.spaceID, id: event.id))
                && spending.window.current.contains(event.dates.financialDate)
                && event.movements.allSatisfy { units.contains($0.accountUnit.id) }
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
                    counterparty: counterparty, category: event.content.classifications.first?.category,
                    tags: event.eventTags,
                    unit: event.movements.count == 1 ? event.movements.first?.accountUnit : nil)
            }
    }

    static func tags(read: FinancialEngineRead, limit: Int) -> [NativeConversationTag] {
        var uses: [EntityID<Tag>: Int] = [:]
        for event in read.ledger.events where event.metadata.state.isActive {
            for tag in event.eventTags { uses[tag.id, default: 0] += 1 }
        }
        return read.ledger.catalog.tags
            .filter(\.metadata.state.isActive)
            .sorted {
                (uses[$0.id] ?? 0, $1.id.rawValue.uuidString) > (uses[$1.id] ?? 0, $0.id.rawValue.uuidString)
            }
            .prefix(limit).enumerated().map { index, tag in
                .init(id: "t\(index + 1)", tag: .init(spaceID: read.basis.spaceID, id: tag.id), name: tag.name)
            }
    }

    static func accounts(_ facts: [NativeAnalysisFact]) -> [NativeConversationAccount] {
        let ordered = facts.sorted { $0.unit.id.rawValue.uuidString < $1.unit.id.rawValue.uuidString }
        return ordered.enumerated().map { index, fact in
            .init(
                id: "a\(index + 1)", unit: .init(spaceID: fact.unit.metadata.spaceID, id: fact.unit.id),
                name: fact.accountName, currency: fact.unit.currency)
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
