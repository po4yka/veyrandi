public import Foundation
public import VeyrandiCore

public extension NativeAnalysisService {
    /// Runs the reviewed turn. `partial` receives the provisional sentences of a streamed answer when they change;
    /// the delivery holds only the checked answer.
    func perform(
        _ prepared: NativeAnalysisPrepared, partial: (@Sendable ([String]) async -> Void)? = nil
    ) async throws -> NativeAnalysisDelivery {
        _ = try prepared.validatedContext()
        let id = prepared.request.run.id
        guard !pending.contains(id) else { throw NativeAnalysisFailure.alreadyInProgress }
        pending.insert(id)
        defer { pending.remove(id); cancelled.remove(id); tasks.removeValue(forKey: id) }
        let current = try await repository.read(spaceID: prepared.source.spaceID)
        try NativeAnalysisValidation.authorize(prepared.request, source: current.basis, at: Date())
        guard prepared.source.sameAuthority(as: current.basis) else { throw NativeAnalysisFailure.accessChanged }
        let existing = try await history.records(
            spaceID: current.basis.spaceID, principal: current.basis.principal, storeID: current.basis.storeID)
        if let original = existing.first(where: { $0.prepared.request.run.id == id }) {
            return try await originalDelivery(original, prepared: prepared)
        }
        try validateFresh(prepared, read: current)
        switch await model.readiness(language: prepared.request.language) {
        case .available(let info):
            // A changed route after the review never runs the reviewed request elsewhere.
            guard info.modelID == prepared.model.modelID, info.provider == prepared.model.provider,
                info.keyHandle == prepared.model.keyHandle
            else {
                throw NativeAnalysisFailure.routeChanged
            }
        case .unavailable(let failure): throw failure
        }
        try Task.checkCancellation()
        let started = try await history.save(.init(prepared: prepared, state: .generating), expectedRevision: nil)
        if cancelled.contains(id) || Task.isCancelled {
            return await retain(.init(prepared: prepared, state: .cancelled, failure: .cancelled), started: started)
        }
        do {
            let latest = try await repository.read(spaceID: prepared.source.spaceID)
            try NativeAnalysisValidation.authorize(prepared.request, source: latest.basis, at: Date())
            try validateFresh(prepared, read: latest)
        } catch {
            let failure = error as? NativeAnalysisFailure ?? .accessChanged
            return await retain(.init(prepared: prepared, state: .failed, failure: failure), started: started)
        }
        let outcome = await executeModel(prepared, partial: partial)
        return await retain(outcome, started: started)
    }

    func retainHistory(_ record: NativeAnalysisRecord) async throws -> NativeAnalysisDelivery {
        try record.validate()
        guard record.state != .generating, record.state != .unknown else { throw NativeAnalysisFailure.unknownOutcome }
        let prepared = record.prepared
        let read = try await repository.read(spaceID: prepared.source.spaceID)
        try NativeAnalysisValidation.authorize(prepared.request, source: read.basis, at: Date())
        guard prepared.source.sameAuthority(as: read.basis) else { throw NativeAnalysisFailure.accessChanged }
        let originals = try await history.records(
            spaceID: read.basis.spaceID, principal: read.basis.principal, storeID: read.basis.storeID)
        guard let original = originals.first(where: { $0.prepared.request.run.id == prepared.request.run.id }),
            original.prepared == prepared
        else { throw NativeAnalysisFailure.unknownOutcome }
        return await retain(record, started: original)
    }

    func openRecord(runID: EntityID<AnalysisRun>, spaceID: SpaceID) async throws -> NativeAnalysisDelivery {
        let records = try await records(spaceID: spaceID)
        let latest = try await repository.read(spaceID: spaceID)
        guard let record = records.first(where: { $0.prepared.request.run.id == runID }),
            record.prepared.source.sameAuthority(as: latest.basis)
        else { return .withheld(runID, .accessChanged) }
        return .saved(record, record.prepared.source.freshness(comparedTo: latest.basis))
    }

    func cancel(runID: EntityID<AnalysisRun>) {
        guard pending.contains(runID) else { return }
        cancelled.insert(runID); tasks[runID]?.cancel()
    }

    /// History is disclosed only under the current trusted adapter's unchanged owner, store and access revision.
    /// Moves a finished run of the current book to Trash for thirty days.
    func trash(runID: EntityID<AnalysisRun>, spaceID: SpaceID, at instant: Date) async throws {
        guard try await records(spaceID: spaceID).contains(where: { $0.prepared.request.run.id == runID }) else {
            throw NativeAnalysisFailure.accessChanged
        }
        try Task.checkCancellation()
        try await history.trash(
            runID: runID, until: instant.addingTimeInterval(Double(NativeTrashedAnalysisRun.days) * 24 * 3600))
    }

    func restore(runID: EntityID<AnalysisRun>, spaceID: SpaceID, at instant: Date) async throws {
        guard
            try await trashed(spaceID: spaceID, at: instant).contains(where: {
                $0.record.prepared.request.run.id == runID
            })
        else { throw NativeAnalysisFailure.accessChanged }
        try await history.restore(runID: runID, at: instant)
    }

    /// The runs of the current book in Trash. A changed access shows none of them.
    func trashed(spaceID: SpaceID, at instant: Date) async throws -> [NativeTrashedAnalysisRun] {
        let read = try await repository.read(spaceID: spaceID)
        return try await history.trashed(
            spaceID: spaceID, principal: read.basis.principal, storeID: read.basis.storeID, at: instant
        ).filter { $0.record.prepared.source.sameAuthority(as: read.basis) }
    }

    func records(spaceID: SpaceID) async throws -> [NativeAnalysisRecord] {
        let read = try await repository.read(spaceID: spaceID)
        let records = try await history.records(
            spaceID: spaceID, principal: read.basis.principal, storeID: read.basis.storeID)
        let latest = try await repository.read(spaceID: spaceID)
        guard read.basis.sameAuthority(as: latest.basis) else { throw NativeAnalysisFailure.accessChanged }
        return records.filter { $0.prepared.source.sameAuthority(as: latest.basis) }
    }
}

extension NativeAnalysisService {
    func originalDelivery(
        _ original: NativeAnalysisRecord, prepared: NativeAnalysisPrepared
    ) async throws -> NativeAnalysisDelivery {
        let id = prepared.request.run.id
        guard original.prepared == prepared else { throw NativeAnalysisFailure.staleReview }
        guard original.state != .unknown, original.state != .generating else { return .withheld(id, .unknownOutcome) }
        let latest = try await repository.read(spaceID: prepared.source.spaceID)
        try NativeAnalysisValidation.authorize(prepared.request, source: latest.basis, at: Date())
        guard prepared.source.sameAuthority(as: latest.basis) else { return .withheld(id, .accessChanged) }
        return .saved(original, prepared.source.freshness(comparedTo: latest.basis))
    }

    func executeModel(
        _ prepared: NativeAnalysisPrepared, partial: (@Sendable ([String]) async -> Void)? = nil
    ) async -> NativeAnalysisRecord {
        let id = prepared.request.run.id
        let model = model
        let task = Task {
            guard let partial else { return try await model.converse(prepared.conversationInput) }
            let steps = NativeProvisionalSteps(prepared: prepared, send: partial)
            return try await model.converse(prepared.conversationInput) { await steps.offer($0) }
        }
        tasks[id] = task
        // A reply that arrives and is then withheld still has the usage that the provider reported for it.
        var received: NativeAnalysisSelection?
        do {
            let selection = try await withTaskCancellationHandler(
                operation: { try await task.value }, onCancel: { task.cancel() })
            received = selection
            _ = try prepared.answer(selection.reply)
            if cancelled.contains(id) || Task.isCancelled { throw CancellationError() }
            // No amount of a reply is final until the values still match the ledger.
            try validateFresh(prepared, read: try await repository.read(spaceID: prepared.source.spaceID))
            return .init(prepared: prepared, state: .validated, selection: selection)
        } catch {
            let failure =
                cancelled.contains(id) || Task.isCancelled || error is CancellationError
                ? NativeAnalysisFailure.cancelled : (error as? NativeAnalysisFailure ?? .generationFailed)
            return .init(
                prepared: prepared,
                state: failure == .cancelled
                    ? .cancelled : (failure == .refused || failure == .unverifiedAmount ? .refused : .failed),
                failure: failure, withheldUsage: received?.usage)
        }
    }

    func validateFresh(_ prepared: NativeAnalysisPrepared, read: FinancialEngineRead) throws {
        guard prepared.source == read.basis else { throw NativeAnalysisFailure.staleReview }
        let actual = try NativeAnalysisValidation.facts(prepared.request, read: read)
        guard actual.count == prepared.facts.count else { throw NativeAnalysisFailure.staleReview }
        for (current, retained) in zip(actual, prepared.facts) {
            guard current.unit == retained.unit, current.accountName == retained.accountName,
                current.balance == retained.balance, current.deficit == retained.deficit
            else { throw NativeAnalysisFailure.staleReview }
        }
        let current = try NativeSpendingCalculation.facts(prepared.request, read: read)
        guard current.sameValues(as: prepared.spending) else { throw NativeAnalysisFailure.staleReview }
    }

    func retain(_ outcome: NativeAnalysisRecord, started: NativeAnalysisRecord) async -> NativeAnalysisDelivery {
        // A cancelled caller still needs its original attempt receipt saved. This task has no financial writer.
        let repository = repository, history = history
        return await Task.detached {
            let prepared = outcome.prepared, id = prepared.request.run.id
            let retained: NativeAnalysisRecord?
            do { retained = try await history.save(outcome, expectedRevision: started.revision) } catch {
                retained = nil
            }
            let current: FinancialEngineRead
            do {
                current = try await repository.read(spaceID: prepared.source.spaceID)
                try NativeAnalysisValidation.authorize(prepared.request, source: current.basis, at: Date())
                guard prepared.source.sameAuthority(as: current.basis) else {
                    return NativeAnalysisDelivery.withheld(id, .accessChanged)
                }
            } catch { return .withheld(id, .accessChanged) }
            let freshness = prepared.source.freshness(comparedTo: current.basis)
            if let retained { return .saved(retained, freshness) }
            return .historyUnsaved(outcome, freshness)
        }.value
    }
}

extension CalculationReadBasis {
    func sameAuthority(as other: Self) -> Bool {
        spaceID == other.spaceID && principal == other.principal && storeID == other.storeID
            && accessRevision == other.accessRevision
    }
    func freshness(comparedTo other: Self) -> NativeAnalysisFreshness {
        storeGeneration == other.storeGeneration ? .current : .changedSource(currentGeneration: other.storeGeneration)
    }
}
