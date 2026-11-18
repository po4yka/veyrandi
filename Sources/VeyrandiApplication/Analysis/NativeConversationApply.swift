public import Foundation
public import VeyrandiCore

public enum NativeChangeSkip: Hashable, Sendable {
    case excluded, conflict, missing
    /// The reviewed edit does not apply to this record, for example a refund, a linked record or an archived account.
    case notApplicable
}

/// The real result of one row of the change preview.
public enum NativeChangeResult: Hashable, Sendable {
    case saved
    case notSaved
    /// The store did not report the outcome, so the row claims neither result.
    case unknown
    case notChanged(NativeChangeSkip)
}

/// The change of one account balance at the run's cutoff that a record move makes.
public struct NativeBalanceEffect: Hashable, Sendable {
    public let unit: ScopedReference<AccountUnit>
    public let name: String
    /// Nil when the balance has no anchored value at the cutoff, so no exact change exists.
    public let change: Money?
}

/// A row of the preview: the person's choice for one proposed change.
public struct NativeChangeRow: Hashable, Sendable, Identifiable {
    public let change: NativeConversationChange
    /// The category that a category change saves; the person can edit it. Other kinds ignore it.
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
    /// Cancellation stops before the next row; the rows that were saved keep their result.
    public static func apply(  // swiftlint:disable:this function_parameter_count
        _ rows: [NativeChangeRow], record: NativeAnalysisRecord, deviceID: UUID, at instant: Date,
        read: () async throws -> FinancialEngineRead,
        commit: (LedgerCommand, CalculationReadBasis) async throws -> Void,
        isolation: isolated (any Actor)? = #isolation
    ) async -> [String: NativeChangeResult] {
        var results: [String: NativeChangeResult] = [:]
        for row in rows {
            // A cancelled task writes no further row. A row that was not reached has no result.
            if Task.isCancelled { break }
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

    /// The balance effect of an account move on both accounts, from the ledger: the current book against the same
    /// book with the reviewed command applied. Empty for other kinds and for a move that cannot apply. A balance
    /// that is unknown at the record date, before an opening, has no exact change.
    public static func balanceEffects(
        of change: NativeConversationChange, record: NativeAnalysisRecord, book: LedgerBook
    ) throws -> [NativeBalanceEffect] {
        guard case .account(let source, let target) = change.edit, blocker(of: change, book: book) == nil,
            let event = book.events.first(where: { $0.id == change.record.id }),
            let command = try edit(change.edit, category: nil, record: change.record, book: book, at: record)
        else { return [] }
        let after = try book.applying(command, at: record.prepared.capturedAt).book
        let cutoff = record.prepared.request.cutoff
        return try [source, target].map { account in
            let opening = book.openings.first {
                $0.accountUnit == account.unit && $0.metadata.state.hasFinancialEffect
            }
            let old = try book.balance(for: account.unit, asOf: cutoff).basis
            let new = try after.balance(for: account.unit, asOf: cutoff).basis
            guard let opening, event.dates.financialDate >= opening.date, case .anchored(let before) = old,
                case .anchored(let value) = new
            else { return .init(unit: account.unit, name: account.name, change: nil) }
            return .init(unit: account.unit, name: account.name, change: try value.subtracting(before))
        }
    }

    /// The reviewed command of an edit against this book, or nil when the edit does not apply to the record.
    private static func edit(
        _ edit: NativeConversationChange.Edit, category: ScopedReference<VeyrandiCore.Category>?,
        record reference: ScopedReference<LedgerEvent>, book: LedgerBook, at record: NativeAnalysisRecord
    ) throws -> LedgerCommand? {
        try NativeRecordEdit.prepare(
            recordEdit(edit, category: category), records: [reference], book: book, deviceID: UUID(),
            operationID: UUID(), at: record.prepared.capturedAt
        ).command
    }

    private static func recordEdit(
        _ edit: NativeConversationChange.Edit, category: ScopedReference<VeyrandiCore.Category>?
    ) -> NativeRecordEditChange {
        switch edit {
        case .category: .category(category)
        case .addTags(let tags): .addTags(Set(tags.map(\.tag)))
        case .account(_, let target): .account(target.unit)
        }
    }

    /// Why a row cannot apply to the current book, for the preview before Apply; nil when it can.
    public static func blocker(of change: NativeConversationChange, book: LedgerBook) -> NativeChangeSkip? {
        guard let event = book.events.first(where: { $0.id == change.record.id }), event.metadata.state.isActive else {
            return .missing
        }
        guard event.metadata.revision == change.expectedRevision else { return .conflict }
        // A tag or account edit that the reviewed command would skip cannot be included. A category row stays
        // open, because the person can still choose another category.
        if case .category = change.edit { return nil }
        let applies =
            (try? NativeRecordEdit.prepare(
                recordEdit(change.edit, category: nil), records: [change.record], book: book, deviceID: UUID(),
                operationID: UUID(), at: Date()
            ).command) != nil
        return applies ? nil : .notApplicable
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
        let proposed: ProposedChange =
            switch row.change.edit {
            case .category: .classification(row.category)
            case .addTags(let tags): .tags(Set(tags.map(\.tag)))
            case .account(_, let target): .account(target.unit)
            }
        let proposal = try AnalysisProposal(
            metadata: run.metadata, run: .init(spaceID: source.spaceID, id: run.id), target: .event(row.change.record),
            terms: .init(
                expectedRevision: row.change.expectedRevision, change: proposed, sourceRecords: [row.change.record]))
        try proposal.validate(
            run: AnalysisRun(
                id: run.id, metadata: run.metadata, conversation: run.conversation, request: run.request,
                runState: record.state))
        if let blocker = blocker(of: row.change, book: read.ledger) { return .skip(blocker) }
        let plan = try NativeRecordEdit.prepare(
            recordEdit(row.change.edit, category: row.category), records: [row.change.record], book: read.ledger,
            deviceID: deviceID, operationID: UUID(), at: instant)
        guard let command = plan.command else { return .skip(.notApplicable) }
        return .command(command)
    }
}
