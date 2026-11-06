public import Foundation
public import VeyrandiCore

public enum NativeChangeSkip: Hashable, Sendable { case excluded, conflict, missing }

/// The real result of one row of the change preview.
public enum NativeChangeResult: Hashable, Sendable {
    case saved
    case notSaved
    /// The store did not report the outcome, so the row claims neither result.
    case unknown
    case notChanged(NativeChangeSkip)
}

/// A row of the preview: the person's choice for one proposed change.
public struct NativeChangeRow: Hashable, Sendable, Identifiable {
    public let change: NativeConversationChange
    public var category: ScopedReference<VeyrandiCore.Category>?
    public var included: Bool
    public var id: String { change.id }

    public init(change: NativeConversationChange, included: Bool = true) {
        self.init(change: change, category: change.after, included: included)
    }
    public init(
        change: NativeConversationChange, category: ScopedReference<VeyrandiCore.Category>?, included: Bool = true
    ) {
        self.change = change; self.category = category; self.included = included
    }
}

/// The only path from a proposed change to a write. The person's Apply calls it; generation has no route here.
public enum NativeConversationApply {
    /// Each row is one reviewed command against the current book, so a failed row never hides a saved one.
    public static func apply(  // swiftlint:disable:this function_parameter_count
        _ rows: [NativeChangeRow], record: NativeAnalysisRecord, deviceID: UUID, at instant: Date,
        read: () async throws -> FinancialEngineRead,
        commit: (LedgerCommand, CalculationReadBasis) async throws -> Void,
        isolation: isolated (any Actor)? = #isolation
    ) async -> [String: NativeChangeResult] {
        var results: [String: NativeChangeResult] = [:]
        for row in rows {
            guard row.included else {
                results[row.id] = .notChanged(.excluded)
                continue
            }
            do {
                let current = try await read()
                switch try review(row, record: record, read: current, deviceID: deviceID, at: instant) {
                case .command(let command):
                    try await commit(command, current.basis)
                    results[row.id] = .saved
                case .skip(let reason):
                    results[row.id] = .notChanged(reason)
                }
            } catch NativeAnalysisFailure.unknownOutcome {
                results[row.id] = .unknown
            } catch {
                results[row.id] = .notSaved
            }
        }
        return results
    }

    /// Why a row cannot apply to the current book, for the preview before Apply; nil when it can.
    public static func blocker(of change: NativeConversationChange, book: LedgerBook) -> NativeChangeSkip? {
        guard let event = book.events.first(where: { $0.id == change.record.id }), event.metadata.state.isActive else {
            return .missing
        }
        return event.metadata.revision == change.expectedRevision ? nil : .conflict
    }

    private enum Review {
        case command(LedgerCommand)
        case skip(NativeChangeSkip)
    }

    private static func review(
        _ row: NativeChangeRow, record: NativeAnalysisRecord, read: FinancialEngineRead, deviceID: UUID,
        at instant: Date
    ) throws -> Review {
        let source = record.prepared.source
        guard source.sameAuthority(as: read.basis), record.answer?.changes.contains(row.change) == true else {
            return .skip(.missing)
        }
        let run = record.prepared.request.run
        let proposal = try AnalysisProposal(
            metadata: run.metadata, run: .init(spaceID: source.spaceID, id: run.id), target: .event(row.change.record),
            terms: .init(
                expectedRevision: row.change.expectedRevision, change: .classification(row.category),
                sourceRecords: [row.change.record]))
        try proposal.validate(
            run: AnalysisRun(
                id: run.id, metadata: run.metadata, conversation: run.conversation, request: run.request,
                runState: record.state))
        if let blocker = blocker(of: row.change, book: read.ledger) { return .skip(blocker) }
        let plan = try NativeRecordEdit.prepare(
            .category(row.category), records: [row.change.record], book: read.ledger, deviceID: deviceID,
            operationID: UUID(), at: instant)
        guard let command = plan.command else { return .skip(.conflict) }
        return .command(command)
    }
}
