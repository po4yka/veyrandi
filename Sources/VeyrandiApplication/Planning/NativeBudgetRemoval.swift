import CryptoKit
public import Foundation
public import VeyrandiCore

/// The budget before and after one accepted write, so that Undo can restore the earlier budget.
public struct NativeBudgetUndo: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case created, saved, removed }
    public let kind: Kind
    public let spaceID: SpaceID
    public let budgetID: EntityID<Budget>
    public let before: BudgetPlan?
    public let after: BudgetPlan
    public let beforeTarget: FundingTarget?
    public let afterTarget: FundingTarget?

    public init(
        kind: Kind, before: BudgetPlan?, after: BudgetPlan, beforeTarget: FundingTarget? = nil,
        afterTarget: FundingTarget? = nil
    ) throws {
        guard before == nil || before?.budget.id == after.budget.id else { throw DomainValidationError.conflict }
        guard (kind == .created) == (before == nil) else { throw DomainValidationError.invalidValue("budget undo") }
        self.kind = kind; spaceID = after.budget.metadata.spaceID; budgetID = after.budget.id
        self.before = before; self.after = after; self.beforeTarget = beforeTarget; self.afterTarget = afterTarget
    }

    /// The receipt of a write that `read` already holds. `after` and its target come from `read`.
    public static func receipt(
        kind: Kind, before: BudgetPlan?, beforeTarget: FundingTarget? = nil, budgetID: EntityID<Budget>,
        read: FinancialEngineRead
    ) throws -> Self {
        guard let after = read.ledger.planning.budgets.first(where: { $0.budget.id == budgetID }) else {
            throw NativeBudgetRemoval.Refusal.missing
        }
        let target = after.fundingTarget.flatMap { reference in
            read.ledger.planning.targets.first { $0.id == reference.id }
        }
        return try .init(kind: kind, before: before, after: after, beforeTarget: beforeTarget, afterTarget: target)
    }

    /// The receipt of an editor save: `.created` without an original, else `.saved`.
    public static func afterSave(
        original: BudgetPlan?, originalTarget: FundingTarget? = nil, budgetID: EntityID<Budget>,
        read: FinancialEngineRead
    ) throws -> Self {
        try receipt(
            kind: original == nil ? .created : .saved, before: original, beforeTarget: originalTarget,
            budgetID: budgetID, read: read)
    }
}

public struct NativeBudgetRemovalPrepared: Hashable, Sendable {
    public let prepared: NativeBudgetPrepared
    public let undo: NativeBudgetUndo
}

/// Remove archives a budget. Undo restores the earlier budget only while the budget is still as the write left it.
public enum NativeBudgetRemoval {
    public enum Refusal: Error, Hashable { case reservedCash, changed, missing }

    /// With `original`, the budget that an editor reviewed, a newer change of the stored budget refuses the removal.
    public static func prepareRemove(  // swiftlint:disable:this function_parameter_count
        budgetID: EntityID<Budget>, original: BudgetPlan? = nil, read: FinancialEngineRead, deviceID: UUID,
        operationID: UUID, at instant: Date
    ) throws -> NativeBudgetRemovalPrepared {
        guard let plan = read.ledger.planning.budgets.first(where: { $0.budget.id == budgetID }),
            plan.budget.metadata.state.isActive
        else { throw Refusal.missing }
        if let original, !unchanged(plan.budget.metadata, original.budget.metadata) { throw Refusal.changed }
        let target = try currentTarget(of: plan, read: read)
        let write = Write(
            label: "budget-remove", read: read, deviceID: deviceID, operationID: operationID, instant: instant)
        let prepared = try archive(plan, target: target, write: write)
        let accepted = try acceptedTarget(of: prepared.plan, command: prepared.command, read: read, at: instant)
        return .init(
            prepared: prepared,
            undo: try .init(
                kind: .removed, before: plan, after: prepared.plan, beforeTarget: target, afterTarget: accepted))
    }

    public static func prepareUndo(
        _ undo: NativeBudgetUndo, read: FinancialEngineRead, deviceID: UUID, operationID: UUID, at instant: Date
    ) throws -> NativeBudgetPrepared {
        guard undo.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let current = read.ledger.planning.budgets.first(where: { $0.budget.id == undo.budgetID }) else {
            throw Refusal.missing
        }
        let target = try currentTarget(of: current, read: read)
        guard unchanged(current.budget.metadata, undo.after.budget.metadata),
            unchanged(target?.metadata, undo.afterTarget?.metadata)
        else { throw Refusal.changed }
        let write = Write(
            label: undo.before == nil ? "budget-undo-create" : "budget-undo", read: read, deviceID: deviceID,
            operationID: operationID, instant: instant)
        guard let before = undo.before else { return try archive(current, target: target, write: write) }
        var operations: [LedgerCommandOperation] = [.budget(before)]
        if let earlier = undo.beforeTarget { operations.insert(.fundingTarget(earlier), at: 0) }
        return try command(operations, plan: current, target: target, write: write)
    }

    /// Every write of a budget or target advances its revision, so an equal revision and state means no newer change.
    private static func unchanged(_ current: RecordMetadata?, _ recorded: RecordMetadata?) -> Bool {
        current?.revision == recorded?.revision && current?.state == recorded?.state
    }

    private static func currentTarget(of plan: BudgetPlan, read: FinancialEngineRead) throws -> FundingTarget? {
        guard let reference = plan.fundingTarget else { return nil }
        guard let target = read.ledger.planning.targets.first(where: { $0.id == reference.id }) else {
            throw Refusal.missing
        }
        return target
    }

    private static func acceptedTarget(
        of plan: BudgetPlan, command: LedgerCommand, read: FinancialEngineRead, at instant: Date
    ) throws -> FundingTarget? {
        guard let reference = plan.fundingTarget else { return nil }
        return try read.ledger.applying(command, at: instant).book.planning.targets.first { $0.id == reference.id }
    }

    /// The source read and the identity of one prepared write.
    private struct Write {
        let label: String
        let read: FinancialEngineRead
        let deviceID: UUID
        let operationID: UUID
        let instant: Date
    }

    /// Archives the budget and its cash target. Refused while an allocation of the target still holds cash.
    private static func archive(
        _ plan: BudgetPlan, target: FundingTarget?, write: Write
    ) throws -> NativeBudgetPrepared {
        let instant = write.instant
        if let target, try holdsCash(target, read: write.read) { throw Refusal.reservedCash }
        let budget = Budget(
            id: plan.budget.id, metadata: try archived(plan.budget.metadata, at: instant),
            definition: plan.budget.definition)
        let archivedPlan = try BudgetPlan(
            budget: budget, schedule: plan.schedule, periods: plan.periods, rules: plan.rules,
            fundingTarget: plan.fundingTarget, limitMoves: plan.limitMoves)
        var operations: [LedgerCommandOperation] = [.budget(archivedPlan)]
        if let target {
            let value = try FundingTarget(
                id: target.id, metadata: archived(target.metadata, at: instant), name: target.name,
                definition: target.definition)
            operations.insert(.fundingTarget(value), at: 0)
        }
        return try command(operations, plan: plan, target: target, write: write)
    }

    private static func archived(_ metadata: RecordMetadata, at instant: Date) throws -> RecordMetadata {
        try RecordMetadata(
            spaceID: metadata.spaceID, revision: metadata.revision, createdAt: metadata.createdAt,
            updatedAt: max(instant, metadata.updatedAt), state: .archived)
    }

    private static func holdsCash(_ target: FundingTarget, read: FinancialEngineRead) throws -> Bool {
        let uses = Dictionary(grouping: read.ledger.planning.uses, by: \.allocation.id)
        return try read.ledger.planning.allocations.contains { allocation in
            guard allocation.target.id == target.id, allocation.metadata.state.hasFinancialEffect else { return false }
            return try allocation.remaining(after: uses[allocation.id] ?? []).isPositive
        }
    }

    /// One `.budget` command, with the target first, against the current revisions, after a trial apply.
    private static func command(
        _ operations: [LedgerCommandOperation], plan: BudgetPlan, target: FundingTarget?, write: Write
    ) throws -> NativeBudgetPrepared {
        let read = write.read, instant = write.instant, deviceID = write.deviceID
        let spaceID = read.ledger.spaceID
        var expected: [ExpectedLedgerRevision] = [
            .init(target: .budget(.init(spaceID: spaceID, id: plan.budget.id)), revision: plan.budget.metadata.revision)
        ]
        if let target {
            expected.append(
                .init(
                    target: .fundingTarget(.init(spaceID: spaceID, id: target.id)), revision: target.metadata.revision))
        }
        let values = [
            write.label, spaceID.rawValue.uuidString, plan.budget.id.rawValue.uuidString,
            String(plan.budget.metadata.revision.rawValue), String(target?.metadata.revision.rawValue ?? 0),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        let digest = SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
        let command = try LedgerCommand(
            identity: .init(operationID: write.operationID, payloadDigest: digest, expectedRevisions: expected),
            operations: operations, authorDeviceID: deviceID, detailedHistory: true)
        let trial = try read.ledger.applying(command, at: instant)
        guard let accepted = trial.book.planning.budgets.first(where: { $0.budget.id == plan.budget.id }) else {
            throw DomainValidationError.missingReference("prepared budget")
        }
        return .init(command: command, expectedBasis: read.basis, plan: accepted)
    }
}
