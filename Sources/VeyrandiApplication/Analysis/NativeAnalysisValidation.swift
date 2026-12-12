import Foundation
public import VeyrandiCore

enum NativeAnalysisValidation {
    static func authorize(
        _ request: NativeAccountAnalysisRequest, source: CalculationReadBasis, at instant: Date
    ) throws {
        let run = request.run, scope = run.request.scope
        let period = request.spending.period
        let expected = try NativeAccountAnalysisRequest.scope(
            spaceID: source.spaceID, domains: request.domains, period: period)
        guard scope == expected, request.selectedUnits.isEmpty != period.requiresAccounts,
            routeIsConsistent(request, principal: source.principal)
        else { throw NativeAnalysisFailure.invalidScope }
        do { try run.validate(request.authorization, principal: source.principal, at: instant) } catch {
            throw NativeAnalysisFailure.invalidConsent
        }
    }

    static func routeIsConsistent(_ request: NativeAccountAnalysisRequest, principal: EntityID<LocalIdentity>) -> Bool {
        let run = request.run.request, auth = request.authorization, provider = auth.provider
        switch provider.route {
        case .local:
            return run.recipients.isEmpty && run.funding == .application && auth.profile.funding == .application
                && provider.credential == nil && provider.serviceID == NativeAnalysisModelInfo.onDeviceServiceID
        case .direct, .providerHosted:
            guard let cloud = NativeAIProvider(rawValue: provider.serviceID), cloud.route == provider.route,
                let credential = provider.credential, credential.owner == principal,
                [.userAPIKey, .nativeOAuth].contains(credential.authentication)
            else { return false }
            let payer = ServicePayer.userAccount(principal)
            return run.funding == payer && auth.profile.funding == payer && auth.consent.terms.funding == payer
                && run.recipients == cloud.recipients(model: auth.profile.modelID)
                && auth.consent.terms.recipients == run.recipients
        }
    }

    static func facts(
        _ request: NativeAccountAnalysisRequest, read: FinancialEngineRead
    ) throws -> [NativeAnalysisFact] {
        if request.spending.period.isCard { return [] }
        return try request.selectedUnits.sorted { $0.rawValue.uuidString < $1.rawValue.uuidString }.map { id in
            guard let unit = read.ledger.units.first(where: { $0.id == id && $0.metadata.state.isActive }),
                let account = read.ledger.accounts.first(where: {
                    $0.id == unit.account.id && $0.metadata.state.isActive
                })
            else { throw NativeAnalysisFailure.invalidScope }
            let balance = try read.ledger.balance(for: .init(spaceID: read.basis.spaceID, id: id), asOf: request.cutoff)
            return .init(unit: unit, accountName: account.name, balance: balance.basis, deficit: balance.deficit)
        }
    }
}

public extension NativeAnalysisPrepared {
    func validatedContext() throws -> ContextManifest {
        try NativeAnalysisValidation.authorize(request, source: source, at: capturedAt)
        try validateSpending(spending)
        if request.spending.period.isCard {
            guard facts.isEmpty, capturedAt.timeIntervalSinceReferenceDate.isFinite,
                conversation.with(thread: []) == .init(thread: [], records: [], categories: [])
            else { throw NativeAnalysisFailure.invalidOutput }
            let input = try ResolvedContextInput(snapshot: makeCardSnapshot(), disclosure: request.run.request.scope)
            return try manifest(inputs: [input], omitted: [])
        }
        guard Set(facts.map { $0.unit.id }) == request.selectedUnits,
            facts.count == request.selectedUnits.count, Set(facts.map(\.snapshotID)).count == facts.count,
            capturedAt.timeIntervalSinceReferenceDate.isFinite
        else { throw NativeAnalysisFailure.invalidOutput }
        let scope = try AnalysisScope(spaces: [source.spaceID], domains: [.accounts])
        var resolved = try facts.map { fact in
            try fact.unit.metadata.require(spaceID: source.spaceID)
            guard !fact.accountName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw NativeAnalysisFailure.invalidOutput
            }
            let snapshot = try makeSnapshot(fact)
            return try ResolvedContextInput(snapshot: snapshot, disclosure: scope)
        }
        let activity = try AnalysisScope(spaces: [source.spaceID], domains: [.activity])
        resolved.append(try ResolvedContextInput(snapshot: makeSpendingSnapshot(spending), disclosure: activity))
        var omitted: Set<FinancialDomain> = []
        let values = conversationValues
        for (index, domain) in NativeConversationDomain.allCases.enumerated() where request.domains.contains(domain) {
            let amounts = values.filter { domain.kinds.contains($0.kind) }
            guard !amounts.isEmpty else {
                omitted.insert(domain.financial)
                continue
            }
            let disclosure = try AnalysisScope(spaces: [source.spaceID], domains: [domain.financial])
            let snapshot = try makeDomainSnapshot(domain, amounts: amounts, number: index + 1)
            resolved.append(try ResolvedContextInput(snapshot: snapshot, disclosure: disclosure))
        }
        return try manifest(inputs: resolved, omitted: omitted)
    }

    private func manifest(inputs resolved: [ResolvedContextInput], omitted: Set<FinancialDomain>) throws
        -> ContextManifest
    {
        let manifest = try ContextManifest(
            id: manifestID, run: .init(spaceID: source.spaceID, id: request.run.id), cutoff: capturedAt,
            inputs: resolved.map {
                try SnapshotReference(
                    snapshot: .init(spaceID: source.spaceID, id: $0.snapshot.id),
                    revision: $0.snapshot.metadata.revision, domains: $0.disclosure.domains)
            }, omittedDomains: omitted)
        try manifest.validate(run: request.run, resolvedInputs: resolved)
        return manifest
    }

    private func validateSpending(_ spending: NativeSpendingFacts) throws {
        let ids = spending.categories.map(\.id)
        let options = request.spending
        let currencies = Set(facts.map(\.unit.currency))
        let expected = options.reportingCurrency(for: currencies)
        guard options.period.isForecast == (spending.forecast != nil) else { throw NativeAnalysisFailure.invalidOutput }
        if let work = options.period.workComparison {
            guard work.cost.currency == expected, spending.categories.isEmpty, spending.complete,
                options.rates.isEmpty, work.converted == spending.converted
            else { throw NativeAnalysisFailure.invalidOutput }
        }
        guard (spending.totals != nil) == options.period.requiresAccounts,
            spending.totals.map({ $0.current.currency == expected }) != false
        else { throw NativeAnalysisFailure.invalidOutput }
        if let forecast = spending.forecast {
            guard forecast.total.currency == expected, spending.categories.isEmpty, spending.complete,
                options.rates.isEmpty
            else { throw NativeAnalysisFailure.invalidOutput }
        }
        guard spending.window == (try NativeSpendingWindow(options.period, cutoff: request.cutoff)),
            spending.currency == expected, Set(ids).count == ids.count,
            ids.allSatisfy({ UUID(uuidString: $0)?.uuidString == $0 }),
            spending.categories.allSatisfy({
                $0.current.currency == spending.currency && $0.previous.currency == spending.currency
                    && $0.change.currency == spending.currency
                    && $0.category.map { $0.spaceID == source.spaceID } ?? true
            })
        else { throw NativeAnalysisFailure.invalidOutput }
    }

}

extension NativeAnalysisPrepared {
    private func makeCardSnapshot() throws -> CalculationSnapshot {
        let forecast = request.spending.period.isForecast
        let work = request.spending.period.workComparison
        let run = request.run
        let pointer = EntityPointer(ScopedReference<AnalysisRun>(spaceID: source.spaceID, id: run.id))
        let origin = forecast ? "Core subscription plan" : "Core ledger report"
        let provenance = try CalculationProvenance(
            source: work == nil ? origin : "Core work equivalent",
            vintage: String(source.storeGeneration.rawValue), observedAt: capturedAt)
        let values = conversationValues
        guard let first = values.first else { throw NativeAnalysisFailure.invalidOutput }
        var inputs = values.map { CalculationInputValue.money(name: $0.id, value: $0.money) }
        if let work {
            inputs.append(.quantity(name: "workHours", value: work.hours))
            inputs.append(.label(name: "payBasis", value: work.pay.rawValue))
        }
        let input = try ResolvedCalculationInput(
            record: .init(reference: pointer, revision: run.metadata.revision, values: inputs),
            metadata: run.metadata, readBasis: source,
            details: .init(
                dates: .init(financialDate: spending.window.current.start, recordedAt: capturedAt),
                provenance: [provenance], disclosure: .init(domains: run.request.scope.domains)))
        let kind: CalculationKind = forecast ? .forecast : .cashFlow
        let query = try CalculationQuery(
            kind: work == nil ? kind : .workEquivalent,
            dates: .init(cutoff: request.cutoff, period: spending.window.scope),
            reportingCurrency: spending.currency, selection: [pointer])
        let basis = try CalculationBasis(
            query: query, readBasis: source, inputs: [input], dateEligibility: forecast ? .forecastHorizon : .asOf)
        let formula = forecast ? "native-subscription-year" : "native-card-spending"
        let program = try CalculationProgram(
            formula: work == nil ? formula : "native-work-equivalent", instructions: [],
            output: .input(.init(reference: pointer, name: work == nil ? first.id : "workHours")))
        return try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: source, calculatedAt: capturedAt
        ).makeSnapshot(
            metadata: RecordMetadata(spaceID: source.spaceID, createdAt: capturedAt),
            id: .init(manifestID.rawValue), currentReadBasis: source)
    }

    private func makeSpendingSnapshot(_ spending: NativeSpendingFacts) throws -> CalculationSnapshot {
        guard let unit = facts.map(\.unit).min(by: { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }) else {
            throw NativeAnalysisFailure.invalidOutput
        }
        var values: [CalculationInputValue] = [
            .money(name: "current", value: try spending.current),
            .money(name: "previous", value: try spending.previous),
        ]
        for (index, category) in spending.categories.enumerated() {
            values.append(.money(name: "current \(index + 1)", value: category.current))
            values.append(.money(name: "previous \(index + 1)", value: category.previous))
        }
        let pointer = EntityPointer(ScopedReference<AccountUnit>(spaceID: source.spaceID, id: unit.id))
        let provenance = try CalculationProvenance(
            source: "Core ledger report", vintage: String(source.storeGeneration.rawValue), observedAt: capturedAt)
        let input = try ResolvedCalculationInput(
            record: .init(reference: pointer, revision: unit.metadata.revision, values: values),
            metadata: unit.metadata, readBasis: source,
            details: .init(
                dates: .init(financialDate: request.cutoff, recordedAt: capturedAt), provenance: [provenance],
                disclosure: .init(domains: [.activity])))
        let query = try CalculationQuery(
            kind: .cashFlow, dates: .init(cutoff: request.cutoff, period: spending.window.scope),
            reportingCurrency: spending.currency, selection: [pointer])
        let basis = try CalculationBasis(query: query, readBasis: source, inputs: [input])
        let program = try CalculationProgram(
            formula: "native-period-spending", instructions: [],
            output: .input(.init(reference: pointer, name: "current")))
        return try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: source, calculatedAt: capturedAt
        ).makeSnapshot(
            metadata: RecordMetadata(spaceID: source.spaceID, createdAt: capturedAt),
            id: .init(manifestID.rawValue), currentReadBasis: source)
    }

    private func makeDomainSnapshot(
        _ domain: NativeConversationDomain, amounts: [NativeConversationValue], number: Int
    ) throws -> CalculationSnapshot {
        guard let unit = facts.map(\.unit).min(by: { $0.id.rawValue.uuidString < $1.id.rawValue.uuidString }) else {
            throw NativeAnalysisFailure.invalidOutput
        }
        let pointer = EntityPointer(ScopedReference<AccountUnit>(spaceID: source.spaceID, id: unit.id))
        let provenance = try CalculationProvenance(
            source: "Core planning read", vintage: String(source.storeGeneration.rawValue), observedAt: capturedAt)
        let input = try ResolvedCalculationInput(
            record: .init(
                reference: pointer, revision: unit.metadata.revision,
                values: amounts.map { .money(name: $0.id, value: $0.money) }),
            metadata: unit.metadata, readBasis: source,
            details: .init(
                dates: .init(financialDate: request.cutoff, recordedAt: capturedAt), provenance: [provenance],
                disclosure: .init(domains: [domain.financial])))
        let query = try CalculationQuery(
            kind: domain == .budgets ? .budget : .forecast, dates: .init(cutoff: request.cutoff),
            reportingCurrency: amounts[0].money.currency, selection: [pointer])
        let basis = try CalculationBasis(query: query, readBasis: source, inputs: [input])
        let program = try CalculationProgram(
            formula: "native-\(domain.rawValue)-scope", instructions: [],
            output: .input(.init(reference: pointer, name: amounts[0].id)))
        var bytes = manifestID.rawValue.uuid
        bytes.15 ^= UInt8(number)
        return try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: source, calculatedAt: capturedAt
        ).makeSnapshot(
            metadata: RecordMetadata(spaceID: source.spaceID, createdAt: capturedAt), id: .init(UUID(uuid: bytes)),
            currentReadBasis: source)
    }

    private func makeSnapshot(_ fact: NativeAnalysisFact) throws -> CalculationSnapshot {
        let value: CalculationInputValue
        switch fact.balance {
        case .anchored(let money):
            try money.require(currency: fact.unit.currency)
            let deficit = money.isNegative ? money.negated() : Money(.zero, currency: money.currency)
            guard fact.deficit == deficit else { throw NativeAnalysisFailure.invalidOutput }
            value = .money(name: "balance", value: money)
        case .unknownBeforeOpening, .unavailableOpening:
            guard fact.deficit == nil else { throw NativeAnalysisFailure.invalidOutput }
            let reason = if case .unknownBeforeOpening = fact.balance { "beforeOpening" } else { "missingOpening" }
            value = .missing(name: "balance", reason: reason)
        }
        let pointer = EntityPointer(ScopedReference<AccountUnit>(spaceID: source.spaceID, id: fact.unit.id))
        let provenance = try CalculationProvenance(
            source: "Core ledger balance", vintage: String(source.storeGeneration.rawValue), observedAt: capturedAt)
        let input = try ResolvedCalculationInput(
            record: .init(reference: pointer, revision: fact.unit.metadata.revision, values: [value]),
            metadata: fact.unit.metadata, readBasis: source,
            details: .init(
                dates: .init(financialDate: request.cutoff, recordedAt: capturedAt),
                provenance: [provenance],
                disclosure: .init(domains: [.accounts])))
        let query = try CalculationQuery(
            kind: .balance, dates: .init(cutoff: request.cutoff), reportingCurrency: fact.unit.currency,
            selection: [pointer])
        let basis = try CalculationBasis(query: query, readBasis: source, inputs: [input])
        let program = try CalculationProgram(
            formula: "native-account-balance", instructions: [],
            output: .input(.init(reference: pointer, name: "balance")))
        return try CalculationEvaluator.execute(
            program: program, basis: basis, currentReadBasis: source, calculatedAt: capturedAt
        ).makeSnapshot(
            metadata: RecordMetadata(spaceID: source.spaceID, createdAt: capturedAt), id: fact.snapshotID,
            currentReadBasis: source)
    }
}
