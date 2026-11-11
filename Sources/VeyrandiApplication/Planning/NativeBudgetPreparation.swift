import CryptoKit
public import Foundation
public import VeyrandiCore

/// Typed user choices. Currency remains unassigned until explicitly chosen for a new budget.
public struct NativeBudgetInput: Hashable, Sendable {
    public let spaceID: SpaceID
    public let budgetID: EntityID<Budget>
    public let operationID: UUID
    public let original: BudgetPlan?
    public var name: String
    public var currency: Currency?
    public var anchor: FinancialDate
    public var horizonEnd: FinancialDate
    public var cycle: BudgetCycle
    public var rollover: RolloverMode
    /// The category envelopes in rank order. An empty list keeps one limit for all spending.
    public var envelopes: [NativeBudgetEnvelopeInput]

    public init(spaceID: SpaceID, anchor: FinancialDate, horizonEnd: FinancialDate) {
        self.spaceID = spaceID; budgetID = .init(); operationID = UUID(); original = nil
        name = ""; currency = nil; self.anchor = anchor; self.horizonEnd = horizonEnd
        cycle = .months(1); rollover = .none; envelopes = []
    }

    /// One cycle of custom financial days: the anchor through the horizon end, inclusive, as one period.
    public var singleCycle: BudgetCycle { .days(max(1, anchor.days(to: horizonEnd) + 1)) }

    /// The budget has exactly one period: a day cycle that covers the anchor through the horizon end.
    public var isSingleCycle: Bool { cycle == singleCycle }

    public init(editing original: BudgetPlan) throws {
        guard original.budget.definition.mode == .expenseLimit, original.budget.metadata.state.isActive else {
            throw DomainValidationError.invalidState("inactive or unsupported budget")
        }
        spaceID = original.budget.metadata.spaceID; budgetID = original.budget.id; operationID = UUID()
        self.original = original; name = original.budget.definition.name; currency = original.budget.definition.currency
        anchor = original.schedule.anchor; horizonEnd = original.schedule.horizon.end
        cycle = original.schedule.cycle; rollover = original.schedule.rollover.mode
        envelopes = original.rules.filter { $0.limit != nil }.sorted { $0.rank < $1.rank }.compactMap { rule in
            rule.selection.categories.first.map { .init(ruleID: rule.id, categoryID: $0.id) }
        }
    }
    /// Reconstructs the exact current draft format without minting new owner or operation identities.
    public init(
        restoringBudgetID: EntityID<Budget>, operationID: UUID, spaceID: SpaceID, original: BudgetPlan?,
        name: String, currency: Currency?, anchor: FinancialDate, horizonEnd: FinancialDate,
        cycle: BudgetCycle, rollover: RolloverMode, envelopes: [NativeBudgetEnvelopeInput] = []
    ) throws {
        if let original {
            try original.budget.metadata.require(spaceID: spaceID)
            guard original.budget.id == restoringBudgetID, original.budget.definition.mode == .expenseLimit else {
                throw DomainValidationError.conflict
            }
        }
        self.spaceID = spaceID; budgetID = restoringBudgetID; self.operationID = operationID
        self.original = original; self.name = name; self.currency = currency
        self.anchor = anchor; self.horizonEnd = horizonEnd; self.cycle = cycle; self.rollover = rollover
        self.envelopes = envelopes
    }

}

public struct NativeBudgetPrepared: Hashable, Sendable {
    public let command: LedgerCommand
    public let expectedBasis: CalculationReadBasis
    public let plan: BudgetPlan
    public init(command: LedgerCommand, expectedBasis: CalculationReadBasis, plan: BudgetPlan) {
        self.command = command; self.expectedBasis = expectedBasis; self.plan = plan
    }
}

public struct NativeBudgetAmounts: Hashable, Sendable {
    /// The budget limit. A budget with envelopes ignores it and uses the sum of `envelopes`.
    public let limit: Money
    public let cap: Money?
    public let envelopes: [EntityID<BudgetRule>: Money]
    public init(limit: Money, cap: Money? = nil, envelopes: [EntityID<BudgetRule>: Money] = [:]) {
        self.limit = limit; self.cap = cap; self.envelopes = envelopes
    }
}

public enum NativeBudgetPreparation {
    public static func prepare(
        _ input: NativeBudgetInput, amounts: NativeBudgetAmounts,
        read: FinancialEngineRead, deviceID: UUID, at instant: Date
    ) throws -> NativeBudgetPrepared {
        guard input.spaceID == read.ledger.spaceID else { throw DomainValidationError.scopeMismatch }
        guard let currency = input.currency else { throw DomainValidationError.missingReference("budget currency") }
        let limit = try envelopeTotal(input, amounts: amounts, currency: currency) ?? amounts.limit
        try limit.require(currency: currency); try limit.requireEntryPrecision()
        if let cap = amounts.cap {
            try cap.require(currency: currency); try cap.requireEntryPrecision(); try cap.requirePositive()
            guard input.rollover != .none else { throw DomainValidationError.invalidValue("cap without rollover") }
        }
        if let original = input.original {
            guard read.ledger.planning.budgets.contains(original), original.budget.metadata.state.isActive else {
                throw DomainValidationError.conflict
            }
        }
        let metadata = try RecordMetadata(
            spaceID: input.spaceID,
            createdAt: input.original?.budget.metadata.createdAt ?? instant, updatedAt: instant)
        let budget = try Budget(
            id: input.budgetID, metadata: metadata,
            definition: .init(name: input.name, mode: .expenseLimit, currency: currency))
        let policy = try BudgetRollover(
            mode: input.rollover, cap: amounts.cap,
            revision: rolloverRevision(input, amounts: amounts))
        let schedule = try BudgetSchedule(
            anchor: input.anchor, cycle: input.cycle,
            horizon: .init(start: input.anchor, end: input.horizonEnd), limit: limit, rollover: policy)
        let plan = try BudgetPlan.make(
            budget: budget, schedule: schedule, retaining: input.original,
            rules: rules(input, amounts: amounts, at: instant))
        let expected = expectedRevisions(input)
        let digest = try payloadDigest(input, plan: plan, deviceID: deviceID, at: instant)
        let categories = try typedCategories(input, read: read, at: instant)
        let command = try LedgerCommand(
            identity: .init(
                operationID: input.operationID,
                payloadDigest: digest, expectedRevisions: expected),
            operations: categories.map { .category($0) } + [.budget(plan)],
            authorDeviceID: deviceID, detailedHistory: true)
        let trial = try read.ledger.applying(command, at: instant)
        guard let accepted = trial.book.planning.budgets.first(where: { $0.budget.id == input.budgetID }) else {
            throw DomainValidationError.missingReference("prepared budget")
        }
        return .init(command: command, expectedBasis: read.basis, plan: accepted)
    }

    /// The lowest limit of each envelope that keeps its capacity at zero or more in every retained period: the
    /// largest outgoing minus incoming confirmed moves of one period. An envelope without that need has no entry.
    /// Save keeps a move when its period dates and both envelopes stay, so this reads the same rule.
    public static func envelopeMinimums(_ input: NativeBudgetInput) throws -> [EntityID<BudgetRule>: Money] {
        guard let original = input.original, let currency = input.currency, !original.limitMoves.isEmpty else {
            return [:]
        }
        let ranges = Set(
            try BudgetPeriodEngine.periods(
                anchor: input.anchor, cycle: input.cycle, within: .init(start: input.anchor, end: input.horizonEnd)))
        let periods = Set(original.periods.filter { ranges.contains($0.definition.dates) }.map(\.id))
        let envelopes = Set(input.envelopes.map(\.ruleID))
        var need: [EntityID<BudgetRule>: [EntityID<BudgetPeriod>: Money]] = [:]
        for move in original.limitMoves
        where periods.contains(move.period) && envelopes.isSuperset(of: [move.source, move.destination]) {
            let zero = Money(.zero, currency: currency)
            need[move.source, default: [:]][move.period] =
                try (need[move.source]?[move.period] ?? zero).adding(move.money)
            need[move.destination, default: [:]][move.period] =
                try (need[move.destination]?[move.period] ?? zero).subtracting(move.money)
        }
        return need.compactMapValues { periods in
            periods.values.filter(\.isPositive).max { $0.amount < $1.amount }
        }
    }

    /// The exact sum of the envelope limits, or nil for a budget without envelopes.
    private static func envelopeTotal(
        _ input: NativeBudgetInput, amounts: NativeBudgetAmounts, currency: Currency
    ) throws -> Money? {
        guard !input.envelopes.isEmpty else { return nil }
        guard Set(input.envelopes.map(\.ruleID)).count == input.envelopes.count,
            Set(input.envelopes.map(\.categoryID)).count == input.envelopes.count
        else { throw DomainValidationError.invalidValue("budget envelope category") }
        var total = Money(.zero, currency: currency)
        for envelope in input.envelopes {
            guard let amount = amounts.envelopes[envelope.ruleID] else {
                throw DomainValidationError.missingReference("budget envelope limit")
            }
            try amount.require(currency: currency); try amount.requireEntryPrecision()
            guard amount.isPositive else { throw DomainValidationError.outOfRange("budget envelope limit") }
            total = try total.adding(amount)
        }
        return total
    }

    /// The envelope rules in input order. Nil keeps the previous rules of a budget that never had envelopes.
    private static func rules(
        _ input: NativeBudgetInput, amounts: NativeBudgetAmounts, at instant: Date
    ) throws -> [BudgetRule]? {
        guard !input.envelopes.isEmpty else { return input.original?.hasEnvelopes == true ? [] : nil }
        let owner = ScopedReference<Budget>(spaceID: input.spaceID, id: input.budgetID)
        return try input.envelopes.enumerated().map { index, envelope in
            let previous = input.original?.rules.first { $0.id == envelope.ruleID }?.metadata
            let metadata = try RecordMetadata(
                spaceID: input.spaceID, createdAt: previous?.createdAt ?? instant, updatedAt: instant)
            return try BudgetRule(
                id: envelope.ruleID, metadata: metadata, budget: owner, rank: index,
                selection: .init(categories: [.init(spaceID: input.spaceID, id: envelope.categoryID)]),
                limit: amounts.envelopes[envelope.ruleID])
        }
    }

    /// The expense categories that the envelopes typed by name. A name of an active expense category is refused,
    /// so the envelope chooses that category instead.
    private static func typedCategories(
        _ input: NativeBudgetInput, read: FinancialEngineRead, at instant: Date
    ) throws -> [VeyrandiCore.Category] {
        let taken = Set(
            read.ledger.catalog.categories.filter { $0.metadata.state.isActive }.map { $0.name.lowercased() })
        var names: Set<String> = []
        return try input.envelopes.compactMap { envelope in
            guard let typed = envelope.newCategoryName else { return nil }
            guard let name = DomainText.label(typed, maximumLength: 80), !taken.contains(name.lowercased()),
                names.insert(name.lowercased()).inserted,
                !read.ledger.catalog.categories.contains(where: { $0.id == envelope.categoryID })
            else { throw DomainValidationError.invalidValue("envelope category name") }
            return try .init(
                id: envelope.categoryID, metadata: .init(spaceID: input.spaceID, createdAt: instant), name: name,
                applicability: .expense, color: read.ledger.catalog.nextCategoryColor)
        }
    }

    private static func rolloverRevision(_ input: NativeBudgetInput, amounts: NativeBudgetAmounts) throws -> Revision {
        guard let prior = input.original?.schedule.rollover else { return .initial }
        return prior.mode == input.rollover && prior.cap == amounts.cap ? prior.revision : try prior.revision.advanced()
    }

    private static func expectedRevisions(_ input: NativeBudgetInput) -> [ExpectedLedgerRevision] {
        guard let original = input.original else { return [] }
        let target = LedgerEntityReference.budget(.init(spaceID: input.spaceID, id: original.budget.id))
        return [.init(target: target, revision: original.budget.metadata.revision)]
    }

    private static func payloadDigest(
        _ input: NativeBudgetInput, plan: BudgetPlan, deviceID: UUID,
        at instant: Date
    ) throws -> String {
        let values = [
            input.spaceID.rawValue.uuidString, input.budgetID.rawValue.uuidString,
            input.name, plan.budget.definition.currency.code, plan.schedule.limit?.amount.canonicalString ?? "",
            plan.schedule.rollover.mode.rawValue, plan.schedule.rollover.cap?.amount.canonicalString ?? "",
            String(input.anchor.year), String(input.anchor.month), String(input.anchor.day),
            String(input.horizonEnd.year), String(input.horizonEnd.month), String(input.horizonEnd.day),
            cycleKey(input.cycle), String(input.original?.budget.metadata.revision.rawValue ?? 0),
            plan.rules.map { rule in
                rule.id.rawValue.uuidString + "=" + (rule.selection.categories.first?.id.rawValue.uuidString ?? "")
                    + ":" + (rule.limit?.amount.canonicalString ?? "")
            }.joined(separator: ";"),
            input.envelopes.compactMap(\.newCategoryName).joined(separator: ";"),
            deviceID.uuidString, String(instant.timeIntervalSinceReferenceDate),
        ]
        return SHA256.hash(data: try JSONEncoder().encode(values)).map { String(format: "%02x", $0) }.joined()
    }

    private static func cycleKey(_ cycle: BudgetCycle) -> String {
        switch cycle {
        case .days(let count): "days:\(count)"
        case .weeks(let count): "weeks:\(count)"
        case .months(let count): "months:\(count)"
        case .years(let count): "years:\(count)"
        }
    }
}
