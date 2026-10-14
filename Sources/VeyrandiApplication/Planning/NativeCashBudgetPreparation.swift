import CryptoKit
public import Foundation
public import VeyrandiCore

public enum NativeCashBudgetCategory: Hashable, Sendable {
    case existing(VeyrandiCore.Category)
    case named(String)
}

/// Explicit intent creates an envelope owner; assigning received money is a separate review.
public struct NativeCashBudgetInput: Hashable, Sendable {
    public let spaceID: SpaceID
    public let budgetID: EntityID<Budget>
    public let targetID: EntityID<FundingTarget>
    public let categoryID: EntityID<VeyrandiCore.Category>
    public let ruleID: EntityID<BudgetRule>
    public let operationID: UUID
    public let original: NativeCashBudgetSource?
    public var name: String
    public var currency: Currency?
    public var category: NativeCashBudgetCategory?
    public var anchor: FinancialDate
    public var horizonEnd: FinancialDate
    public var cycle: BudgetCycle

    public init(spaceID: SpaceID, anchor: FinancialDate, horizonEnd: FinancialDate) {
        self.spaceID = spaceID; self.anchor = anchor; self.horizonEnd = horizonEnd
        budgetID = .init(); targetID = .init(); categoryID = .init(); ruleID = .init(); operationID = UUID()
        name = ""; currency = nil; category = nil; cycle = .months(1); original = nil
    }
    public init(editing source: NativeCashBudgetSource) throws {
        guard source.plan.budget.metadata.state.isActive, source.target.metadata.state.isActive,
            source.target.definition.policy == .manual, source.target.definition.target == nil,
            source.target.definition.minimumReserve == nil, source.target.definition.priority == 0
        else { throw DomainValidationError.invalidState("inactive or unsupported cash budget") }
        spaceID = source.plan.budget.metadata.spaceID; budgetID = source.plan.budget.id; targetID = source.target.id
        categoryID = .init(); ruleID = source.plan.rules[0].id; operationID = UUID(); original = source
        name = source.plan.budget.definition.name; currency = source.plan.budget.definition.currency
        category = .existing(source.category); anchor = source.plan.schedule.anchor
        horizonEnd = source.plan.schedule.horizon.end; cycle = source.plan.schedule.cycle
    }

    public init(
        restoringBudgetID: EntityID<Budget>, targetID: EntityID<FundingTarget>,
        categoryID: EntityID<VeyrandiCore.Category>,
        ruleID: EntityID<BudgetRule>, operationID: UUID, spaceID: SpaceID, original: NativeCashBudgetSource?,
        name: String, currency: Currency?, category: NativeCashBudgetCategory?, anchor: FinancialDate,
        horizonEnd: FinancialDate, cycle: BudgetCycle
    ) throws {
        if let original {
            try original.plan.budget.metadata.require(spaceID: spaceID)
            guard original.plan.budget.id == restoringBudgetID, original.target.id == targetID,
                original.plan.rules.first?.id == ruleID, original.target.definition.policy == .manual,
                original.target.definition.target == nil, original.target.definition.minimumReserve == nil,
                original.target.definition.priority == 0
            else { throw DomainValidationError.conflict }
        }
        if case .existing(let category) = category { try category.metadata.require(spaceID: spaceID) }
        self.spaceID = spaceID; budgetID = restoringBudgetID; self.targetID = targetID
        self.categoryID = categoryID; self.ruleID = ruleID; self.operationID = operationID
        self.original = original; self.name = name; self.currency = currency; self.category = category
        self.anchor = anchor; self.horizonEnd = horizonEnd; self.cycle = cycle
    }

}

public struct NativeCashBudgetSource: Hashable, Sendable {
    public let plan: BudgetPlan
    public let target: FundingTarget
    public let category: VeyrandiCore.Category
    public init(plan: BudgetPlan, target: FundingTarget, category: VeyrandiCore.Category) throws {
        let space = plan.budget.metadata.spaceID
        try target.metadata.require(spaceID: space); try category.metadata.require(spaceID: space)
        guard plan.budget.definition.mode == .cashAssignment,
            plan.fundingTarget == ScopedReference(spaceID: space, id: target.id),
            target.definition.purpose == .envelope, plan.rules.count == 1,
            let rule = plan.rules.first, rule.selection.categories == [.init(spaceID: space, id: category.id)],
            rule.rank == 0, !rule.selection.excluded, rule.selection.accounts.isEmpty,
            rule.selection.tags.isEmpty, rule.selection.contexts.isEmpty
        else { throw DomainValidationError.invalidState("unsupported cash category budget") }
        self.plan = plan; self.target = target; self.category = category
    }
}

public struct NativeCashBudgetPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let source: NativeCashBudgetSource
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis, source: NativeCashBudgetSource) {
        self.command = command; self.expectedBasis = expectedBasis; self.source = source
    }
}

public enum NativeCashBudgetPreparation {
    public static func prepare(
        _ input: NativeCashBudgetInput, read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeCashBudgetPrepared {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.currency else { throw DomainValidationError.missingReference("budget currency") }
        if let original = input.original {
            guard read.ledger.planning.budgets.contains(original.plan),
                read.ledger.planning.targets.contains(original.target),
                original.plan.budget.metadata.state.isActive, currency == original.plan.budget.definition.currency
            else { throw DomainValidationError.conflict }
        }
        let metadata = try RecordMetadata(
            spaceID: input.spaceID,
            createdAt: input.original?.plan.budget.metadata.createdAt ?? instant, updatedAt: instant)
        let categoryMetadata = try RecordMetadata(spaceID: input.spaceID, createdAt: instant)
        let category = try category(input, metadata: categoryMetadata, read: read)
        let budget = try Budget(
            id: input.budgetID, metadata: metadata,
            definition: .init(name: input.name, mode: .cashAssignment, currency: currency))
        let target = try FundingTarget(
            id: input.targetID, metadata: metadata, name: input.name,
            definition: .init(purpose: .envelope))
        let targetReference = ScopedReference<FundingTarget>(spaceID: input.spaceID, id: target.id)
        let schedule = try BudgetSchedule(
            anchor: input.anchor, cycle: input.cycle,
            horizon: .init(start: input.anchor, end: input.horizonEnd), limit: nil, rollover: .init())
        let scheduled = try BudgetPlan.make(
            budget: budget, schedule: schedule, retaining: input.original?.plan,
            fundingTarget: targetReference)
        let rule = try BudgetRule(
            id: input.ruleID, metadata: metadata,
            budget: .init(spaceID: input.spaceID, id: budget.id), rank: 0,
            selection: .init(categories: [.init(spaceID: input.spaceID, id: category.id)]))
        let plan = try BudgetPlan(
            budget: budget, schedule: schedule, periods: scheduled.periods, rules: [rule],
            fundingTarget: targetReference)
        var operations: [LedgerCommandOperation] = [.fundingTarget(target), .budget(plan)]
        if case .named = input.category { operations.insert(.category(category), at: 0) }
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest(input, category: category, at: instant), expectedRevisions: expected(input)),
            operations: operations, authorDeviceID: deviceID, detailedHistory: true)
        let accepted = try read.ledger.applying(command, at: instant).book
        guard let acceptedPlan = accepted.planning.budgets.first(where: { $0.budget.id == input.budgetID }),
            let acceptedTarget = accepted.planning.targets.first(where: { $0.id == target.id })
        else { throw DomainValidationError.missingReference("prepared cash budget") }
        return try .init(
            command: command, expectedBasis: read.basis,
            source: .init(plan: acceptedPlan, target: acceptedTarget, category: category))
    }
    private static func category(
        _ input: NativeCashBudgetInput, metadata: RecordMetadata, read: FinancialEngineRead
    ) throws -> VeyrandiCore.Category {
        switch input.category {
        case .none: throw DomainValidationError.missingReference("budget category")
        case .existing(let value):
            try value.metadata.require(spaceID: input.spaceID)
            guard read.ledger.catalog.categories.contains(value), value.metadata.state.isActive,
                value.applicability == .expense || value.applicability == .both
            else { throw DomainValidationError.conflict }
            return value
        case .named(let name):
            return try .init(id: input.categoryID, metadata: metadata, name: name, applicability: .expense)
        }
    }
    private static func expected(_ input: NativeCashBudgetInput) -> [ExpectedLedgerRevision] {
        guard let original = input.original else { return [] }
        return [
            .init(
                target: .budget(.init(spaceID: input.spaceID, id: original.plan.budget.id)),
                revision: original.plan.budget.metadata.revision),
            .init(
                target: .fundingTarget(.init(spaceID: input.spaceID, id: original.target.id)),
                revision: original.target.metadata.revision),
        ]
    }
    private static func digest(
        _ input: NativeCashBudgetInput, category: VeyrandiCore.Category, at instant: Date
    ) throws -> String {
        let cycle: String
        switch input.cycle {
        case .days(let count): cycle = "days:\(count)"
        case .weeks(let count): cycle = "weeks:\(count)"
        case .months(let count): cycle = "months:\(count)"
        case .years(let count): cycle = "years:\(count)"
        }
        let values = [
            input.spaceID.rawValue.uuidString, input.budgetID.rawValue.uuidString, input.targetID.rawValue.uuidString,
            input.name, input.currency?.code ?? "", category.id.rawValue.uuidString, category.name,
            String(category.metadata.revision.rawValue), cycle,
            "\(input.anchor.year)-\(input.anchor.month)-\(input.anchor.day)",
            "\(input.horizonEnd.year)-\(input.horizonEnd.month)-\(input.horizonEnd.day)",
            String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }
}
